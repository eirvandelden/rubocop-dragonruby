require_relative "semver_test_helper"

class AgentRulesTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)

  def test_agents_md_names_fragment_folder_and_level_rules
    text = File.read(File.join(ROOT, "AGENTS.md"))

    assert_includes text, "changelog.d/<branch-slug>.md"
    %w[major minor patch].each { |level| assert_match(/`level: #{level}`/, text) }
    assert_match(/never edit `lib\/rubocop\/dragonruby\/version\.rb`/i, text)
    assert_match(/never edit .*`CHANGELOG\.md`/i, text)
  end

  def test_readme_install_snippet_pins_a_tag
    text = File.read(File.join(ROOT, "README.md"))

    assert_match(/tag: "\d+\.\d+\.\d+"/, text)
    assert_includes text, "CHANGELOG.md"
  end
end
