require "test_helper"

class CombinedCorrectionTest < Minitest::Test
  COPS = [ RuboCop::Cop::DragonRuby::PrivateClassMethod, RuboCop::Cop::DragonRuby::PublicClassMethod ].freeze

  def test_corrects_calls_of_both_cops_in_one_file
    source = <<~RUBY
      class A
        def self.a; end
        def self.b; end
        private_class_method :a
        public_class_method :b
      end

      module B
        public_class_method "c"
      end
    RUBY

    corrected = CopRunner.correct(COPS, source)

    assert_includes corrected, "  class << self\n    private :a\n  end\n"
    assert_includes corrected, "  class << self\n    public :b\n  end\n"
    assert_includes corrected, "  class << self\n    public \"c\"\n  end\n"
    assert_empty CopRunner.run(COPS, corrected).offenses
  end
end
