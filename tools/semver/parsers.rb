module Semver
  # Pure functions: file text in, a Hash of fact => detail out. No git, no IO.
  module Parsers
    SKIPPED_OPTIONS = %w[Description Reference VersionAdded VersionChanged].freeze #: Array[String]

    #: (String) -> Hash[String, String]
    def self.cops(text)
      load_yaml(text) { |document| document.keys.to_h { |cop| [ cop, "" ] } }
    end

    #: (String) -> Hash[String, String]
    def self.cop_options(text)
      load_yaml(text) do |document|
        document.each_with_object({}) do |(cop, options), facts|
          mapping(options).each do |key, value|
            facts["#{cop} #{key}"] = value.inspect unless SKIPPED_OPTIONS.include?(key)
          end
        end
      end
    end

    #: (String) -> Hash[String, String]
    def self.engine_builds(text)
      load_yaml(text) { |document| document.transform_values { |build| Array(mapping(build)["missing"]).join(", ") } }
    end

    #: (String) -> Hash[String, String]
    def self.gemspec_runtime(text)
      text.scan(/^\s*\w+\.add_dependency\s+(.+)$/).flatten.to_h do |args|
        name, *requirements = args.scan(/["']([^"']+)["']/).flatten
        [ name, requirements.join(", ") ]
      end
    end

    #: (String) -> Hash[String, String]
    def self.required_ruby_version(text)
      match = text.match(/^\s*\w+\.required_ruby_version\s*=\s*(.+)$/)
      match ? { "required_ruby_version" => match[1].strip } : {}
    end

    #: (String) { (Hash[String, untyped]) -> Hash[String, String] } -> Hash[String, String]
    def self.load_yaml(text)
      document = YAML.safe_load(text)
      document.is_a?(Hash) ? yield(document) : { "unparsed:yaml" => text }
    rescue Psych::Exception
      { "unparsed:yaml" => text }
    end

    # A key with nothing under it loads as nil: read it as no options.
    #: (untyped) -> Hash[String, untyped]
    def self.mapping(value)
      value.is_a?(Hash) ? value : {}
    end

    private_class_method :load_yaml, :mapping
  end
end
