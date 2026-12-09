module RuboCop
  module Cop
    module DragonRuby
      # DragonRuby's mRuby runtime has no `Regexp` and no `MatchData`. A regexp literal or a reference to
      # either constant passes the game's CRuby tests and RuboCop, then raises `uninitialized constant`
      # when the engine runs it; at a file's top level or in a class body the file fails to load. The cop
      # reports each regexp literal and each reference to the top-level `Regexp` or `MatchData`. It
      # reports and never rewrites: a string pattern differs from a regexp in escapes and backreferences.
      # Ported from MatheusRich's gist, which reports regexp literals.
      #
      # @example
      #   # bad
      #   name.match?(/\A\d+\z/)
      #
      #   # good
      #   name.each_char.all? { |char| char.between?("0", "9") }
      class NoRegexp < Base
        MSG = "DragonRuby's runtime has no `%<name>s`; the engine raises `uninitialized constant %<name>s` " \
              "when this runs. Use String methods such as `include?`, `start_with?`, `index` or `split` " \
              "with a string." #: String
        NAMES = %i[Regexp MatchData].freeze #: Array[Symbol]

        #: (RuboCop::AST::RegexpNode) -> void
        def on_regexp(node)
          add_offense(node, message: format(MSG, name: :Regexp))
        end

        #: (RuboCop::AST::ConstNode) -> void
        def on_const(node)
          return unless read?(node)

          add_offense(node, message: format(MSG, name: node.short_name))
        end

        private

        #: (RuboCop::AST::ConstNode) -> bool
        def read?(node)
          NAMES.include?(node.short_name) && top_level?(node) && !definition_name?(node)
        end

        # `Regexp` or `::Regexp`; never `Game::Regexp`.
        #: (RuboCop::AST::ConstNode) -> bool
        def top_level?(node)
          node.namespace.nil? || node.namespace.cbase_type?
        end

        # The name of a `class` or `module` definition defines the constant; it does not read it.
        #: (RuboCop::AST::ConstNode) -> bool
        def definition_name?(node)
          parent = node.parent
          return false unless parent&.type?(:class, :module)

          parent.identifier.equal?(node)
        end
      end
    end
  end
end
