require "test_helper"
require "open3"
require "tmpdir"

class CliTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  STRFTIME = "Time.now.strftime(\"%Y\")\n".freeze
  REGEXP = "x = /a/\n".freeze

  def test_plugin_enables_both_cops
    output, status = run_rubocop(<<~RUBY)
      class Loader
        def self.read_json; end
        def self.build; end
        private_class_method :read_json
        public_class_method :build
      end
    RUBY

    assert_includes output, "DragonRuby/PrivateClassMethod"
    assert_includes output, "DragonRuby/PublicClassMethod"
    refute_predicate status, :success?
  end

  def test_autocorrect_rewrites_both_calls
    output, _status = run_rubocop(<<~RUBY, "-a", show_file: true)
      class Loader
        def self.read_json; end
        def self.build; end
        private_class_method :read_json
        public_class_method :build
      end
    RUBY

    assert_includes output, "class << self"
    assert_includes output, "private :read_json"
    assert_includes output, "public :build"
  end

  def test_analyses_ruby_3_0_code_on_the_host_ruby
    output, _status = run_rubocop(<<~RUBY)
      class Loader
        private_class_method :read_json
      end
    RUBY

    assert_includes output, "DragonRuby/PrivateClassMethod"
    refute_includes output, "Parser"
  end

  def test_mruby_methods_reports_a_missing_method_when_enabled
    output, status = run_project({ "mygame/app/main.rb" => STRFTIME }, config: enabled)

    assert_includes output, "main.rb:1:"
    assert_includes output, "DragonRuby/MrubyMethods: DragonRuby 7.25's runtime has no `strftime`"
    refute_predicate status, :success?
  end

  def test_mruby_methods_uses_engine_version_6_53
    config = enabled("  EngineVersion: \"6.53\"\n")
    output, _status = run_project({ "mygame/app/main.rb" => STRFTIME }, config: config)

    assert_includes output, "DragonRuby 6.53's runtime has no `strftime`"
  end

  def test_unknown_engine_version_stops_with_a_clear_error
    config = enabled("  EngineVersion: \"9.9\"\n")
    output, status = run_project({ "mygame/app/main.rb" => STRFTIME }, config: config)

    assert_includes output, "Error:"
    assert_includes output, "Shipped builds: 6.53, 7.25."
    assert_equal 2, status.exitstatus
  end

  def test_mruby_methods_honours_definitions_under_mygame_app
    files = { "mygame/app/main.rb" => STRFTIME, "mygame/app/time_ext.rb" => "def strftime(format); end\n" }
    output, _status = run_project(files, config: enabled)

    refute_includes output, "DragonRuby/MrubyMethods"
  end

  def test_result_cache_follows_a_new_definition
    Dir.mktmpdir do |tmp|
      env = { "RUBOCOP_CACHE_ROOT" => File.realpath(tmp) }
      in_project({ "mygame/app/main.rb" => STRFTIME }, enabled) do |dir|
        first, _status = lint(dir, env: env)
        write_file(dir, "mygame/app/time_ext.rb", "def strftime(format); end\n")
        second, _status = lint(dir, env: env)

        assert_includes first, "DragonRuby/MrubyMethods"
        refute_includes second, "DragonRuby/MrubyMethods"
      end
    end
  end

  def test_private_class_method_reported_once
    source = "class A\n  private_class_method :a\n  public_class_method :b\nend\n"
    output, _status = run_project({ "mygame/app/main.rb" => source }, config: enabled)

    assert_includes output, "DragonRuby/PrivateClassMethod"
    assert_includes output, "DragonRuby/PublicClassMethod"
    refute_includes output, "DragonRuby/MrubyMethods"
  end

  def test_mruby_methods_never_autocorrects
    args = [ "-a", "--only", "DragonRuby" ]
    output, _status = run_project({ "mygame/app/main.rb" => STRFTIME }, config: enabled, args: args, show: true)

    assert_includes output, STRFTIME.strip
  end

  def test_mruby_methods_is_off_without_new_cops
    output, status = run_project({ "mygame/app/main.rb" => STRFTIME }, config: project_yaml(""))

    refute_includes output, "has no `strftime`"
    assert_includes [ 0, 1 ], status.exitstatus, "RuboCop must inspect the file: #{output}"
  end

  def test_mruby_methods_is_off_with_new_cops_disable
    output, status = run_project({ "mygame/app/main.rb" => STRFTIME }, config: project_yaml("  NewCops: disable\n"))

    refute_includes output, "has no `strftime`"
    assert_includes [ 0, 1 ], status.exitstatus, "RuboCop must inspect the file: #{output}"
  end

  def test_mruby_methods_runs_with_new_cops_enable
    output, _status = run_project({ "mygame/app/main.rb" => STRFTIME }, config: project_yaml("  NewCops: enable\n"))

    assert_includes output, "DragonRuby/MrubyMethods"
  end

  def test_no_regexp_is_off_without_new_cops
    output, status = run_project({ "mygame/app/main.rb" => REGEXP }, config: project_yaml(""))

    refute_includes output, "uninitialized constant Regexp"
    assert_includes [ 0, 1 ], status.exitstatus, "RuboCop must inspect the file: #{output}"
  end

  def test_no_regexp_runs_when_selected_with_only
    args = [ "--only", "DragonRuby/NoRegexp" ]
    output, status = run_project({ "mygame/app/main.rb" => REGEXP }, config: project_yaml(""), args: args)

    assert_includes output, "main.rb:1:5: C: DragonRuby/NoRegexp:"
    refute_predicate status, :success?
  end

  def test_no_regexp_reports_a_literal_with_new_cops_enable
    output, status = run_project({ "mygame/app/main.rb" => REGEXP }, config: project_yaml("  NewCops: enable\n"))

    assert_includes output, "main.rb:1:5: C: DragonRuby/NoRegexp: DragonRuby's runtime has no `Regexp`"
    refute_includes output, "DragonRuby/MrubyMethods"
    refute_predicate status, :success?
  end

  def test_scan_on_a_regexp_literal_is_reported_once_with_new_cops_enable
    source = "\"a\".scan(/a/)\n"
    output, _status = run_project({ "mygame/app/main.rb" => source }, config: project_yaml("  NewCops: enable\n"))

    assert_equal 1, output.scan("DragonRuby/NoRegexp").size
    refute_includes output, "DragonRuby/MrubyMethods"
  end

  private

  def run_rubocop(source, *flags, show_file: false)
    Dir.mktmpdir do |dir|
      write_project(dir, source)
      output, status = Open3.capture2e(
        { "BUNDLE_GEMFILE" => File.join(ROOT, "Gemfile") },
        "bundle", "exec", "rubocop", "--only", "DragonRuby", "--format", "emacs", *flags, "sample.rb",
        chdir: dir
      )
      output += File.read(File.join(dir, "sample.rb")) if show_file
      [ output, status ]
    end
  end

  def write_project(dir, source)
    File.write(File.join(dir, ".rubocop.yml"), <<~YAML)
      plugins: rubocop-dragonruby
      AllCops:
        TargetRubyVersion: 3.0
        NewCops: disable
    YAML
    File.write(File.join(dir, "sample.rb"), source)
  end

  # Writes the files into a temporary project and lints mygame/app/main.rb.
  def run_project(files, config:, **options)
    in_project(files, config) { |dir| lint(dir, **options) }
  end

  def in_project(files, config)
    Dir.mktmpdir do |tmp|
      dir = File.realpath(tmp) # RuboCop's result cache refuses a path under a symlink such as macOS's /var
      File.write(File.join(dir, ".rubocop.yml"), config)
      files.each { |path, content| write_file(dir, path, content) }
      yield dir
    end
  end

  def write_file(dir, path, content)
    FileUtils.mkdir_p(File.dirname(File.join(dir, path)))
    File.write(File.join(dir, path), content)
  end

  def lint(dir, args: [], env: {}, show: false)
    output, status = Open3.capture2e(
      { "BUNDLE_GEMFILE" => File.join(ROOT, "Gemfile") }.merge(env),
      "bundle", "exec", "rubocop", "--format", "emacs", *args, "mygame/app/main.rb", chdir: dir
    )
    output += File.read(File.join(dir, "mygame/app/main.rb")) if show
    [ output, status ]
  end

  def enabled(options = "")
    project_yaml("  NewCops: disable\n", "DragonRuby/MrubyMethods:\n  Enabled: true\n#{options}")
  end

  def project_yaml(all_cops, cop_options = "")
    "plugins: rubocop-dragonruby\nAllCops:\n  TargetRubyVersion: 3.0\n#{all_cops}#{cop_options}"
  end
end
