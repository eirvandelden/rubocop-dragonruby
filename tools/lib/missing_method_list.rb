module MrubyMethodsTools
  # Computes the missing-method list of one engine build: the method names the host CRubies have
  # and the engine lacks.
  class MissingMethodList
    #: (engine: Array[String], cruby: Hash[String, Array[String]]) -> void
    def initialize(engine:, cruby:)
      @engine = engine
      @cruby = cruby
    end

    # {"engine" => label, "cruby" => sorted versions, "missing" => sorted union(cruby) - engine - /\A__/}
    #: (String) -> Hash[String, untyped]
    def entry(engine_label)
      { "engine" => engine_label, "cruby" => @cruby.keys.sort, "missing" => missing }
    end

    private

    #: () -> Array[String]
    def missing
      (@cruby.values.flatten.uniq - @engine).reject { |name| name.start_with?("__") }.sort
    end
  end
end
