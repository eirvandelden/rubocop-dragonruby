require "test_helper"
require "open3"
require "tmpdir"

class CliTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)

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
end
