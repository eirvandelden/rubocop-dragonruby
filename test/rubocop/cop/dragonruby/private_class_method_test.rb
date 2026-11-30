require "test_helper"
require "support/class_method_cop_tests"

class PrivateClassMethodTest < Minitest::Test
  include ClassMethodCopTests

  def test_reports_private_class_method
    result = run_cop("class Loader\n  def self.read_json; end\n  private_class_method :read_json\nend\n")

    assert_equal [ "DragonRuby/PrivateClassMethod" ], result.offenses.map(&:cop_name)
    assert_equal 3, result.offenses.first.line
  end

  private

  def cop_class = RuboCop::Cop::DragonRuby::PrivateClassMethod

  def method_name = "private_class_method"

  def visibility = "private"
end
