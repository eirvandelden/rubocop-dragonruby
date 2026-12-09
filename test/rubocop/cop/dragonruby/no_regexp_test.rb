require "test_helper"

class NoRegexpTest < Minitest::Test
  COP = RuboCop::Cop::DragonRuby::NoRegexp

  def run_cop(source)
    CopRunner.run([ COP ], source)
  end

  def reported(source)
    run_cop(source).offenses.map { |offense| offense.location.source }
  end

  def test_reports_a_slash_literal
    offenses = run_cop("x = /a/\n").offenses

    assert_equal [ "/a/" ], offenses.map { |offense| offense.location.source }
    assert_equal [ 1 ], offenses.map(&:line)
  end

  def test_reports_a_percent_r_literal
    assert_equal [ "%r{a}" ], reported("x = %r{a}")
  end

  def test_reports_an_interpolated_literal
    assert_equal [ "/\#{name}/" ], reported('x = /#{name}/')
  end

  def test_reports_the_constant_of_regexp_new
    assert_equal [ "Regexp" ], reported('Regexp.new("a")')
  end

  def test_reports_a_top_level_regexp_constant
    assert_equal [ "::Regexp" ], reported('::Regexp.new("a")')
  end

  def test_reports_regexp_inside_defined
    assert_equal [ "Regexp" ], reported("defined?(Regexp)")
  end

  def test_reports_a_match_data_constant
    assert_equal [ "MatchData" ], reported("MatchData")
  end

  def test_reports_a_namespaced_constant_once
    assert_equal [ "Regexp" ], reported("Regexp::IGNORECASE")
  end

  def test_reports_a_regexp_superclass
    assert_equal [ "Regexp" ], reported("class Pattern < Regexp; end")
  end

  def test_ignores_a_constant_under_another_namespace
    assert_empty reported("Game::Regexp\nGame::MatchData.new")
  end

  def test_ignores_a_class_or_module_definition_name
    assert_empty reported("class Regexp; end\nmodule MatchData; end")
  end

  def test_ignores_a_string
    assert_empty reported(%("Regexp"\n:MatchData))
  end

  def test_reports_a_literal_in_a_when_clause
    assert_equal [ "/a/" ], reported("case name when /a/ then 1 end")
  end

  def test_message_names_the_constant_and_the_workaround
    message = run_cop("x = /a/").offenses.first.message

    assert_includes message, "DragonRuby's runtime has no `Regexp`"
    assert_includes message, "the engine raises `uninitialized constant Regexp` when this runs"
    assert_includes message, "String methods"
    assert_includes message, "with a string"
  end

  def test_message_names_match_data
    assert_includes run_cop("MatchData").offenses.first.message, "has no `MatchData`"
  end

  def test_does_not_autocorrect
    result = run_cop("x = /a/\nRegexp.new(\"a\")\n")

    assert_equal result.source, result.corrected
    refute(result.offenses.any?(&:corrected?))
  end
end
