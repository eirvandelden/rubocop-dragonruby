module RuboCop
  module Cop
    module DragonRuby
      # DragonRuby's mRuby runtime lacks many core methods that CRuby has, for example `Time#strftime` and
      # `String#scan`. The game's tests run on CRuby and pass; the engine stops when it reaches the call.
      # The cop reports a call whose method name the configured engine build lacks, unless the project
      # defines that name itself. It matches names only, never receivers, so it can report a method of
      # the game's own object and can miss a call by symbol. It skips a call whose receiver or first
      # argument is a regexp literal: `DragonRuby/NoRegexp` reports the literal. It reports and never rewrites.
      #
      # @example
      #   # bad
      #   Time.now.strftime("%Y")
      #
      #   # good
      #   Time.now.year.to_s
      class MrubyMethods < Base
        MSG = "DragonRuby %<build>s's runtime has no `%<name>s`. Define it in the game or write it " \
              "another way." #: String
        OWNED_BY_OTHER_COPS = %i[private_class_method public_class_method].freeze #: Array[Symbol]

        # Stops the run before inspection when EngineVersion names no shipped build.
        #: () -> void
        def validate_config
          engine_build
        end

        #: () -> void
        def on_new_investigation
          @file_names = RuboCop::DragonRuby::DefinedNames.of(processed_source.ast)
        end

        #: (RuboCop::AST::SendNode) -> void
        def on_send(node)
          name = node.method_name
          return if regexp_operand?(node) || !reportable?(name)

          add_offense(node.loc.selector || node, message: format(MSG, build: engine_build, name: name))
        end
        alias on_csend on_send

        # Digest of the definition files, so RuboCop's result cache follows them.
        #: () -> String
        def external_dependency_checksum
          definition_files.checksum
        end

        private

        #: () -> RuboCop::DragonRuby::EngineBuild
        def engine_build
          @engine_build ||= RuboCop::DragonRuby::EngineBuild.fetch(cop_config["EngineVersion"].to_s)
        end

        # DragonRuby/NoRegexp reports the regexp literal, the root cause, so the expression gets one report.
        #: (RuboCop::AST::SendNode) -> bool
        def regexp_operand?(node)
          [ node.receiver, node.first_argument ].any? { |operand| operand&.regexp_type? }
        end

        #: (Symbol) -> bool
        def reportable?(name)
          !OWNED_BY_OTHER_COPS.include?(name) && engine_build.missing?(name) && !defined_in_project?(name)
        end

        #: (Symbol) -> bool
        def defined_in_project?(name)
          @file_names.include?(name) || definition_files.include?(name)
        end

        # Asked once per linted file: RuboCop builds a fresh cop for each file.
        #: () -> RuboCop::DragonRuby::DefinitionFiles
        def definition_files
          @definition_files ||= RuboCop::DragonRuby::DefinitionFiles.for(config, Array(cop_config["DefinitionPaths"]))
        end
      end
    end
  end
end
