require_relative "semver_test_helper"

class StampTest < Minitest::Test
  def setup
    @fixture = GitFixture.new
    write_stamped_files(@fixture, "0.4.0")
    @fixture.write("changelog.d/a.md", fragment_text("minor"))
    @version = Semver::Version.parse("0.5.0")
  end

  def teardown
    @fixture.cleanup
  end

  def apply(fragments: [])
    Dir.chdir(@fixture.dir) { Semver::Stamp.apply(version: @version, notes: "## 0.5.0 - 2026-02-03\n", fragments: fragments) }
  end

  def test_version_line_keeps_its_rbs_comment
    apply

    assert_includes @fixture.read(VERSION_PATH), 'VERSION = "0.5.0" #: String'
  end

  def test_apply_writes_both_lockfile_lines
    apply

    assert_includes @fixture.read("Gemfile.lock"), "\n    rubocop-dragonruby (0.5.0)\n"
    assert_includes @fixture.read("Gemfile.lock"), "\n  rubocop-dragonruby (0.5.0)\n"
    refute_includes @fixture.read("Gemfile.lock"), "0.4.0"
  end

  def test_next_placeholder_becomes_the_release_major_minor
    apply

    assert_includes @fixture.read("config/default.yml"), 'VersionAdded: "0.5"'
    refute_includes @fixture.read("config/default.yml"), "<<next>>"
  end

  def test_readme_pin_names_the_release
    paths = apply

    assert_includes paths, "README.md"
    assert_includes @fixture.read("README.md"), format(README_PIN, "0.5.0")
    assert_includes @fixture.read("README.md"), 'Other gem: tag: "9.9.9"'
  end

  def test_apply_prepends_the_changelog_section_and_deletes_fragments
    fragment = Semver::Fragment.parse(fragment_text("minor"), path: "changelog.d/a.md")
    paths = apply(fragments: [ fragment ])

    assert_includes paths, "changelog.d/a.md"
    refute_path_exists File.join(@fixture.dir, "changelog.d/a.md")
    assert_match(/\A# Changelog\n\n## 0.5.0 - 2026-02-03\n/, @fixture.read("CHANGELOG.md"))
  end
end
