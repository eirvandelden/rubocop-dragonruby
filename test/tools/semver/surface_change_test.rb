require_relative "semver_test_helper"

class SurfaceChangeTest < Minitest::Test
  CONFIG = "config/default.yml".freeze
  BUILDS = "data/mruby_methods.yml".freeze
  GEMSPEC = "rubocop-dragonruby.gemspec".freeze

  def setup
    @fixture = GitFixture.new
    @fixture.write(CONFIG, cops("DragonRuby/A" => { "Enabled" => "true", "EngineVersion" => '"7.25"' }))
    @fixture.write(BUILDS, builds("6.53" => %w[abs2 arg]))
    @fixture.write(GEMSPEC, gemspec(ruby: ">= 3.4", deps: { "rubocop" => "~> 1.91" }))
    @fixture.commit("Surface")
    @fixture.branch("work")
  end

  def teardown
    @fixture.cleanup
  end

  def cops(table)
    table.map do |name, options|
      body = options.map { |key, value| "  #{key}: #{value}\n" }.join
      "#{name}:\n  Description: \"d\"\n#{body}"
    end.join("\n")
  end

  def builds(table)
    "---\n" + table.map { |name, missing| "\"#{name}\":\n  engine: \"x\"\n  missing:\n#{missing.map { |m|
 "    - \"#{m}\"\n" }.join}" }.join
  end

  def gemspec(ruby:, deps:)
    lines = deps.map { |name, requirement| "  spec.add_dependency \"#{name}\", \"#{requirement}\"\n" }.join
    "Gem::Specification.new do |spec|\n  spec.required_ruby_version = \"#{ruby}\"\n#{lines}end\n"
  end

  def change(base: "main")
    Semver::SurfaceChange.between(base: base, head: "work", dir: @fixture.dir)
  end

  def floor_after(path, text)
    @fixture.write(path, text)
    @fixture.commit("Change #{path}")
    change.findings.floor
  end

  def test_removed_cop_floor_is_major
    assert_equal Semver::Level::MAJOR, floor_after(CONFIG, "")
    assert_equal "cops", change.findings.first.rule
  end

  def test_removed_engine_build_floor_is_major
    assert_equal Semver::Level::MAJOR, floor_after(BUILDS, builds("7.25" => %w[abs2]))
  end

  def test_changed_enabled_default_floor_is_major
    text = cops("DragonRuby/A" => { "Enabled" => "pending", "EngineVersion" => '"7.25"' })

    assert_equal Semver::Level::MAJOR, floor_after(CONFIG, text)
  end

  def test_changed_engine_version_default_floor_is_major
    text = cops("DragonRuby/A" => { "Enabled" => "true", "EngineVersion" => '"7.26"' })

    assert_equal Semver::Level::MAJOR, floor_after(CONFIG, text)
  end

  def test_changed_required_ruby_version_floor_is_major
    assert_equal Semver::Level::MAJOR, floor_after(GEMSPEC, gemspec(ruby: ">= 3.5", deps: { "rubocop" => "~> 1.91" }))
    assert_equal "ruby", change.findings.first.rule
  end

  def test_added_runtime_dependency_floor_is_major
    deps = { "rubocop" => "~> 1.91", "lint_roller" => "~> 1.1" }

    assert_equal Semver::Level::MAJOR, floor_after(GEMSPEC, gemspec(ruby: ">= 3.4", deps: deps))
  end

  def test_changed_runtime_dependency_floor_is_major
    assert_equal Semver::Level::MAJOR, floor_after(GEMSPEC, gemspec(ruby: ">= 3.4", deps: { "rubocop" => "~> 2.0" }))
  end

  def test_added_cop_floor_is_minor
    text = cops("DragonRuby/A" => { "Enabled" => "true", "EngineVersion" => '"7.25"' }, "DragonRuby/B" => {})

    assert_equal Semver::Level::MINOR, floor_after(CONFIG, text)
  end

  def test_added_engine_build_floor_is_minor
    assert_equal Semver::Level::MINOR, floor_after(BUILDS, builds("6.53" => %w[abs2 arg], "7.25" => %w[abs2]))
  end

  def test_changed_missing_method_list_floor_is_minor
    assert_equal Semver::Level::MINOR, floor_after(BUILDS, builds("6.53" => %w[abs2 arg bit_length]))
  end

  def test_changed_description_floor_is_patch
    text = cops("DragonRuby/A" => { "Enabled" => "true", "EngineVersion" => '"7.25"' }).sub('"d"', '"other"')

    assert_equal Semver::Level::PATCH, floor_after(CONFIG, text)
  end

  def test_added_paths_lists_files_the_branch_adds_under_a_prefix
    @fixture.write("changelog.d/new.md", "x\n")
    @fixture.write("other/new.md", "x\n")
    @fixture.commit("Add files")

    assert_equal [ "changelog.d/new.md" ], change.added_paths("changelog.d")
  end

  def test_rename_is_remove_plus_add
    @fixture.write(CONFIG, cops("DragonRuby/Renamed" => { "Enabled" => "true", "EngineVersion" => '"7.25"' }))
    @fixture.commit("Rename a cop")

    assert_includes change.findings.map { |finding| finding.level.to_s }, "major"
    assert_includes change.findings.map { |finding| finding.level.to_s }, "minor"
  end

  def test_ignores_changes_main_made_after_the_fork
    @fixture.checkout("main")
    @fixture.write(CONFIG, "")
    @fixture.commit("Main drops every cop")
    @fixture.checkout("work")
    @fixture.write("README.md", "docs\n")
    @fixture.commit("Docs")

    assert_equal Semver::Level::PATCH, change.findings.floor
  end

  def test_overridden_rule_line_shows_the_reason
    @fixture.write(CONFIG, "")
    @fixture.commit("Drop every cop")
    verdict = change.check(Semver::Level::PATCH, overrides: { "cops" => "internal", "cop_options" => "internal" })

    assert_predicate verdict, :passed?
    assert_match(/overridden: internal/, verdict.lines.join)
  end

  def test_verdict_fails_and_names_the_file_and_level
    @fixture.write(CONFIG, "")
    @fixture.commit("Drop every cop")
    verdict = change.check(Semver::Level::PATCH)

    refute_predicate verdict, :passed?
    assert_match(%r{FAIL config/default.yml.*needs at least major}, verdict.lines.join)
  end

  def test_snapshot_reads_paths_and_nil_for_an_absent_file
    snapshot = Semver::Snapshot.at("main", dir: @fixture.dir)

    assert_includes snapshot.paths, CONFIG
    assert_nil snapshot.read("nope.rb")
  end
end
