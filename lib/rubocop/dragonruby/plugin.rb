require "lint_roller"

module RuboCop
  module DragonRuby
    # Registers the DragonRuby department with RuboCop through lint_roller.
    class Plugin < LintRoller::Plugin
      #: () -> LintRoller::About
      def about
        LintRoller::About.new(
          name: "rubocop-dragonruby",
          version: VERSION,
          homepage: "https://github.com/eirvandelden/rubocop-dragonruby",
          description: "Flags Ruby that DragonRuby's runtime cannot run."
        )
      end

      #: (LintRoller::Context) -> bool
      def supported?(context)
        context.engine == :rubocop
      end

      #: (LintRoller::Context) -> LintRoller::Rules
      def rules(_context)
        LintRoller::Rules.new(type: :path, config_format: :rubocop, value: CONFIG_DEFAULT)
      end
    end
  end
end
