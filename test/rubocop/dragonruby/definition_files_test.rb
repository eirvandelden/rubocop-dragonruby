require "test_helper"
require "tmpdir"

class DefinitionFilesTest < Minitest::Test
  Files = RuboCop::DragonRuby::DefinitionFiles

  def test_include_is_true_for_a_name_defined_in_a_matching_file
    in_project("app/a.rb" => "def scan; end") do |dir|
      assert_includes files(dir, "app/**/*.rb"), :scan
      refute_includes files(dir, "app/**/*.rb"), :strftime
    end
  end

  def test_files_outside_the_patterns_are_ignored
    in_project("app/a.rb" => "def scan; end", "other/b.rb" => "def strftime; end") do |dir|
      refute_includes files(dir, "app/**/*.rb"), :strftime
    end
  end

  def test_relative_patterns_resolve_against_base_dir
    in_project("app/a.rb" => "def scan; end") do |dir|
      Dir.chdir(Dir.tmpdir) { assert_includes files(dir, "app/*.rb"), :scan }
    end
  end

  def test_a_file_with_a_syntax_error_defines_nothing
    in_project("app/a.rb" => "def scan(", "app/b.rb" => "def strftime; end") do |dir|
      refute_includes files(dir, "app/*.rb"), :scan
      assert_includes files(dir, "app/*.rb"), :strftime
    end
  end

  def test_a_broken_symlink_defines_nothing_and_raises_nothing
    in_project("app/a.rb" => "def scan; end") do |dir|
      File.symlink(File.join(dir, "gone.rb"), File.join(dir, "app/broken.rb"))

      assert_includes files(dir, "app/*.rb"), :scan
      assert_kind_of String, files(dir, "app/*.rb").checksum
    end
  end

  def test_a_directory_matching_the_pattern_defines_nothing_and_raises_nothing
    in_project("app/a.rb" => "def scan; end") do |dir|
      Dir.mkdir(File.join(dir, "app/folder.rb"))

      assert_includes files(dir, "app/*.rb"), :scan
      assert_kind_of String, files(dir, "app/*.rb").checksum
    end
  end

  def test_an_unreadable_file_defines_nothing_and_raises_nothing
    in_project("app/a.rb" => "def scan; end", "app/b.rb" => "def strftime; end") do |dir|
      File.chmod(0o000, File.join(dir, "app/b.rb"))

      assert_includes files(dir, "app/*.rb"), :scan
      refute_includes files(dir, "app/*.rb"), :strftime
      assert_kind_of String, files(dir, "app/*.rb").checksum
    end
  end

  def test_no_matching_files_define_nothing
    in_project({}) do |dir|
      refute_includes files(dir, "app/*.rb"), :scan
      assert_kind_of String, files(dir, "app/*.rb").checksum
    end
  end

  def test_checksum_changes_when_a_file_changes_or_is_added
    in_project("app/a.rb" => "def scan; end") do |dir|
      before = files(dir, "app/*.rb").checksum
      File.write(File.join(dir, "app/a.rb"), "def strftime; end")
      changed = files(dir, "app/*.rb").checksum
      File.write(File.join(dir, "app/b.rb"), "def x; end")

      refute_equal before, changed
      refute_equal changed, files(dir, "app/*.rb").checksum
    end
  end

  def test_checksum_is_stable_for_unchanged_files
    in_project("app/a.rb" => "def scan; end") do |dir|
      assert_equal files(dir, "app/*.rb").checksum, files(dir, "app/*.rb").checksum
    end
  end

  def test_a_changed_file_is_parsed_again
    in_project("app/a.rb" => "def scan; end") do |dir|
      assert_includes files(dir, "app/*.rb"), :scan
      File.write(File.join(dir, "app/a.rb"), "def strftime; end")
      fresh = files(dir, "app/*.rb")

      assert_includes fresh, :strftime
      refute_includes fresh, :scan
    end
  end

  def test_for_returns_one_snapshot_per_config
    in_project("app/a.rb" => "def scan; end") do |dir|
      config = config_for(dir)

      assert_same Files.for(config, [ "app/*.rb" ]), Files.for(config, [ "app/*.rb" ])
    end
  end

  # An editor server (rubocop --lsp) keeps one Config for its whole life.
  def test_for_reads_again_when_a_file_changes_under_the_same_config
    in_project("app/a.rb" => "def scan; end") do |dir|
      config = config_for(dir)

      assert_includes Files.for(config, [ "app/*.rb" ]), :scan
      File.write(File.join(dir, "app/a.rb"), "def strftime(format); end")

      assert_includes Files.for(config, [ "app/*.rb" ]), :strftime
      refute_includes Files.for(config, [ "app/*.rb" ]), :scan
    end
  end

  def test_for_reads_again_when_a_file_is_added_or_removed_under_the_same_config
    in_project("app/a.rb" => "def scan; end") do |dir|
      config = config_for(dir)

      assert_includes Files.for(config, [ "app/*.rb" ]), :scan
      File.write(File.join(dir, "app/b.rb"), "def strftime; end")

      assert_includes Files.for(config, [ "app/*.rb" ]), :strftime
      File.delete(File.join(dir, "app/a.rb"))

      refute_includes Files.for(config, [ "app/*.rb" ]), :scan
    end
  end

  def test_current_until_a_matching_file_changes
    in_project("app/a.rb" => "def scan; end") do |dir|
      snapshot = files(dir, "app/*.rb")

      assert_predicate snapshot, :current?
      File.write(File.join(dir, "app/a.rb"), "def strftime(format); end")

      refute_predicate snapshot, :current?
    end
  end

  def test_for_reads_again_for_a_new_config
    in_project("app/a.rb" => "def scan; end") do |dir|
      first = Files.for(config_for(dir), [ "app/*.rb" ])
      File.write(File.join(dir, "app/a.rb"), "def strftime; end")
      second = Files.for(config_for(dir), [ "app/*.rb" ])

      refute_same first, second
      assert_includes second, :strftime
    end
  end

  private

  def in_project(files)
    Dir.mktmpdir do |dir|
      files.each do |path, content|
        FileUtils.mkdir_p(File.dirname(File.join(dir, path)))
        File.write(File.join(dir, path), content)
      end
      FileUtils.mkdir_p(File.join(dir, "app"))
      yield dir
    end
  end

  def files(dir, *patterns)
    Files.new(patterns, base_dir: dir, ruby_version: 3.0)
  end

  def config_for(dir)
    RuboCop::Config.new({ "AllCops" => { "TargetRubyVersion" => 3.0 } }, File.join(dir, ".rubocop.yml"))
  end
end
