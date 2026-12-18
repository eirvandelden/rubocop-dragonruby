module Semver
  # The repo-specific part of a release: which files carry the version and the changelog.
  module Stamp
    VERSION_FILE = "lib/rubocop/dragonruby/version.rb" #: String
    LOCKFILE = "Gemfile.lock" #: String
    COP_CONFIG = "config/default.yml" #: String
    CHANGELOG = "CHANGELOG.md" #: String
    README = "README.md" #: String
    README_PIN = /(gem "rubocop-dragonruby",[^\n]*\btag: ")\d+\.\d+\.\d+(")/ #: Regexp
    NEXT_PLACEHOLDER = "<<next>>" #: String

    #: (version: Version, notes: String, fragments: Array[Fragment]) -> Array[String]
    def self.apply(version:, notes:, fragments:)
      write_version(version)
      write_lockfile(version)
      write_cop_config(version)
      write_readme(version)
      write_changelog(notes)
      removed = fragments.filter_map(&:path).each { |path| File.delete(path) }
      [ VERSION_FILE, LOCKFILE, COP_CONFIG, README, CHANGELOG, *removed ]
    end

    #: (Version) -> void
    def self.write_version(version)
      text = File.read(VERSION_FILE).sub(/VERSION = "[^"]*"/, %(VERSION = "#{version}"))
      File.write(VERSION_FILE, text)
    end

    #: (Version) -> void
    def self.write_lockfile(version)
      text = File.read(LOCKFILE).gsub(/^( +rubocop-dragonruby) \([^)]*\)/) { "#{Regexp.last_match(1)} (#{version})" }
      File.write(LOCKFILE, text)
    end

    #: (Version) -> void
    def self.write_cop_config(version)
      text = File.read(COP_CONFIG).gsub(NEXT_PLACEHOLDER, version.to_s.split(".").first(2).join("."))
      File.write(COP_CONFIG, text)
    end

    # The install snippet pins the release, so a copied snippet always names the newest version.
    #: (Version) -> void
    def self.write_readme(version)
      text = File.read(README).gsub(README_PIN) { "#{Regexp.last_match(1)}#{version}#{Regexp.last_match(2)}" }
      File.write(README, text)
    end

    #: (String) -> void
    def self.write_changelog(notes)
      text = File.read(CHANGELOG)
      index = text.index(/^## /) || text.length
      File.write(CHANGELOG, "#{text[0...index]}#{notes}\n#{text[index..]}")
    end
  end
end
