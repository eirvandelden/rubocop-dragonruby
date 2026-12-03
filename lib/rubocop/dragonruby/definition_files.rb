require "digest"
require "set"

module RuboCop
  module DragonRuby
    # The method names the definition paths define: the files the `DefinitionPaths` globs match.
    class DefinitionFiles
      SNAPSHOTS = ObjectSpace::WeakKeyMap.new #: untyped
      private_constant :SNAPSHOTS

      # One snapshot per RuboCop::Config object and patterns, reused while it is current. All per-file
      # cops of one run share it, and an editor server that keeps one Config still sees each saved change.
      #: (RuboCop::Config, Array[String]) -> DefinitionFiles
      def self.for(config, patterns)
        snapshots = (SNAPSHOTS[config] ||= {})
        snapshot = snapshots[patterns]
        return snapshot if snapshot&.current?

        snapshots[patterns] = new(patterns, base_dir: config.base_dir_for_path_parameters,
                                            ruby_version: config.target_ruby_version,
                                            parser_engine: config.parser_engine)
      end

      #: (Array[String], base_dir: String, ruby_version: Float, ?parser_engine: Symbol) -> void
      def initialize(patterns, base_dir:, ruby_version:, parser_engine: :default)
        @patterns = patterns
        @base_dir = base_dir
        @ruby_version = ruby_version
        @parser_engine = parser_engine
        @stamp = stamp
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

      # True while the globs match the same files and each keeps its size and modification time.
      #: () -> bool
      def current?
        @stamp == stamp
      end

      private

      #: () -> Array[[String, untyped]]
      def stamp
        matching_files.map { |path| [ path, file_stat(path)&.then { |stat| [ stat.size, stat.mtime ] } ] }
      end

      # Only regular files: a directory or a broken symlink that matches a glob is not a definition file.
      #: () -> Array[String]
      def matching_files
        @patterns.flat_map { |pattern| Dir.glob(File.expand_path(pattern, @base_dir)) }
                 .select { |path| File.file?(path) }.uniq.sort
      end

      #: (String) -> File::Stat?
      def file_stat(path)
        File.stat(path)
      rescue SystemCallError
        nil
      end

      #: () -> Set[Symbol]
      def names
        @names ||= sources.values.map { |source| parsed_names(source) }.reduce(Set.new, :|)
      end

      # A path that cannot be read, such as a file without permission, defines nothing.
      #: () -> Hash[String, String]
      def sources
        @sources ||= paths.to_h { |path| [ path, read(path) ] }.compact
      end

      #: () -> Array[String]
      def paths
        @stamp.map(&:first)
      end

      #: (String) -> String?
      def read(path)
        File.read(path)
      rescue SystemCallError
        nil
      end

      #: (String) -> Set[Symbol]
      def parsed_names(source)
        processed = RuboCop::ProcessedSource.new(source, @ruby_version, nil, parser_engine: @parser_engine)
        processed.valid_syntax? ? DefinedNames.of(processed.ast) : Set.new
      end
    end
  end
end
