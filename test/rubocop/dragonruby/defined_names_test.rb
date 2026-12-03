require "test_helper"

class DefinedNamesTest < Minitest::Test
  def names(source)
    RuboCop::DragonRuby::DefinedNames.of(CopRunner.processed_source(source).ast)
  end

  def test_def_and_defs
    assert_equal Set[:scan, :build], names("def scan; end\ndef self.build; end")
  end

  def test_attr_reader_writer_and_accessor_names
    assert_equal Set[:a, :b=, :c, :c=], names("attr_reader :a\nattr_writer :b\nattr_accessor :c")
  end

  def test_attr_writer_defines_only_the_writer
    assert_equal Set[:scan=], names("attr_writer :scan")
  end

  def test_alias_and_alias_method_take_the_new_name
    assert_equal Set[:one, :two], names("alias one x\nalias_method :two, :y")
  end

  def test_define_method_with_a_literal_name
    assert_equal Set[:scan, :strftime], names("define_method(:scan) {}\ndefine_method(\"strftime\") {}")
  end

  def test_define_method_with_a_variable_is_ignored
    assert_empty names("define_method(name) {}")
  end

  def test_names_in_comments_and_strings_do_not_count
    assert_empty names("# def scan\nputs \"def scan\"")
  end

  def test_nil_tree_defines_nothing
    assert_empty RuboCop::DragonRuby::DefinedNames.of(nil)
  end
end
