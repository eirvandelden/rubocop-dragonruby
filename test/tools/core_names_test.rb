require "test_helper"
require_relative "../../tools/mruby_probe/app/core_names"

class CoreNamesTest < Minitest::Test
  def test_list_is_sorted_unique_strings_under_cruby
    names = CoreNames.list

    assert_equal names.sort.uniq, names
    assert(names.all?(String))
  end

  def test_list_holds_names_of_the_core_classes
    assert_includes CoreNames.list, "strftime"
    assert_includes CoreNames.list, "map"
  end
end
