module RuboCop
  module Cop
    module DragonRuby
      # DragonRuby's mRuby runtime has no `Module#private_class_method`. The engine stops at startup with
      # `* ERROR: :private_class_method method missing on ~Class~.`. The engine accepts `private` inside
      # `class << self` but does not enforce privacy, so the rewrite fixes the crash only.
      #
      # @example
      #   # bad
      #   class Loader
      #     private_class_method :read_json
      #   end
      #
      #   # good
      #   class Loader
      #     class << self
      #       private :read_json
      #     end
      #   end
      class PrivateClassMethod < Base
        extend AutoCorrector

        MSG = "DragonRuby's runtime has no `private_class_method` (the engine stops with " \
              "`:private_class_method method missing on ~Class~`). Use `class << self` with `private`. " \
              "The engine does not enforce privacy, so this only fixes the crash." #: String
        RESTRICT_ON_SEND = %i[private_class_method].freeze #: Array[Symbol]

        #: (RuboCop::AST::SendNode) -> void
        def on_send(node)
          add_offense(node) do |corrector|
            corrector.replace(node, singleton_block(node)) if rewritable?(node)
          end
        end
        alias on_csend on_send

        private

        #: (RuboCop::AST::SendNode) -> bool
        def rewritable?(node)
          !node.receiver && body_level?(node) && starts_line?(node) && literal_names?(node) && !comment_inside?(node)
        end

        # The node is the class or module body, or a statement of its bare begin (no `begin` keyword).
        #: (RuboCop::AST::SendNode) -> bool
        def body_level?(node)
          statement = bare_begin?(node.parent) ? node.parent : node
          owner = statement.parent
          !owner.nil? && owner.type?(:class, :module) && owner.body.equal?(statement)
        end

        #: (RuboCop::AST::Node?) -> bool
        def bare_begin?(node)
          !node.nil? && node.begin_type? && node.loc.begin.nil?
        end

        #: (RuboCop::AST::SendNode) -> bool
        def starts_line?(node)
          node.source_range.source_line[0, node.loc.column].strip.empty?
        end

        #: (RuboCop::AST::SendNode) -> bool
        def literal_names?(node)
          node.arguments? && node.arguments.all? { |name| name.sym_type? || plain_string?(name) }
        end

        #: (RuboCop::AST::Node) -> bool
        def plain_string?(name)
          name.str_type? && !name.heredoc?
        end

        # A rewrite rebuilds the call from its arguments, so a comment inside the call would be lost.
        #: (RuboCop::AST::SendNode) -> bool
        def comment_inside?(node)
          processed_source.comments.any? { |comment| node.source_range.contains?(comment.source_range) }
        end

        #: (RuboCop::AST::SendNode) -> String
        def singleton_block(node)
          pad = node.source_range.source_line[0, node.loc.column]
          names = node.arguments.map(&:source).join(", ")
          "class << self\n#{pad}  private #{names}\n#{pad}end"
        end
      end
    end
  end
end
