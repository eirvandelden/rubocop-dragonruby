# Runs one lambda per regexp construct on the runtime that runs it and writes one result line per case.
# It runs on DragonRuby's mRuby and on CRuby, so it uses only what both have, and every regexp
# construct sits inside a lambda body: the file itself loads on the engine.
module RegexpCases
  # Each case holds exactly one construct and sits alone on its line.
  CASES = {
    "slash_literal" => -> { /a/ },
    "percent_r_literal" => -> { %r{a} },
    "interpolated_literal" => ->(text = "a") { /#{text}/ },
    "regexp_constant" => -> { Regexp },
    "top_level_regexp_constant" => -> { ::Regexp },
    "regexp_new" => -> { Regexp.new("a") },
    "defined_regexp" => -> { defined?(Regexp) },
    "regexp_ignorecase" => -> { Regexp::IGNORECASE },
    "match_data_constant" => -> { MatchData },
    "match_operator" => -> { "a" =~ /a/ },
    "gsub_literal" => -> { "a".gsub(/a/, "bb") },
    "sub_literal" => -> { "a".sub(/a/, "bb") },
    "split_literal" => -> { "a,b".split(/,/) },
    "index_literal" => -> { "abc".index(/b/) },
    "slice_literal" => -> { "abc"[/b/] },
    "case_when_literal" => -> { case "a" when /a/ then 1 end }
  }.freeze #: Hash[String, ^() -> untyped]
  # Cases the engine runs: no regexp construct.
  # Each control runs a String method that the docs name as the workaround, with a string pattern.
  CONTROLS = {
    "gsub_string" => -> { "a".gsub("a", "bb") },
    "sub_string" => -> { "a".sub("a", "bb") },
    "include_string" => -> { "abc".include?("b") },
    "start_with_string" => -> { "abc".start_with?("a") },
    "end_with_string" => -> { "abc".end_with?("c") },
    "index_string" => -> { "abc".index("b") },
    "split_string" => -> { "a,b".split(",") }
  }.freeze #: Hash[String, ^() -> untyped]

  # One line per case: `name: OK <inspect>` or `name: RAISED <Class>: <message>`.
  #: (?Hash[String, ^() -> untyped]) -> Array[String]
  def self.results(cases = CASES.merge(CONTROLS))
    cases.map { |name, run| line(name, run) }
  end

  # Public: `private_class_method` is missing on the engine.
  #: (String, ^() -> untyped) -> String
  def self.line(name, run)
    "#{name}: OK #{run.call.inspect}"
  rescue StandardError => error
    "#{name}: RAISED #{error.class}: #{error.message}"
  end
end
