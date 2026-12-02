require "digest"
require "set"

module RuboCop
  module DragonRuby
    # The method names the definition paths define: the files the `DefinitionPaths` globs match.
    class DefinitionFiles
      SNAPSHOTS = ObjectSpace::WeakKeyMap.new #: untyped
      PARSED = {} #: Hash[Array[untyped], Set[Symbol]]
      private_constant :SNAPSHOTS, :PARSED

      # One snapshot per RuboCop::Config object, so all fresh per-file cops of one team share it.
      #: (RuboCop::Config, Array[String]) -> DefinitionFiles
      def self.for(config, patterns)
        SNAPSHOTS[config] ||= {}
        SNAPSHOTS[config][patterns] ||= new(
          patterns, base_dir: config.base_dir_for_path_parameters,
                    ruby_version: config.target_ruby_version, parser_engine: config.parser_engine
        )
      end

      #: (Array[String], base_dir: String, ruby_version: Float, ?parser_engine: Symbol) -> void
      def initialize(patterns, base_dir:, ruby_version:, parser_engine: :default)
        @patterns = patterns
        @base_dir = base_dir
        @ruby_version = ruby_version
        @parser_engine = parser_engine
      end

      #: (Symbol) -> bool
      def include?(name)
        names.include?(name)
      end

      # SHA256 over the sorted "path:content digest" lines.
      #: () -> String
      def checksum
        lines = sources.map { |path, source| "#{path}:#{Digest::SHA256.hexdigest(source)}" }
        Digest::SHA256.hexdigest(lines.join("\n"))
      end

      private

      #: () -> Set[Symbol]
      def names
        @names ||= sources.values.map { |source| parsed_names(source) }.reduce(Set.new, :|)
      end

      # A path that cannot be read, such as a broken symlink or a file without permission, defines nothing.
      #: () -> Hash[String, String]
      def sources
        @sources ||= paths.to_h { |path| [ path, read(path) ] }.compact
      end

      # Only regular files: a directory or a broken symlink that matches a glob is not a definition file.
      #: () -> Array[String]
      def paths
        @paths ||= @patterns.flat_map { |pattern| Dir.glob(File.expand_path(pattern, @base_dir)) }
                            .select { |path| File.file?(path) }.uniq.sort
      end

      #: (String) -> String?
      def read(path)
        File.read(path)
      rescue SystemCallError
        nil
      end

      #: (String) -> Set[Symbol]
      def parsed_names(source)
        key = [ Digest::SHA256.hexdigest(source), @ruby_version, @parser_engine ]
        PARSED[key] ||= defined_names(RuboCop::ProcessedSource.new(source, @ruby_version, nil,
parser_engine: @parser_engine))
      end

      #: (RuboCop::ProcessedSource) -> Set[Symbol]
      def defined_names(processed)
        processed.valid_syntax? ? DefinedNames.of(processed.ast) : Set.new
      end
    end
  end
end
