require_relative "semver_test_helper"

class ParsersTest < Minitest::Test
  P = Semver::Parsers

  CONFIG = <<~YAML.freeze
    DragonRuby/A:
      Description: "d"
      Enabled: true
      VersionAdded: "0.1"
      VersionChanged: "0.2"
      Reference: https://example.com
      EngineVersion: "7.25"
      DefinitionPaths:
        - mygame/app/**/*.rb
    DragonRuby/B:
      Enabled: pending
  YAML

  def test_cops_lists_the_top_level_keys
    assert_equal({ "DragonRuby/A" => "", "DragonRuby/B" => "" }, P.cops(CONFIG))
  end

  def test_cop_options_skips_description_reference_and_version_keys
    keys = P.cop_options(CONFIG).keys

    assert_equal [ "DragonRuby/A Enabled", "DragonRuby/A EngineVersion", "DragonRuby/A DefinitionPaths",
                   "DragonRuby/B Enabled" ].sort, keys.sort
  end

  def test_cop_options_reads_nested_values
    assert_equal '["mygame/app/**/*.rb"]', P.cop_options(CONFIG)["DragonRuby/A DefinitionPaths"]
  end

  def test_engine_builds_ignores_the_engine_label_and_cruby_list
    text = "---\n\"6.53\":\n  engine: \"x\"\n  cruby:\n    - \"3.4.11\"\n  missing:\n    - abs2\n    - arg\n"

    assert_equal({ "6.53" => "abs2, arg" }, P.engine_builds(text))
  end

  def test_gemspec_runtime_reads_dependencies
    text = "spec.add_dependency \"rubocop\", \"~> 1.91\"\n  spec.add_dependency \"lint_roller\", \"~> 1.1\"\n"

    assert_equal({ "rubocop" => "~> 1.91", "lint_roller" => "~> 1.1" }, P.gemspec_runtime(text))
  end

  def test_required_ruby_version
    assert_equal({ "required_ruby_version" => '">= 3.4"' },
P.required_ruby_version("  spec.required_ruby_version = \">= 3.4\"\n"))
    assert_empty P.required_ruby_version("nothing\n")
  end

  def test_cop_options_reads_a_cop_with_no_options_as_none
    assert_equal({ "DragonRuby/B Enabled" => "true" }, P.cop_options("DragonRuby/A:\nDragonRuby/B:\n  Enabled: true\n"))
  end

  def test_engine_builds_reads_a_build_with_no_body_as_an_empty_list
    assert_equal({ "6.53" => "" }, P.engine_builds("---\n\"6.53\":\n"))
  end

  def test_invalid_yaml_gives_an_unparsed_fact
    assert_equal [ "unparsed:yaml" ], P.cops("a: [\n").keys
    assert_equal [ "unparsed:yaml" ], P.engine_builds("- just\n- a list\n").keys
  end
end
