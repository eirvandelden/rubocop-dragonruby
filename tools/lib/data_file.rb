require "json"
require "yaml"

module MrubyMethodsTools
  # The shipped YAML file of missing-method lists, one entry per engine build.
  class DataFile
    #: (String | Pathname) -> void
    def initialize(path)
      @path = path.to_s
    end

    # Replaces one build, keeps the others, writes builds oldest version first.
    #: (String, Hash[String, untyped]) -> void
    def store(build, entry)
      builds = stored.merge(build => entry).sort_by { |name, _| Gem::Version.new(name) }.to_h
      File.write(@path, "---\n#{builds.map { |name, body| render(name, body) }.join}")
    end

    private

    #: () -> Hash[String, untyped]
    def stored
      File.exist?(@path) ? YAML.safe_load_file(@path) : {}
    end

    # Hand-written so that sequences are indented under their key, as the YAML linter wants.
    #: (String, Hash[String, untyped]) -> String
    def render(name, body)
      lines = [ "#{JSON.generate(name)}:", "  engine: #{JSON.generate(body["engine"])}" ]
      lines += list("cruby", body["cruby"]) + list("missing", body["missing"])
      "#{lines.join("\n")}\n"
    end

    #: (String, Array[String]) -> Array[String]
    def list(key, values)
      return [ "  #{key}: []" ] if values.empty?

      [ "  #{key}:" ] + values.map { |value| "    - #{JSON.generate(value)}" }
    end
  end
end
