# The behaviour both class-method cops share. A test class includes it and names its cop through
# `cop_class`, `method_name` (the call the engine lacks) and `visibility` (the keyword that replaces it).
module ClassMethodCopTests
  UNCORRECTABLE = {
    explicit_receiver: "class A\n  def self.a; end\n  Foo.%<m>s :a\nend\n",
    safe_navigation_receiver: "class A\n  def self.a; end\n  Foo&.%<m>s :a\nend\n",
    inline_def: "class A\n  %<m>s def self.a; end\nend\n",
    splat: "class A\n  %<m>s(*names)\nend\n",
    variable: "class A\n  name = :a\n  %<m>s name\nend\n",
    array: "class A\n  %<m>s [:a, :b]\nend\n",
    no_arguments: "class A\n  %<m>s\nend\n",
    inside_singleton_class: "class A\n  class << self\n    %<m>s :a\n  end\nend\n",
    inside_class_new_block: "class A\n  Class.new do\n    %<m>s :a\n  end\nend\n",
    inside_method: "class A\n  def build\n    %<m>s :a\n  end\nend\n",
    inside_conditional: "class A\n  if RUBY_VERSION\n    %<m>s :a\n  end\nend\n",
    after_semicolon: "class A; %<m>s :a; end\n",
    multiline_after_semicolon: "class A\n  x = 1; %<m>s :a\nend\n",
    inside_explicit_begin: "class A\n  begin\n    %<m>s :a\n  end\nend\n",
    heredoc_argument: "class A\n  %<m>s(<<~NAME)\n    a\n  NAME\nend\n",
    interpolated_argument: "class A\n  %<m>s :\"a\#{1}\"\nend\n",
    interpolated_string_argument: "class A\n  %<m>s \"a\#{1}\"\nend\n",
    used_as_value: "class A < %<m>s(:a)\nend\n",
    comment_inside_arguments: "class A\n  %<m>s :a, # keep me\n    :b\nend\n"
  }.freeze #: Hash[Symbol, String]

  UNCORRECTABLE.each do |name, template|
    define_method(:"test_reports_without_correcting_#{name}") do
      source = format(template, m: method_name)
      result = run_cop(source)

      assert_equal 1, result.offenses.size, "expected one offense for #{name}"
      assert_equal source, result.corrected
    end
  end

  def test_reports_each_call_once
    result = run_cop(<<~RUBY)
      class A
        #{method_name} :a
        #{method_name} :b
      end
    RUBY

    assert_equal 2, result.offenses.size
  end

  def test_message_names_the_engine_and_the_workaround_and_not_privacy
    message = run_cop("class A\n  #{method_name} :a\nend\n").offenses.first.message

    assert_includes message, "DragonRuby"
    assert_includes message, "`#{method_name}`"
    assert_includes message, "class << self"
    assert_includes message, "`#{visibility}`"
    assert_includes message, "does not enforce"
  end

  def test_corrects_literal_symbol_arguments_in_class_body
    source = "class Loader\n  def self.a; end\n  #{method_name} :a, :b\nend\n"
    expected = "class Loader\n  def self.a; end\n  class << self\n    #{visibility} :a, :b\n  end\nend\n"

    assert_equal expected, correct(source)
  end

  def test_corrects_call_nested_in_module
    source = "module Outer\n  class Inner\n    #{method_name}(:a)\n  end\nend\n"
    expected = "module Outer\n  class Inner\n    class << self\n      #{visibility} :a\n    end\n  end\nend\n"

    assert_equal expected, correct(source)
  end

  def test_corrects_a_call_with_a_trailing_comment_and_keeps_the_comment
    source = "class A\n  #{method_name} :a # used by build\nend\n"
    expected = "class A\n  class << self\n    #{visibility} :a\n  end # used by build\nend\n"

    assert_equal expected, correct(source)
  end

  def test_corrects_string_argument
    expected = "class A\n  class << self\n    #{visibility} \"a\"\n  end\nend\n"

    assert_equal expected, correct("class A\n  #{method_name} \"a\"\nend\n")
  end

  def test_corrects_sole_statement_and_each_statement_of_a_multi_statement_body
    sole = "module M\n  #{method_name} :a\nend\n"
    many = "class A\n  #{method_name} :a\n  def b; end\n  #{method_name} :b\nend\n"

    assert_equal "module M\n  class << self\n    #{visibility} :a\n  end\nend\n", correct(sole)
    assert_equal 2, correct(many).scan("class << self").size
  end

  def test_correction_parses_at_ruby_3_0_and_second_pass_changes_nothing
    once = correct(mixed_source)

    assert_equal once, correct(once)
  end

  def test_corrected_calls_leave_no_offense_and_uncorrectable_calls_keep_theirs
    corrected = correct(mixed_source)

    assert_equal 1, run_cop(corrected).offenses.size
    assert_includes corrected, "Foo.#{method_name} :c"
  end

  def test_correction_moves_no_def
    defs = ->(source) { source.lines.grep(/\bdef\b/).map(&:strip) }

    assert_equal defs.call(mixed_source), defs.call(correct(mixed_source))
  end

  private

  def mixed_source
    <<~RUBY
      class A
        def self.a; end
        #{method_name} :a
        def self.b; end
        #{method_name} "b"
        Foo.#{method_name} :c
      end
    RUBY
  end

  def run_cop(source)
    CopRunner.run([ cop_class ], source)
  end

  def correct(source)
    run_cop(source).corrected
  end
end
