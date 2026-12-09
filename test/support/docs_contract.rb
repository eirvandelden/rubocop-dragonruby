require "pathname"

# The evidence contract: every cop of the DragonRuby department has a doc that records the engine
# evidence behind it. `problems` names each broken part of that contract.
module DocsContract
  HEADINGS = [ "## Evidence", "## Workaround", "## Autocorrect", "## Examples" ].freeze #: Array[String]
  FIELDS = {
    "Project" => /^- Project: \S+/,
    "Engine build" => /^- Engine build: \S+/
  }.freeze #: Hash[String, Regexp]
  PRIVACY = "does not enforce privacy".freeze #: String
  CLASS_METHOD_ERROR = /^- Error text: `.*method missing on ~Class~\.?`/ #: Regexp
  MRUBY_METHODS_ERROR = Regexp.new(
    "^- Error text: " + [ "`:strftime method missing on ~Time~.`", "`:scan method missing on ~String~.`",
                          "`:public_send method missing on ~String~.`" ].map { |text| Regexp.escape(text) }.join(", ")
  ) #: Regexp
  NO_REGEXP_ERROR = /^- Error text: `uninitialized constant Regexp`, `uninitialized constant MatchData`/ #: Regexp
  # Per cop: the pattern of the recorded engine error text, and whether the doc must say that the
  # engine does not enforce privacy. Each new cop adds its row.
  RULES = {
    "DragonRuby/PrivateClassMethod" => { error_text: CLASS_METHOD_ERROR, privacy: true },
    "DragonRuby/PublicClassMethod" => { error_text: CLASS_METHOD_ERROR, privacy: true },
    "DragonRuby/MrubyMethods" => { error_text: MRUBY_METHODS_ERROR, privacy: false },
    "DragonRuby/NoRegexp" => { error_text: NO_REGEXP_ERROR, privacy: false }
  }.freeze #: Hash[String, Hash[Symbol, untyped]]

  #: (String, Pathname, ?Hash[String, Hash[Symbol, untyped]]) -> Array[String]
  def self.problems(cop_name, docs_dir, rules = RULES)
    path = docs_dir.join("#{underscore(cop_name.split("/").last)}.md")
    return [ "#{cop_name}: missing doc #{path}" ] unless path.file?
    return [ "#{cop_name}: no contract rule" ] unless rules.key?(cop_name)

    found(path.read, rules.fetch(cop_name)).map { |problem| "#{cop_name}: #{problem}" }
  end

  #: (String, Hash[Symbol, untyped]) -> Array[String]
  def self.found(text, rule)
    missing = HEADINGS.reject { |heading| text.include?(heading) }.map { |heading| "missing heading #{heading}" }
    fields = FIELDS.merge("Error text" => rule[:error_text])
    missing += fields.reject { |_name, pattern| text.match?(pattern) }.map { |name, _| "missing field #{name}" }
    missing << "missing privacy statement" if rule[:privacy] && !text.include?(PRIVACY)
    missing
  end
  private_class_method :found

  #: (String) -> String
  def self.underscore(name)
    name.gsub(/([a-z])([A-Z])/, '\1_\2').downcase
  end
end
