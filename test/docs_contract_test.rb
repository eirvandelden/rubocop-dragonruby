require "test_helper"
require "support/docs_contract"
require "tmpdir"

class DocsContractTest < Minitest::Test
  ROOT = Pathname.new(__dir__).join("..").expand_path
  DOCS = ROOT.join("docs/cops/dragonruby")

  def test_every_cop_has_an_evidence_doc_with_error_text_project_build_and_workaround
    cop_names = dragonruby_cops.map(&:cop_name)

    refute_empty cop_names
    assert_empty cop_names.flat_map { |name| DocsContract.problems(name, DOCS) }
  end

  def test_every_cop_has_a_default_config_entry
    config = YAML.safe_load_file(ROOT.join("config/default.yml"))

    assert_equal dragonruby_cops.map(&:cop_name).sort, config.keys.sort
  end

  def test_contract_fails_for_a_cop_without_a_doc
    Dir.mktmpdir do |dir|
      problems = DocsContract.problems("DragonRuby/NoSuchCop", Pathname.new(dir))

      assert_equal [ "DragonRuby/NoSuchCop: missing doc #{dir}/no_such_cop.md" ], problems
    end
  end

  def test_contract_fails_for_a_doc_missing_a_field
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, "thin_cop.md"), "## Evidence\n\n- Project: triple-triad\n")
      rules = { "DragonRuby/ThinCop" => { error_text: /^- Error text: `/, privacy: false } }
      problems = DocsContract.problems("DragonRuby/ThinCop", Pathname.new(dir), rules)

      assert_includes problems, "DragonRuby/ThinCop: missing field Error text"
      assert_includes problems, "DragonRuby/ThinCop: missing field Engine build"
      assert_includes problems, "DragonRuby/ThinCop: missing heading ## Workaround"
    end
  end

  def test_contract_fails_for_a_cop_without_a_contract_row
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, "new_cop.md"), "## Evidence\n")

      problems = DocsContract.problems("DragonRuby/NewCop", Pathname.new(dir))

      assert_equal [ "DragonRuby/NewCop: no contract rule" ], problems
    end
  end

  def test_contract_fails_for_a_privacy_cop_without_the_statement
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, "private_class_method.md"), full_doc("- Error text: `:a method missing on ~Class~.`"))
      problems = DocsContract.problems("DragonRuby/PrivateClassMethod", Pathname.new(dir))

      assert_equal [ "DragonRuby/PrivateClassMethod: missing privacy statement" ], problems
    end
  end

  def test_every_cop_has_a_contract_row
    assert_empty dragonruby_cops.map(&:cop_name) - DocsContract::RULES.keys
  end

  def test_readme_tells_consumers_to_target_ruby_3_0
    assert_includes ROOT.join("README.md").read, "TargetRubyVersion: 3.0"
  end

  private

  def dragonruby_cops
    RuboCop::Cop::Registry.global.select { |cop| cop.department == :DragonRuby }
  end

  def full_doc(error_line)
    "## Evidence\n\n#{error_line}\n- Project: x\n- Engine build: y\n\n## Workaround\n## Autocorrect\n## Examples\n"
  end
end
