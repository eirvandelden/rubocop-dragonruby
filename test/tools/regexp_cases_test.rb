require "test_helper"
require_relative "../../tools/regexp_probe/app/regexp_cases"
require_relative "../support/cop_runner"

class RegexpCasesTest < Minitest::Test
  CASES_FILE = File.expand_path("../../tools/regexp_probe/app/regexp_cases.rb", __dir__)

  def test_every_case_is_ok_on_cruby
    lines = RegexpCases.results

    assert_equal RegexpCases::CASES.size + RegexpCases::CONTROLS.size, lines.size
    assert_empty lines.grep_v(/\A\w+: OK /)
  end

  def test_a_raising_case_writes_its_class_and_message
    line = RegexpCases.line("boom", -> { raise NameError, "uninitialized constant Regexp" })

    assert_equal "boom: RAISED NameError: uninitialized constant Regexp", line
  end

  def test_no_regexp_reports_each_regexp_case_once_and_no_control
    offenses = CopRunner.run([ RuboCop::Cop::DragonRuby::NoRegexp ], File.read(CASES_FILE)).offenses
    reported = offenses.map(&:line)

    assert_equal reported.uniq, reported
    assert_equal case_lines(RegexpCases::CASES.keys), reported.sort
    assert_empty case_lines(RegexpCases::CONTROLS.keys) & reported
  end

  private

  # Each case sits alone on one line: `    "name" => -> { ... },`.
  def case_lines(names)
    File.readlines(CASES_FILE).each_with_index.filter_map do |text, index|
      index + 1 if names.any? { |name| text.start_with?("    #{name.inspect} =>") }
    end
  end
end
