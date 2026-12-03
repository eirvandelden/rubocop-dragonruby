require "set"
require "yaml"

module RuboCop
  module DragonRuby
    # One released DragonRuby engine and the method names its runtime lacks.
    class EngineBuild
      @loaded = {} #: Hash[String, Hash[String, untyped]]

      class << self
        # Raises RuboCop::ValidationError: 'Unknown DragonRuby EngineVersion "9.9". Shipped builds: 6.53, 7.25.'
        #: (String, ?path: Pathname) -> EngineBuild
        def fetch(version, path: MRUBY_METHODS)
          builds = builds_at(path)
          entry = builds.fetch(version) { raise ValidationError, unknown(version, builds) }
          new(version, entry)
        end

        private

        #: (Pathname) -> Hash[String, untyped]
        def builds_at(path)
          @loaded[path.to_s] ||= YAML.safe_load_file(path.to_s)
        end

        #: (String, Hash[String, untyped]) -> String
        def unknown(version, builds)
          "Unknown DragonRuby EngineVersion #{version.inspect}. Shipped builds: #{builds.keys.join(", ")}."
        end
      end

      #: (String, Hash[String, untyped]) -> void
      def initialize(version, entry)
        @version = version
        @missing = entry.fetch("missing").to_set(&:to_sym)
      end

      #: (Symbol) -> bool
      def missing?(name)
        @missing.include?(name)
      end

      #: () -> String
      def to_s
        @version
      end
    end
  end
end
