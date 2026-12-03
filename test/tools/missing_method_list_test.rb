require "test_helper"
require_relative "../../tools/lib/missing_method_list"

class MissingMethodListTest < Minitest::Test
  def list(engine:, cruby:)
    MrubyMethodsTools::MissingMethodList.new(engine: engine, cruby: cruby)
  end

  def test_entry_is_the_union_of_cruby_names_minus_the_engine_names
    entry = list(engine: %w[map], cruby: { "3.4.11" => %w[map scan], "4.0.10" => %w[map strftime] }).entry("label")

    assert_equal %w[scan strftime], entry["missing"]
  end

  def test_entry_drops_double_underscore_names
    entry = list(engine: [], cruby: { "3.4.11" => %w[__id__ scan] }).entry("label")

    assert_equal %w[scan], entry["missing"]
  end

  def test_entry_is_sorted_and_unique
    entry = list(engine: [], cruby: { "3.4.11" => %w[b a b], "4.0.10" => %w[a c] }).entry("label")

    assert_equal %w[a b c], entry["missing"]
  end

  def test_entry_records_the_label_and_sorted_cruby_versions
    entry = list(engine: [], cruby: { "4.0.10" => [], "3.4.11" => [] }).entry("7 Apr 2026, git abc")

    assert_equal "7 Apr 2026, git abc", entry["engine"]
    assert_equal %w[3.4.11 4.0.10], entry["cruby"]
  end
end
