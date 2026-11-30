require "pathname"

# The evidence contract: every cop of the DragonRuby department has a doc that records the engine
# evidence behind it. `problems` names each broken part of that contract.
module DocsContract
  HEADINGS = [ "## Evidence", "## Workaround", "## Autocorrect", "## Examples" ].freeze #: Array[String]
  FIELDS = {
    "Error text" => /^- Error text: `.*method missing on ~Class~\.?`/,
    "Project" => /^- Project: \S+/,
    "Engine build" => /^- Engine build: \S+/
  }.freeze #: Hash[String, Regexp]

  #: (String, Pathname) -> Array[String]
  def self.problems(cop_name, docs_dir)
    path = docs_dir.join("#{underscore(cop_name.split("/").last)}.md")
    return [ "#{cop_name}: missing doc #{path}" ] unless path.file?

    text = path.read
    missing = HEADINGS.reject { |heading| text.include?(heading) }.map { |heading| "missing heading #{heading}" }
    missing += FIELDS.reject { |_name, pattern| text.match?(pattern) }.map { |name, _| "missing field #{name}" }
    missing.map { |problem| "#{cop_name}: #{problem}" }
  end

  #: (String) -> String
  def self.underscore(name)
    name.gsub(/([a-z])([A-Z])/, '\1_\2').downcase
  end
end
