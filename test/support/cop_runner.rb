require "pathname"

# Runs cops over a source string at DragonRuby's Ruby 3.0 language level and applies the
# corrections in memory. A hand-built stand-in for RuboCop's RSpec helper, which needs RSpec.
module CopRunner
  TARGET_RUBY_VERSION = 3.0 #: Float
  CONFIG_PATH = Pathname.new(__dir__).join("../../config/default.yml").expand_path #: Pathname

  Result = Struct.new(:offenses, :corrected, :source) #: untyped

  #: (Array[Class], String) -> Result
  def self.run(cop_classes, source)
    processed = processed_source(source)
    report = team(cop_classes).investigate(processed)
    Result.new(report.offenses, rewrite(processed, report.correctors), source)
  end

  #: (Array[Class], String) -> String
  def self.correct(cop_classes, source)
    run(cop_classes, source).corrected
  end

  #: (String) -> RuboCop::ProcessedSource
  def self.processed_source(source)
    processed = RuboCop::ProcessedSource.new(source, TARGET_RUBY_VERSION, nil, parser_engine: :parser_whitequark)
    raise syntax_error(processed) unless processed.valid_syntax?

    processed.config = config
    processed
  end

  #: (RuboCop::ProcessedSource) -> String
  def self.syntax_error(processed)
    "Syntax error at Ruby #{TARGET_RUBY_VERSION}: #{processed.diagnostics.map(&:message)}"
  end

  #: () -> RuboCop::Config
  def self.config
    @config ||= begin
      hash = RuboCop::ConfigLoader.load_yaml_configuration(CONFIG_PATH.to_s)
      hash["AllCops"] = { "TargetRubyVersion" => TARGET_RUBY_VERSION }
      RuboCop::ConfigLoader.merge_with_default(RuboCop::Config.new(hash, CONFIG_PATH.to_s), CONFIG_PATH.to_s)
    end
  end

  #: (Array[Class]) -> RuboCop::Cop::Team
  def self.team(cop_classes)
    cops = cop_classes.map { |cop_class| cop_class.new(config, autocorrect: true, raise_error: true) }
    team = RuboCop::Cop::Team.new(cops, config, raise_error: true, autocorrect: true)
    team.defer_corrections = true # keep Team from writing the corrected source to a file
    team
  end

  #: (RuboCop::ProcessedSource, Array[untyped]) -> String
  def self.rewrite(processed, correctors)
    corrector = RuboCop::Cop::Corrector.new(processed)
    correctors.compact.each { |other| corrector.merge!(other) }
    corrector.rewrite
  end
end
