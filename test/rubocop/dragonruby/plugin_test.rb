require "test_helper"

class PluginTest < Minitest::Test
  def setup
    @plugin = RuboCop::DragonRuby::Plugin.new
  end

  def test_about_names_the_gem_and_version
    about = @plugin.about

    assert_equal "rubocop-dragonruby", about.name
    assert_equal RuboCop::DragonRuby::VERSION, about.version
  end

  def test_supported_is_true_for_rubocop_only
    assert @plugin.supported?(LintRoller::Context.new(engine: :rubocop))
    refute @plugin.supported?(LintRoller::Context.new(engine: :standard))
  end

  def test_rules_point_at_an_existing_default_yml_that_names_the_cops
    rules = @plugin.rules(LintRoller::Context.new(engine: :rubocop))
    config = File.read(rules.value)

    assert_equal :path, rules.type
    assert_equal :rubocop, rules.config_format
    assert_includes config, "DragonRuby/PrivateClassMethod:"
    assert_includes config, "DragonRuby/PublicClassMethod:"
    assert_includes config, "DragonRuby/MrubyMethods:"
  end
end
