require "test_helper"
require_relative "../../tools/regexp_probe/app/regexp_cases"

class RegexpCasesTest < Minitest::Test
  def test_every_case_is_ok_on_cruby
    lines = RegexpCases.results

    assert_equal RegexpCases::CASES.size + RegexpCases::CONTROLS.size, lines.size
    assert_empty lines.grep_v(/\A\w+: OK /)
  end

  def test_a_raising_case_writes_its_class_and_message
    line = RegexpCases.line("boom", -> { raise NameError, "uninitialized constant Regexp" })

    assert_equal "boom: RAISED NameError: uninitialized constant Regexp", line
  end
end
