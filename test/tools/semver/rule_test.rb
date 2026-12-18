require_relative "semver_test_helper"

class RuleTest < Minitest::Test
  LINES = ->(text) { text.lines.to_h { |line| line.chomp.split("=", 2) } }

  def rule(**levels)
    defaults = { added: Semver::Level::MINOR, removed: Semver::Level::MAJOR, changed: Semver::Level::PATCH }
    Semver::Rule.new(id: "pins", glob: "config/*.txt", parser: LINES, **defaults, **levels)
  end

  def levels(before, after)
    rule.findings(path: "config/a.txt", before: before, after: after).map { |finding| finding.level.to_s }
  end

  def test_findings_for_added_removed_and_changed_facts
    assert_equal %w[minor], levels(nil, "a=1\n")
    assert_equal %w[major], levels("a=1\n", nil)
    assert_equal %w[patch], levels("a=1\n", "a=2\n")
  end

  def test_a_nil_level_is_not_detected
    assert_empty rule(changed: nil).findings(path: "p", before: "a=1\n", after: "a=2\n")
  end

  def test_match_follows_the_glob
    assert_equal [ true, false ], [ "config/a.txt", "lib/config/a.txt" ].map { |path| rule.match?(path) }
  end

  def test_a_callable_level_sees_the_fact_value
    callable = ->(_key, value) { value.strip == "1" ? Semver::Level::MAJOR : nil }
    findings = rule(added: callable).findings(path: "p", before: nil, after: "a=1\nb=2\n")

    assert_equal %w[major], findings.map { |finding| finding.level.to_s }
  end

  def test_an_unparsed_marker_is_major
    findings = rule(added: Semver::Level::PATCH).findings(path: "p", before: nil, after: "unparsed:x=1\n")

    assert_equal %w[major], findings.map { |finding| finding.level.to_s }
  end

  def test_the_repository_rules_are_registered
    assert_equal %w[cops cop_options engine_builds gemspec ruby], Semver::Rule::ALL.map(&:id)
  end
end
