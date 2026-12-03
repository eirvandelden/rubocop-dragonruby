require "set"

module RuboCop
  module DragonRuby
    # The method names one syntax tree defines. A definition needs a literal name.
    class DefinedNames
      ATTRIBUTES = %i[attr_reader attr_writer attr_accessor].freeze #: Array[Symbol]
      NAMING_FIRST_ARGUMENT = %i[alias_method define_method].freeze #: Array[Symbol]

      # attr_writer and attr_accessor add "name="; alias and alias_method take the new name;
      # define_method counts only with a symbol or string literal. A nil tree defines nothing.
      #: (RuboCop::AST::Node?) -> Set[Symbol]
      def self.of(node)
        return Set.new if node.nil?

        node.each_node(:def, :defs, :alias, :send).flat_map { |found| new(found).names }.to_set
      end

      private_class_method :new

      #: (RuboCop::AST::Node) -> void
      def initialize(node)
        @node = node
      end

      #: () -> Array[Symbol]
      def names
        case @node.type
        when :def, :defs then [ @node.method_name ]
        when :alias then literal_names([ @node.new_identifier ])
        else send_names
        end
      end

      private

      #: (Array[RuboCop::AST::Node]) -> Array[Symbol]
      def literal_names(nodes)
        nodes.filter_map { |node| node.value.to_sym if node.sym_type? || node.str_type? }
      end

      #: () -> Array[Symbol]
      def send_names
        method = @node.method_name
        return attribute_names(method) if ATTRIBUTES.include?(method)

        NAMING_FIRST_ARGUMENT.include?(method) ? literal_names(@node.arguments.first(1)) : []
      end

      #: (Symbol) -> Array[Symbol]
      def attribute_names(method)
        names = literal_names(@node.arguments)
        writers = names.map { |name| :"#{name}=" }
        { attr_reader: names, attr_writer: writers, attr_accessor: names + writers }.fetch(method)
      end
    end
  end
end
