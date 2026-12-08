# Plan: DragonRuby/NoRegexp cop

Author: Etienne van Delden de la Haije. Status: accepted (2026-12-08). Type: feature. Delivery: autonomous. Codex review: no.

## Problem

DragonRuby's runtime has no `Regexp` and no `MatchData` class, on engine builds 6.53 and 7.25 alike. A game that uses a regexp literal (`/a/`, `%r{a}`, `/#{x}/`), `Regexp.new`, the constant `Regexp` or `MatchData` passes its CRuby tests and RuboCop. The engine then raises `NameError: uninitialized constant Regexp` when that code runs. At a file's top level or in a class body the file fails to load. Even `defined?(Regexp)`, which CRuby answers with `nil`, raises on the engine. Nothing reports these constructs before the engine runs them.

A call such as `"a" =~ /a/` or `"a".scan(/a/)` also fails by name: `=~`, `match`, `match?` and `scan` are on the missing-method list, so `DragonRuby/MrubyMethods` reports the selector, while the literal is the first thing the engine trips over.

This is change 2 of the port of MatheusRich's gist https://gist.github.com/MatheusRich/8a128f44f8c35e31307131e3ea965660 (its `on_regexp` handler and `REGEXP_MSG`, "DragonRuby's mruby has no Regexp."). Change 1, `DragonRuby/MrubyMethods`, merged as PR #3.

## Proposed outcome

RuboCop reports each regexp literal and each reference to the top-level `Regexp` or `MatchData` constant, from a new pending cop `DragonRuby/NoRegexp`, with engine evidence for both builds in its doc. A call whose receiver or first argument is a regexp literal gets reports from `DragonRuby/NoRegexp` only, one per regexp construct, and none from `DragonRuby/MrubyMethods`. A committed regexp probe lets anyone reproduce the evidence on an engine build.

## Engine evidence so far

Scratch probe run on 8 Dec 2026, during the plan stage, outside the repository. Each construct ran in its own test file inside `begin`/`rescue Exception`, as `./dragonruby <game> --test tests/<case>.rb` from the engine's folder. 6.53 at `~/Developer/triple-triad/dragonruby` (7 Apr 2026, git `24ca6faf`). 7.25 at `~/Downloads/dragonruby-gtk-macos(1)/dragonruby-macos/dragonruby` (25 Oct 2026, git `3b429fe1`). Both builds gave the same result for every case.

| Construct | 6.53 and 7.25 |
| --- | --- |
| `/a/`, `%r{a}`, `/#{x}/` | `NameError: uninitialized constant Regexp` |
| `Regexp`, `::Regexp`, `Regexp.new("a")` | `NameError: uninitialized constant Regexp` |
| `defined?(Regexp)` | `NameError: uninitialized constant Regexp` (CRuby: `nil`) |
| `MatchData` | `NameError: uninitialized constant MatchData` |
| `"a" =~ /a/`, `"a".gsub(/a/, "b")`, `"a".sub(/a/, "b")`, `"a,b".split(/,/)`, `"abc".index(/b/)`, `"abc"[/b/]`, `case "a" when /a/` | `NameError: uninitialized constant Regexp` (the literal fails first) |
| `"a" =~ "a"`, `"a".match("a")`, `"a".match?("a")`, `"a".scan("a")` | `RuntimeError: * ERROR: :=~ method missing on ~String~.` (and `:match`, `:match?`, `:scan`) |
| `"a".gsub("a", "b")` | `"b"` |
| `$~`, `$1` | `nil`, no error |
| a literal inside a method that is never called | the file loads |
| `x = /a/` at a file's top level, not rescued | `* ERROR: Exception while requiring tests/unrescued_literal.rb.` then `uninitialized constant Regexp`, backtrace `tests/unrescued_literal.rb:1` |
| `Object.const_defined?(:Regexp)` | `false` |

The committed regexp probe (below) re-records the per-construct rows during implement; the doc cites that run. The load-failure row cannot run inside the one-run probe, so the doc cites it from this scratch run with its date.

## Affected users and systems

- DragonRuby game developers who use the plugin and enable pending cops. First user `eirvandelden/triple-triad`: `NewCops: enable`, no regexp in `mygame/`, and two regexps in its CRuby test `tests/integration/ruby_version_test.rb` (`assert_match(/\A3\./, …)`).
- `DragonRuby/MrubyMethods`: gains one skip rule.
- Gem maintainers: a second probe game, `tools/regexp_probe`, run on a maintainer machine only.
- The two local engines, run only by maintainers for engine evidence, never by the tests.

## Constraints

- Engine evidence per cop in `docs/cops/dragonruby/<cop>.md`; the docs contract test (`DocsContract::RULES`) fails without it.
- Only engine crashes or misbehaviour; no style cops.
- Ruby 3.0 language level (`test/support/cop_runner.rb`); inline `#:` RBS signatures on every method; the tests never run the engine.
- `tools/` stays out of the gem (`test/gemspec_test.rb` `test_gem_does_not_ship_the_maintainer_tooling`).
- `AGENTS.md`: `DragonRuby/MrubyMethods` shares no helpers with the class-method cops; never name a cop helper `correctable?`.
- Never add a linter disable comment or a linter config change; the probe files must pass the repository's RuboCop as written.
- The probe files run on mruby and CRuby: they use only what both have, no `private_class_method`, and no regexp literal or `Regexp`/`MatchData` reference outside a lambda body.
- Credit MatheusRich in the README, the cop doc, and a `Co-Authored-By: MatheusRich <MatheusRich@users.noreply.github.com>` trailer on every commit of this change.
- Approved permissions (playbook rules 8, 9, 11, 12, 13): none needed. No gem, migration, deploy file or system tool changes. The maintainer engines run as programs only and write output inside the probe folder, which the steps clean.

## In scope

- New cop `DragonRuby/NoRegexp`: report only, `Enabled: pending`, no options. It reports every regexp construct.
- `DragonRuby/MrubyMethods` skips a call whose receiver or first argument is a regexp literal, whatever the method name.
- Regexp probe `tools/regexp_probe` (not shipped): one engine run writes `results.txt` with one line per case; a CRuby test proves each case runs on CRuby; the command is in `AGENTS.md`; its output is git-ignored.
- Docs: `docs/cops/dragonruby/no_regexp.md` with engine evidence for both builds; a `DocsContract::RULES` row; README cop list, the skip gap and credit; the MrubyMethods doc names the skip and the gap; `AGENTS.md`; `GLOSSARY.md` terms (written at plan acceptance).

## Out of scope

- Autocorrect, for example `gsub(/a/, "b")` to `gsub("a", "b")`: a string pattern differs from a regexp in escapes and replacement backreferences, so no rewrite is certain.
- `$~`, `$1` and the other match globals: the engine returns `nil` without an error.
- An `EngineVersion` option: both builds behave the same today.
- A default `Include` or `Exclude`: the cop inspects every file, like the other cops; consumers exclude CRuby-only files.
- A regexp held in a variable, a parenthesised literal `(/a/).match(s)`, or a literal as second argument: MrubyMethods still reports such a call by name.
- `Regexp.try_convert(x)` and other calls on the `Regexp` constant: both cops report them (the constant and the missing name).
- Changes to `data/mruby_methods.yml` or `tools/mruby_probe`.
- A game that brings its own `Regexp` through a C extension: it disables the cop.
- Excluding triple-triad's CRuby tests in triple-triad itself.

## Acceptance criteria

- `x = /a/` in a game file gets one `DragonRuby/NoRegexp` report on `/a/`.
- `%r{a}` and `/#{name}/` each get one report.
- `Regexp.new("a")`, `::Regexp.new("a")` and `defined?(Regexp)` each get one report on `Regexp`.
- `MatchData` gets one report.
- `Regexp::IGNORECASE` gets one report, on `Regexp`.
- `class Pattern < Regexp; end` gets one report, on the superclass.
- `Game::Regexp`, `class Regexp; end`, `module MatchData; end` and the string `"Regexp"` get no report.
- `case name when /a/ then 1 end` gets one report on `/a/`.
- The message names the missing class, says the engine raises `uninitialized constant` when the code runs, and points to String methods with a string pattern.
- With both cops on, `"a" =~ /a/`, `/a/.match?(s)`, `s&.match(/a/)` and `"a".scan(/a/)` get one report each, from `DragonRuby/NoRegexp`, and none from `DragonRuby/MrubyMethods`. `/a/.match(/b/)` gets two `DragonRuby/NoRegexp` reports, one per literal, and none from `DragonRuby/MrubyMethods`.
- `"a".scan("a")` and `s.scan(pattern)` are still reported by `DragonRuby/MrubyMethods`.
- `rubocop -a` changes nothing on a file with `/a/`.
- Without `NewCops: enable`, `DragonRuby/NoRegexp: Enabled: true` or an explicit CLI selection (`--only DragonRuby/NoRegexp`, which RuboCop honours for a pending cop) the cop does not run; with `--only DragonRuby/NoRegexp` it reports `/a/`; with `NewCops: enable`, `rubocop` reports `/a/` in `mygame/app/main.rb` and does not report it from `DragonRuby/MrubyMethods`.
- `docs/cops/dragonruby/no_regexp.md` records the error text `uninitialized constant Regexp` and `uninitialized constant MatchData`, the project, both engine builds and a workaround; the docs contract test passes.
- The MrubyMethods doc and the README say that the skip assumes `DragonRuby/NoRegexp` is on: with only MrubyMethods enabled, `"a".scan(/a/)` gets no report.
- The regexp probe, run once on each engine build, writes one result line per case: every regexp case `RAISED NameError`, the control case `OK`. On CRuby every case is `OK`.
- `DragonRuby/NoRegexp` run over the regexp probe's case file reports each regexp case line once and the control line never.
- The built gem contains `docs/cops/dragonruby/no_regexp.md` and nothing under `tools/`.
- On triple-triad with the plugin and `NewCops: enable`, `DragonRuby/NoRegexp` reports nothing in `mygame/` and only the two regexps in `tests/integration/ruby_version_test.rb`; the reports are recorded as delivery evidence.

## Flagged concerns

- The MrubyMethods skip does not look at whether `DragonRuby/NoRegexp` is enabled. With only MrubyMethods on, `"a".scan(/a/)` gets no report. Tradeoff: no silent miss versus no coupling between the two cops' enablement (`NewCops`, `--only`, pending). Chosen side: no coupling; the gap is documented in `mruby_methods.md` and the README.

## Decisions

- Separate cop, own plan, own docs page; credit MatheusRich in the README, the cop doc and a co-author trailer on every commit — agreed in the brainstorm.
- Report only unless a rewrite is certain; expect no autocorrect — agreed in the brainstorm.
- Engine evidence comes first, from a probe on 6.53 and 7.25 — agreed in the brainstorm.
- Run the probe in plan mode from the scratchpad, outside the worktree — the design rests on real engine output, not on branches.
- Report literals, `Regexp` and `MatchData` — every construct the probe saw fail is reported.
- MrubyMethods skips regexp calls — one report per regexp construct and no extra MrubyMethods report on the same expression; the regexp literal is the root cause and the NoRegexp cop reports it.
- Skip any name with a regexp literal as receiver or first argument — one rule with no name list; such a call gets no MrubyMethods report on top of the NoRegexp report of each of its regexp constructs.
- Make it pending — RuboCop's convention for a new cop; consumers opt in with `NewCops: enable`, as with MrubyMethods.
- Commit `tools/regexp_probe` — the evidence is reproducible from the repository.
- One-run probe game with a documented command — one engine run per build, small and tested like `tools/mruby_probe/app/core_names.rb`.
- Inspect all files, like the other cops — consistent; consumers exclude CRuby-only files.
- No `EngineVersion` option; the doc records both builds — no difference to select today.
- Name it `DragonRuby/NoRegexp` — the name states the rule: no Regexp in game code.
- Widen **Probe**, add **Method probe** and **Regexp probe** — both games are probes of the same kind; one general term with two named members.
- Inline design plus cross-cop test, not a shared `RegexpConstruct` object — RuboCop's `regexp` node type is already the single source for "regexp literal"; tests catch drift.
- Accept and document the skip gap — no coupling between the two cops' configs.
- Riskiest part: false reports in CRuby tests — run the cop on triple-triad and record every report before the PR.
- Deliver autonomously, Claude review only — small cop; change 1 converged with the Claude reviewer alone.

## Open questions

None.

## Design

### Domain terms

Existing: **Engine evidence**, **Engine build**, **Missing-method list**, **Project definition**, **Definition paths**.

Agreed for `GLOSSARY.md`, written at plan acceptance in its own commit:

- **Probe** (widened) — a DragonRuby game under `tools/` that records how the runtime that runs it behaves; maintainers run it on each engine build.
- **Method probe** — the probe under `tools/mruby_probe` that writes the method names of its core classes. The **Missing-method list** definition then reads "the method probe's core classes".
- **Regexp probe** — the probe under `tools/regexp_probe` that runs each regexp case and writes `OK` or `RAISED` for it.

Plan vocabulary, proposed for the glossary with this plan's acceptance:

- **Regexp construct** — a regexp literal, or a reference to the top-level `Regexp` or `MatchData` constant that is not the name of a `class` or `module` definition. The engine raises `NameError` when it runs one.

### Diagrams

Before:

```mermaid
classDiagram
  class Base
  class MrubyMethods {
    +validate_config() void
    +on_new_investigation() void
    +on_send(node) void
    +external_dependency_checksum() String
    -reportable?(name) bool
  }
  class EngineBuild { +fetch(version)$ +missing?(name) bool }
  Base <|-- MrubyMethods
  MrubyMethods --> EngineBuild : missing?(name)
```

After:

```mermaid
classDiagram
  class Base
  class NoRegexp {
    +on_regexp(node) void
    +on_const(node) void
    -read?(node) bool
    -top_level?(node) bool
    -definition_name?(node) bool
  }
  class MrubyMethods {
    +on_send(node) void
    -regexp_operand?(node) bool
    -reportable?(name) bool
  }
  class RegexpCases {
    <<tools, not in gem>>
    CASES Hash
    CONTROLS Hash
    +results(cases)$ Array~String~
    +line(name, run)$ String
  }
  Base <|-- NoRegexp
  Base <|-- MrubyMethods
  MrubyMethods --> EngineBuild : missing?(name)
```

`"a".scan(/a/)` with both cops on:

```mermaid
sequenceDiagram
  participant C as Commissioner
  participant M as MrubyMethods
  participant N as NoRegexp
  C->>M: on_send("a".scan(/a/))
  M->>M: regexp_operand? is true
  M-->>C: no offense
  C->>N: on_regexp(/a/)
  N-->>C: one offense on /a/
```

### Signatures

`RuboCop::Cop::DragonRuby::NoRegexp < Base` (`lib/rubocop/cop/dragonruby/no_regexp.rb`, new) — reports each regexp construct, because the engine has neither `Regexp` nor `MatchData`. No `AutoCorrector`, no `RESTRICT_ON_SEND`, no options.

```ruby
MSG = "DragonRuby's runtime has no `%<name>s`; the engine raises `uninitialized constant %<name>s` " \
      "when this runs. Use String methods such as `include?`, `start_with?`, `index` or `split` " \
      "with a string." #: String
NAMES = %i[Regexp MatchData].freeze #: Array[Symbol]

#: (RuboCop::AST::RegexpNode) -> void
def on_regexp(node)

#: (RuboCop::AST::ConstNode) -> void
def on_const(node)

private

#: (RuboCop::AST::ConstNode) -> bool
def read?(node)            # NAMES.include?(short_name) && top_level? && !definition_name?

# `Regexp` or `::Regexp`; never `Game::Regexp`.
#: (RuboCop::AST::ConstNode) -> bool
def top_level?(node)

# The name of a `class` or `module` definition defines the constant; it does not read it.
#: (RuboCop::AST::ConstNode) -> bool
def definition_name?(node)
```

`include?`, `start_with?`, `index`, `split`, `sub` and `gsub` are not on the missing-method list of either build (checked in `data/mruby_methods.yml`).

`RuboCop::Cop::DragonRuby::MrubyMethods` (changed) — public interface unchanged.

```ruby
#: (RuboCop::AST::SendNode) -> void
def on_send(node)          # return if regexp_operand?(node) || !reportable?(name)

private

# DragonRuby/NoRegexp reports the regexp literal, the root cause, so the expression gets one report.
#: (RuboCop::AST::SendNode) -> bool
def regexp_operand?(node)  # [node.receiver, node.first_argument].any? { |operand| operand&.regexp_type? }
```

`RegexpCases` (`tools/regexp_probe/app/regexp_cases.rb`, new, not shipped) — runs each regexp case and writes one result line per case; runs on mruby and CRuby.

```ruby
# One lambda per regexp construct of the evidence table; each holds exactly one construct on its own line.
CASES = { "slash_literal" => -> { /a/ }, "percent_r_literal" => ..., "interpolated_literal" => ...,
          "regexp_constant" => ..., "top_level_regexp_constant" => ..., "regexp_new" => ...,
          "defined_regexp" => ..., "regexp_ignorecase" => ..., "match_data_constant" => ...,
          "match_operator" => -> { "a" =~ /a/ }, "gsub_literal" => -> { "a".gsub(/a/, "bb") },
          "sub_literal" => ..., "split_literal" => ..., "index_literal" => ..., "slice_literal" => ...,
          "case_when_literal" => ... }.freeze #: Hash[String, ^() -> untyped]
# Cases the engine runs: no regexp construct.
CONTROLS = { "gsub_string" => -> { "a".gsub("a", "bb") } }.freeze #: Hash[String, ^() -> untyped]

# One line per case: `name: OK <inspect>` or `name: RAISED <Class>: <message>`.
#: (?Hash[String, ^() -> untyped]) -> Array[String]
def self.results(cases = CASES.merge(CONTROLS))

#: (String, ^() -> untyped) -> String
def self.line(name, run)   # method-level rescue StandardError
```

`line` stays public: `private_class_method` is missing on the engine. The `gsub` cases replace `"a"` with `"bb"`: a one-character replacement trips `Performance/StringReplacement` in the repository's RuboCop config, and no disable comment is allowed. The cases cover every regexp row of the evidence table, `sub`, `index` and `[]` included.

`tools/regexp_probe/app/main.rb` (new) mirrors `tools/mruby_probe/app/main.rb`: `require "app/regexp_cases.rb"`; `tick(args)` writes `RegexpCases.results.join("\n")` to `results.txt`, then `args.gtk.request_quit`.

`DocsContract` (`test/support/docs_contract.rb`, changed): `NO_REGEXP_ERROR = /^- Error text: `uninitialized constant Regexp`, `uninitialized constant MatchData`/` and the row `"DragonRuby/NoRegexp" => { error_text: NO_REGEXP_ERROR, privacy: false }`.

Not checked: rubocop-dragonruby declined Steep and rbs_rails.

### Complexity

- `NoRegexp`: O(1) per `regexp` and `const` node (a two-item lookup and two parent checks); O(n) per file. No IO, no shared state.
- `MrubyMethods#on_send`: adds two node-type checks per send; data and file lookups unchanged.
- `RegexpCases.results`: O(k) for k cases (17); runs only in the probe and its CRuby test.
- No database: not affected.

### Invariants

1. Every regexp literal node gives exactly one `NoRegexp` offense. Enforced by `on_regexp`.
2. A `Regexp` or `MatchData` const with a nil or `::` namespace, not a definition name, gives exactly one offense; `Regexp::IGNORECASE` gives one, on the inner const. Enforced by `read?`.
3. A const under another namespace, or a `class`/`module` definition name, gives no offense. Enforced by `top_level?` and `definition_name?`.
4. `MrubyMethods` never reports a send whose receiver or first argument is a regexp literal, and every such send has a literal that `NoRegexp` reports. Enforced by `regexp_operand?`; drift caught by the cross-cop test.
5. `NoRegexp` never changes source. Enforced by having no `AutoCorrector`.
6. Every regexp case of the regexp probe is a regexp construct that `NoRegexp` reports once, and every control is not. Enforced by the probe-against-cop test.
7. The probe files load on mruby. Enforced only by the engine run in the order of work; no test can prove it.

### Alternatives

- **Shared `RegexpConstruct` module** in `lib/rubocop/dragonruby/` with `at?(node)` and `literal_operand?(call)`, asked by both cops. Rejected: "skipped implies reported" would hold by construction, but it adds a fourth lib object whose public method is one line over RuboCop's `regexp_type?`, and makes a reader of NoRegexp open a second file. The cross-cop test gives nearly the same protection.
- **`NoRegexp.reports?(node)` called by MrubyMethods.** Rejected: couples one cop class to another and to its load order.
- **Chosen: inline design** — NoRegexp owns its rule; MrubyMethods gets one private guard; tests tie the two together.

## Design decisions

- A `class Regexp` or `module MatchData` definition name is not reported: it defines the constant and does not read it, like `Regexp = …` (a `casgn` node the cop never sees). A superclass `< Regexp` is a read and is reported.
- `VersionAdded: "0.1"`: the gem is still at 0.1.0 and unreleased, like the other three cops.
- The doc's `Project:` field names the regexp probe in this repository, with triple-triad as the first user that has no regexp in `mygame/`. The evidence came from the probe, not from a crash in triple-triad.
- The probe drops `$~` and `$1`: they are out of scope, and the repository's RuboCop flags Perl-style globals. The scratch run recorded them.

## Integration points

- RuboCop's `Base` callbacks `on_regexp`, `on_const`, `on_send`; the plugin's cop registry (`lib/rubocop/cop/dragonruby_cops.rb`); `config/default.yml`.
- The docs contract test, through `DocsContract::RULES`.
- The two local DragonRuby engines, run by hand on the maintainer machine.
- triple-triad, linted read-only for delivery evidence.

## Files that change

- `lib/rubocop/cop/dragonruby/no_regexp.rb` — new cop.
- `lib/rubocop/cop/dragonruby_cops.rb` — require it.
- `config/default.yml` — `DragonRuby/NoRegexp`: Description, `Enabled: pending`, `VersionAdded: "0.1"`, Reference.
- `lib/rubocop/cop/dragonruby/mruby_methods.rb` — the regexp-operand guard, one class-comment sentence.
- `tools/regexp_probe/app/regexp_cases.rb`, `tools/regexp_probe/app/main.rb` — new regexp probe.
- `.gitignore` — `/tools/regexp_probe/results.txt`, `/tools/regexp_probe/logs/`, `/tools/regexp_probe/errors/`.
- `test/rubocop/cop/dragonruby/no_regexp_test.rb` — new.
- `test/rubocop/cop/dragonruby/mruby_methods_test.rb` — two inputs change from `"a".scan(/a/)` to `"a".scan("a")` (`test_reports_a_send_on_the_selector`, `test_a_definition_in_the_linted_file_suppresses_the_offense`); new skip tests. The first would fail and the second would pass for the wrong reason after the skip; this is a decided behaviour change, not a weakened test.
- `test/rubocop/cop/dragonruby/regexp_reported_once_test.rb` — new, both cops together.
- `test/tools/regexp_cases_test.rb` — new.
- `test/integration/cli_test.rb` — new NoRegexp tests.
- `test/support/docs_contract.rb` — the NoRegexp row.
- `docs/cops/dragonruby/no_regexp.md` — new: Evidence, Workaround, Autocorrect (none), Examples, Limitations, Credit.
- `docs/cops/dragonruby/mruby_methods.md` — the skip and its gap; the `# bad` example `"a".scan(/a/)` becomes `"a".scan("a")`.
- `README.md` — cop list row, the skip gap, credit line covers both cops.
- `AGENTS.md` — the regexp probe command and gotcha (probe files load on mruby).
- `GLOSSARY.md` — the agreed terms, at plan acceptance (own commit).

## Order of work

1. Write `tools/regexp_probe` (cases, controls, `main.rb`) and `test/tools/regexp_cases_test.rb`; run the test on CRuby, green. Add the `.gitignore` lines.
2. Run the regexp probe once on each engine: `(cd "$(dirname <engine>)" && ./dragonruby <repo>/tools/regexp_probe)`, read `results.txt`, then remove `results.txt`, `logs` and `errors`. Every case must be `RAISED NameError` and the control `OK`; a load failure or any other result stops the work and goes back to Etienne. Record the output with the `delivery-evidence` script.
3. Write the CLI acceptance test (`test_no_regexp_reports_a_literal_with_new_cops_enable`), run it, watch it fail.
4. Write `no_regexp_test.rb`, watch it fail; add the cop, the require and the `default.yml` entry; green.
5. Add the `DocsContract` row and `no_regexp.md` with the evidence from step 2 and the scratch load-failure row; docs contract green.
6. MrubyMethods: change the two test inputs, add the skip tests, watch them fail; add `regexp_operand?`; green.
7. Add `regexp_reported_once_test.rb` and the probe-against-cop test; the remaining CLI tests.
8. Docs: `mruby_methods.md`, README, `AGENTS.md`.
9. Run the plugin on triple-triad (`NewCops: enable`, read-only, from a scratch config or `--require`); record every NoRegexp report as delivery evidence.
10. `bundle exec rake`, `bundle exec bundler-audit check --update`, `gem build` and check the file list.

## Risks

- False reports on CRuby-only files (riskiest, Etienne's call): triple-triad's CRuby test has two regexps. Mitigation: step 9 records them; the doc tells consumers to exclude CRuby-only files.
- The probe fails to load on mruby (a construct outside a lambda body, or a method mruby lacks). Mitigation: step 2 runs it before any doc cites it.
- Silent miss with only MrubyMethods on: documented, decided.
- A later engine build adds `Regexp`: the cop would then report working code. Mitigation: the regexp probe rechecks a new build in one run.
- Rejected: a shared `RegexpConstruct` object; autocorrect; an `EngineVersion` option; a default `Include`.

## Proof

- `x = /a/` gets one report on `/a/` → `test/rubocop/cop/dragonruby/no_regexp_test.rb` `test_reports_a_slash_literal`
- `%r{a}` and `/#{name}/` each get one report → `no_regexp_test.rb` `test_reports_a_percent_r_literal`, `test_reports_an_interpolated_literal`
- `Regexp.new("a")`, `::Regexp.new("a")`, `defined?(Regexp)` → `no_regexp_test.rb` `test_reports_the_constant_of_regexp_new`, `test_reports_a_top_level_regexp_constant`, `test_reports_regexp_inside_defined`
- `MatchData` → `no_regexp_test.rb` `test_reports_a_match_data_constant`
- `Regexp::IGNORECASE` once → `no_regexp_test.rb` `test_reports_a_namespaced_constant_once`
- `class Pattern < Regexp; end` → `no_regexp_test.rb` `test_reports_a_regexp_superclass`
- No report for `Game::Regexp`, definitions and strings → `no_regexp_test.rb` `test_ignores_a_constant_under_another_namespace`, `test_ignores_a_class_or_module_definition_name`, `test_ignores_a_string`
- `case … when /a/` → `no_regexp_test.rb` `test_reports_a_literal_in_a_when_clause`
- Message → `no_regexp_test.rb` `test_message_names_the_constant_and_the_workaround`
- One report per regexp-operand call with both cops → `test/rubocop/cop/dragonruby/regexp_reported_once_test.rb` `test_a_missing_method_on_a_regexp_literal_is_reported_once_by_no_regexp`
- `"a".scan("a")`, `s.scan(pattern)` still reported → `mruby_methods_test.rb` `test_reports_a_send_on_the_selector`, `test_reports_a_call_whose_regexp_is_not_a_literal_operand`
- `rubocop -a` changes nothing → `no_regexp_test.rb` `test_does_not_autocorrect`
- Pending: off without opt-in, on with `NewCops: enable`, no MrubyMethods report → `test/integration/cli_test.rb` `test_no_regexp_is_off_without_new_cops`, `test_no_regexp_runs_when_selected_with_only`, `test_no_regexp_reports_a_literal_with_new_cops_enable`, `test_scan_on_a_regexp_literal_is_reported_once_with_new_cops_enable` (the default-enablement tests use `run_project`, which passes no `--only`)
- Evidence doc → `test/docs_contract_test.rb` `test_every_cop_has_an_evidence_doc_with_error_text_project_build_and_workaround`, `test_every_cop_has_a_contract_row`, `test_every_cop_has_a_default_config_entry`
- Skip gap documented → check: `grep -n "DragonRuby/NoRegexp" docs/cops/dragonruby/mruby_methods.md README.md` shows the sentence
- Probe on the engines → check: step 2 output, one line per case, recorded with `delivery-evidence`
- Probe on CRuby → `test/tools/regexp_cases_test.rb` `test_every_case_is_ok_on_cruby`, `test_a_raising_case_writes_its_class_and_message`
- Probe against cop → `test/tools/regexp_cases_test.rb` `test_no_regexp_reports_each_regexp_case_once_and_no_control`
- Gem contents → `test/gemspec_test.rb` `test_gem_does_not_ship_the_maintainer_tooling`; check: `gem build` file list holds `docs/cops/dragonruby/no_regexp.md`
- triple-triad → check: step 9 output, recorded with `delivery-evidence`
- Invariant: one offense per literal, enforced by `on_regexp` → `no_regexp_test.rb` `test_reports_a_slash_literal`
- Invariant: skip implies report, enforced by `regexp_operand?` → `regexp_reported_once_test.rb` `test_a_missing_method_on_a_regexp_literal_is_reported_once_by_no_regexp`
- Two literals in one call (`/a/.match(/b/)`) give two NoRegexp reports and no MrubyMethods report → `regexp_reported_once_test.rb` `test_a_call_with_two_regexp_literals_gets_one_report_per_literal`
- Invariant: the skip is literal-only → `regexp_reported_once_test.rb` `test_a_missing_method_on_a_regexp_constant_is_reported_by_both_cops`

Per changed file, the unit tests expected:

- `lib/rubocop/cop/dragonruby/no_regexp.rb`: the `no_regexp_test.rb` tests above.
- `lib/rubocop/cop/dragonruby/mruby_methods.rb`: `test_skips_a_call_on_a_regexp_literal_receiver` (`/a/.match?(s)`, `/a/ =~ s`), `test_skips_a_call_with_a_regexp_literal_first_argument` (`"a".scan(/a/)`, `s =~ /a/`, `s&.match(/a/)`), `test_reports_a_call_with_a_regexp_literal_second_argument`, `test_reports_a_call_whose_regexp_is_not_a_literal_operand`.
- `tools/regexp_probe/app/regexp_cases.rb`: the `regexp_cases_test.rb` tests above.

Test setup: `CopRunner.run` at Ruby 3.0 for unit and cross-cop tests; the CLI tests use the existing `run_project` and `project_yaml` helpers; `regexp_cases_test.rb` requires the probe file on CRuby and injects a raising lambda for the error line. No engine in any test.

---
Domain skills applied: software-design, glossary, object-oriented-design, ruby-style.

## Critique

### Round 1 (Codex gpt-6.1-sol)

- The probe's `"a".gsub("a", "b")` and `"a".gsub(/a/, "b")` trip `Performance/StringReplacement` under the repository's RuboCop config, and no disable comment is allowed → fixed (both `gsub` cases replace with `"bb"`; Signatures note says why)
- The probe omits the `sub`, `index` and `[]` regexp rows of the evidence table, so it does not reproduce every case → fixed (added `sub_literal`, `index_literal`, `slice_literal`; 17 cases with the control)
- RuboCop's `--only` runs a selected pending cop, so "does not run without config opt-in" is wrong → fixed (criterion names explicit CLI selection; new CLI test `test_no_regexp_runs_when_selected_with_only`; default-enablement tests keep `run_project` without `--only`)
- "Exactly one report per call" contradicts reporting every literal: `/a/.match(/b/)` holds two literals → fixed (outcome, criteria and decisions now say one NoRegexp report per regexp construct and no MrubyMethods report; new cross-cop test `test_a_call_with_two_regexp_literals_gets_one_report_per_literal`)
