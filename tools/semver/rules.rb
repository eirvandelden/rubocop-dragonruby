module Semver
  # The repo-specific rule list: the public surface, as AGENTS.md "Releases and versions" lists it.
  module Rules
    #: (String, String, Proc, Level?, Level?, Level?) -> Rule
    def self.build(id, glob, parser, added, removed, changed)
      Rule.new(id: id, glob: glob, parser: parser, added: added, removed: removed, changed: changed)
    end

    ALL = [
      build("cops", "config/default.yml", Parsers.method(:cops).to_proc, Level::MINOR, Level::MAJOR, nil),
      build("cop_options", "config/default.yml", Parsers.method(:cop_options).to_proc,
            Level::MINOR, Level::MAJOR, Level::MAJOR),
      build("engine_builds", "data/mruby_methods.yml", Parsers.method(:engine_builds).to_proc,
            Level::MINOR, Level::MAJOR, Level::MINOR),
      build("gemspec", "rubocop-dragonruby.gemspec", Parsers.method(:gemspec_runtime).to_proc,
            Level::MAJOR, Level::MINOR, Level::MAJOR),
      build("ruby", "rubocop-dragonruby.gemspec", Parsers.method(:required_ruby_version).to_proc,
            Level::MAJOR, Level::MINOR, Level::MAJOR)
    ].freeze #: Array[Rule]

    Rule::ALL.replace(ALL)
  end
end
