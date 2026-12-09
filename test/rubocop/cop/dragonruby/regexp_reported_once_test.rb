require "test_helper"

# Both cops run together: the invariant is that a regexp the engine trips over gets one report.
class RegexpReportedOnceTest < Minitest::Test
  COPS = [ RuboCop::Cop::DragonRuby::NoRegexp, RuboCop::Cop::DragonRuby::MrubyMethods ].freeze

  def reports_by_cop(source)
    CopRunner.run(COPS, source).offenses.group_by(&:cop_name).transform_values(&:size)
  end

  def test_a_missing_method_on_a_regexp_literal_is_reported_once_by_no_regexp
    [ '"a" =~ /a/', "/a/.match?(s)", "s&.match(/a/)", '"a".scan(/a/)' ].each do |source|
      assert_equal({ "DragonRuby/NoRegexp" => 1 }, reports_by_cop(source), source)
    end
  end

  def test_a_call_with_two_regexp_literals_gets_one_report_per_literal
    assert_equal({ "DragonRuby/NoRegexp" => 2 }, reports_by_cop("/a/.match(/b/)"))
  end

  def test_a_missing_method_on_a_regexp_constant_is_reported_by_both_cops
    expected = { "DragonRuby/NoRegexp" => 1, "DragonRuby/MrubyMethods" => 1 }

    assert_equal expected, reports_by_cop("Regexp.try_convert(x)")
  end
end
