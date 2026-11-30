# Plan: rubocop-dragonruby gem with DragonRuby/PrivateClassMethod and DragonRuby/PublicClassMethod

Author: Etienne van Delden. Status: accepted (2026-11-30). Type: feature. Delivery: autonomous. Codex review: no.

## Problem

DragonRuby runs its own mRuby runtime, never the host CRuby. Code that passes CRuby tests and RuboCop can still crash the engine at startup.

The first known case is `private_class_method :read_json` in `eirvandelden/triple-triad`, `mygame/app/shell/data_loader.rb`. The engine showed `* ERROR: :private_class_method method missing on ~Class~.` instead of the board, and the CRuby suite stayed green.

No tool today tells a DragonRuby developer, before the game starts, that a Ruby construct is missing from the engine.

## Proposed outcome

A developer adds the gem `rubocop-dragonruby` as a RuboCop plugin. `rubocop` then reports `private_class_method` and `public_class_method` calls with a message that names the engine error.

When the replacement is certain, `rubocop -a` rewrites the call into the `class << self` form that loads in the engine. Every cop has a doc that names its engine evidence.

The repository has the baseline of a personal gem repository: tests, lint, git hooks, CI and dependabot.

## Affected users and systems

- Developers of DragonRuby games who run RuboCop on host CRuby. First user: `triple-triad`. Wiring it in is a later change in that repository.
- RuboCop 1.91 and `lint_roller` 1.1 (plugin API). The plugin runs on host Ruby 3.4 or 4.0 and analyses code at the Ruby 3.0 language level.
- GitHub: `eirvandelden/rubocop-dragonruby` (CI, dependabot).

## Constraints

- Only crashes or misbehaviour in the engine belong here. No style cops.
- The plugin tests never run the DragonRuby engine.
- The plugin must not need the host Ruby to match the engine: analysis parses at Ruby 3.0 whatever the host Ruby.
- Approved permissions (playbook rules 11 and 13): runtime gems `rubocop` and `lint_roller`; dev gems `minitest`, `rake`, `rbs-inline` (brings `rbs` and `prism`), `rubocop-eirvandelden` (from GitHub) and `bundler-audit`; the CI workflow `.github/workflows/ci.yml` and `.github/dependabot.yml`; `lefthook.yml` and `lefthook install`. Steep and `rbs` as direct dependencies are declined.
- Engine evidence comes from a probe run on 30 Nov 2026 in a temporary `triple-triad` worktree with the engine build of 7 Apr 2026 (git `24ca6faf`), through `./dragonruby mygame --test <file>`. The worktree is removed.

Probe results:

| Call | Engine result |
| --- | --- |
| `private_class_method :e` | raises `:private_class_method method missing on ~Class~.` |
| `public_class_method :f` | raises `:public_class_method method missing on ~Class~.` |
| `private_constant :X` | raises `:private_constant method missing on ~Class~.` |
| `class << self; private :a; end` | loads and runs |
| `class << self; private; def d; end; end` | loads and runs |
| `class << self; private :new; end` | loads and runs |
| `class << self; public :h; end` | loads and runs |
| a public call to a method made private | still succeeds: the engine does not enforce privacy |

## In scope

- The gem skeleton: gemspec, `lib/rubocop-dragonruby.rb`, plugin class, `config/default.yml`, the `DragonRuby` department.
- Cop `DragonRuby/PrivateClassMethod` and cop `DragonRuby/PublicClassMethod`, each with the autocorrect below.
- One evidence doc per cop under `docs/cops/dragonruby/`, and a docs contract test.
- Minitest suite, with a hand-built cop runner (the RuboCop RSpec helper needs RSpec).
- The repository baseline: `AGENTS.md`, `CLAUDE.md` symlink, `.ruby-version`, `lefthook.yml`, `.rubocop.yml` through `rubocop-eirvandelden`, CI, dependabot, `REVIEW.md`, `.claude/settings.json`, `.gitignore`, Gemfile from `gem.coop`.
- `rbs-inline` with `#:` comments as the signature source, and a rake task that generates an ignored `sig/`.

## Out of scope

- A cop for `private_constant` and any other missing construct. The probe shows `private_constant` is missing too, so the cop doc records it as evidence for a later plan.
- The process and tooling that find more gaps (engine docs, a list of missing core methods). A later plan.
- Running the engine in the plugin tests.
- Wiring the plugin into `triple-triad`.
- Type checking with Steep, publishing types, a shared cop mixin.
- Publishing the gem to a registry.

## Acceptance criteria

- `private_class_method :read_json` in a class body is reported by `DragonRuby/PrivateClassMethod`, with a message that names the engine and points to `class << self` with `private`.
- `public_class_method :build` in a class body is reported by `DragonRuby/PublicClassMethod`, with a message that points to `class << self` with `public`.
- Autocorrect turns `private_class_method :a, :b` inside `class Loader` into `class << self`, `private :a, :b`, `end`, at the call's indentation. The same holds for `public_class_method` and `public`.
- A string argument is corrected too: `private_class_method "a"` becomes `private "a"` inside the block.
- A call that cannot be rewritten with certainty is reported and left unchanged: an explicit receiver, an inline `def` argument, a splat, a variable, an array argument, no arguments, a call inside `class << self`, a call inside `Class.new do`, a call inside a method, a call inside a conditional, a call after `;` on the same line (`class A; private_class_method :a; end`), a call inside an explicit `begin … end`, a safe-navigation call (`A&.private_class_method :a`), a heredoc argument, an interpolated string or symbol argument, a comment inside the call, and a call used as a value (`class A < private_class_method(:a)`).
- Several calls in one file, of both cops, are corrected together.
- After correction the source parses at Ruby 3.0, every corrected call no longer yields an offense, every uncorrectable call still does, every `def` stays where it was, and a second correction pass changes nothing.
- The cop message does not promise privacy: the doc states that the engine accepts `private` but does not enforce it, so the rewrite fixes the crash only.
- `plugins: rubocop-dragonruby` in a `.rubocop.yml` enables both cops when `rubocop` runs on a project.
- Both cops work at any `TargetRubyVersion` the consumer sets. The tests run them at 3.0, DragonRuby's documented level, on host Ruby 4.0 and 3.4. The plugin ships no `TargetRubyVersion`; the docs tell consumers to set `TargetRubyVersion: 3.0`.
- A cop without an evidence doc fails the test suite: each doc holds the exact engine error text, the project, the engine build and a workaround, and the contract test is itself proven to fail on a cop that lacks them.
- `bundle exec rake` runs the tests and RuboCop; lefthook runs them before a commit; CI runs them with `bundler-audit` on host Ruby 3.4 and 4.0.

## Flagged concerns

- Two cops with one shape duplicate about 25 lines of private helpers. The design review advised a shared mixin once a second cop exists. The user chose no mixin now; the side chosen is duplication, and the extraction waits for a third cop or for the first change to one helper.
- `new-repo-setup` step 12 asks for Steep on inline RBS. The user declined Steep and `rbs` as direct dependencies. The side chosen is `rbs-inline` only: `#:` comments are the source, `sig/` is generated and ignored, and `## Design` says `Not checked: Steep declined`.
- The engine does not enforce privacy. The rewrite loads and runs in the engine, but `ProbeA.a` stays publicly callable. The side chosen is to rewrite anyway, because the crash is the failure this plugin exists to prevent, and to say so in the message and the doc.

## Decisions

- Scope is the gem skeleton, the cops and the baseline; the gap-finding process is a later plan — the user chose "Plan skeleton + cop + baseline".
- Autocorrect rewrites in place with `private :a, :b`, and moves no `def` — certain by construction.
- Anything not literal-and-in-a-class-body is flagged without correction — "never guesses".
- `public_class_method` gets its own cop in this plan — the probe shows it crashes the engine; the user chose to add it.
- Evidence lives in `docs/cops/dragonruby/<cop>.md` with a docs contract test — "docs/cops sounds like a good plan".
- Steep is dropped; the `rbs-inline` gem stays — "i rely on rbs-inline only", "i do want the rbs-inline gem".
- Delivery is autonomous, with no Codex review of the diff — user choice.
- No shared cop mixin in this plan — the user chose the "shared helpers stay private to each cop" preview.

## Open questions

None.

## Design

### Domain terms

New terms, proposed and not yet agreed for the glossary:

- **Engine evidence**: a recorded fact that DragonRuby's runtime fails on a construct: exact error text, project, engine build and workaround.
- **Correctable call**: a `private_class_method` or `public_class_method` call that is receiverless, sits directly in a class or module body, has no comment inside the call, and has only symbol or non-heredoc string literal arguments.
- **Singleton block**: the three lines `class << self`, `private :a, :b`, `end` that replace a correctable call.

### Diagrams

Before: the repository holds no code.

```mermaid
classDiagram
  class LintRoller_Plugin
  class RuboCop_DragonRuby_Plugin {
    +about() About
    +supported?(context) bool
    +rules(context) Rules
  }
  class RuboCop_Cop_Base
  class PrivateClassMethod {
    +on_send(node) void
  }
  class PublicClassMethod {
    +on_send(node) void
  }
  class default_yml["config/default.yml"]
  class CopDoc["docs/cops/dragonruby/*.md"]
  RuboCop_DragonRuby_Plugin --|> LintRoller_Plugin : inherits
  PrivateClassMethod --|> RuboCop_Cop_Base : inherits
  PublicClassMethod --|> RuboCop_Cop_Base : inherits
  RuboCop_DragonRuby_Plugin --> default_yml : returns path to
  default_yml --> PrivateClassMethod : configures
  default_yml --> PublicClassMethod : configures
  CopDoc ..> PrivateClassMethod : documents evidence for
  CopDoc ..> PublicClassMethod : documents evidence for
```

```mermaid
sequenceDiagram
  participant R as RuboCop
  participant P as Plugin
  participant C as Cop
  R->>P: rules(context)
  P-->>R: Rules(path, rubocop format, config/default.yml)
  R->>C: on_send(node) for the one restricted method name
  C->>C: correctable call?
  C-->>R: add_offense, with a rewrite only when correctable
```

### Signatures

`RuboCop::DragonRuby::Plugin`: registers the DragonRuby department with RuboCop through `lint_roller`.

```ruby
# Namespace, version and the path of the default configuration.
module RuboCop::DragonRuby
  VERSION = "0.1.0" #: String
end

class RuboCop::DragonRuby::Plugin < LintRoller::Plugin
  #: () -> LintRoller::About
  def about; end

  #: (LintRoller::Context) -> bool
  def supported?(context); end # context.engine == :rubocop

  #: (LintRoller::Context) -> LintRoller::Rules
  def rules(context); end # Rules.new(type: :path, config_format: :rubocop, value: config/default.yml)
end
```

`RuboCop::Cop::DragonRuby::PrivateClassMethod`: flags every `private_class_method` call, because mRuby lacks `Module#private_class_method`, and rewrites a correctable call into a singleton block.

```ruby
class RuboCop::Cop::DragonRuby::PrivateClassMethod < RuboCop::Cop::Base
  extend RuboCop::Cop::AutoCorrector

  MSG = "..." #: String
  RESTRICT_ON_SEND = %i[private_class_method].freeze #: Array[Symbol]

  #: (RuboCop::AST::SendNode) -> void
  def on_send(node); end # add_offense(node) { |corrector| corrector.replace(node, singleton_block(node)) if correctable?(node) }
  alias on_csend on_send # a safe-navigation call is reported; it has a receiver, so it is never corrected

  private

  #: (RuboCop::AST::SendNode) -> bool
  def rewritable?(node); end # receiverless, body_level?, starts_line?, literal_names?, no comment inside the call (`correctable?` clashes with `RuboCop::Cop::Base`)

  #: (RuboCop::AST::SendNode) -> bool
  def body_level?(node); end # the node is the class or module body, or a statement of its bare begin (no `begin` keyword)

  #: (RuboCop::AST::SendNode) -> bool
  def comment_inside?(node); end # a rewrite rebuilds the call from its arguments and would drop a comment within the call's range; a trailing comment after the call is kept

  #: (RuboCop::AST::SendNode) -> bool
  def starts_line?(node); end # only whitespace precedes the call on its line, so `class A; call; end` is refused

  #: (RuboCop::AST::SendNode) -> bool
  def literal_names?(node); end # arguments present, each a sym or a non-heredoc str

  #: (RuboCop::AST::SendNode) -> String
  def singleton_block(node); end # "class << self\n<pad>  private <names>\n<pad>end"
end
```

`RuboCop::Cop::DragonRuby::PublicClassMethod`: the same shape for `public_class_method`; its block holds `public :a, :b`.

Checked by: `Not checked: Steep declined.` The signatures are `#:` comments; `rbs-inline` generates an ignored `sig/` and nothing checks it.

### Complexity

- A file costs O(n) in nodes visited. `RESTRICT_ON_SEND` runs `on_send` only for the one method name.
- An offense costs O(1) parent checks plus O(a) for `a` arguments, and makes one source replacement.
- No database, no I/O at inspection time, no query count claim.
- A new cop costs four files and shares no code.

### Invariants

- Every `private_class_method` send yields exactly one offense from `PrivateClassMethod`, and the same for `public_class_method` and `PublicClassMethod`. Enforced by `RESTRICT_ON_SEND` and `add_offense`.
- A correction happens only for a correctable call. Enforced by the guard in `on_send`; `body_level?` compares the call with the class or module body node, so `class A < private_class_method(:a)` never passes.
- The cop never moves a `def` and edits only the call's own range. Enforced by the exact-output table.
- After correction, the source parses at Ruby 3.0, each corrected call has no offense, each uncorrectable call keeps its offense, and a second pass changes nothing. Enforced by the idempotence test.
- Every cop in the `DragonRuby` department has an evidence doc and a `default.yml` entry. Enforced by the docs contract test.
- The plugin loads on host Ruby 3.4 and 4.0 with no engine installed. Enforced by the CLI integration test and the CI matrix.

### Alternatives

- A shared `MissingCoreMethod` mixin or base class. Rejected for now by the user's decision; two cases are too few to place the seam, and the duplication is small.
- A data-driven registry of missing methods that generates cop classes. Rejected: RuboCop needs one class per cop for `Enabled`, `rubocop:disable` and the cop name; generating them needs `Class.new` metaprogramming, and message and autocorrect differ per cop.
- A `CorrectableCall` wrapper class around the node. Rejected: a shallow forwarder inside a cop under 100 lines.
- Moving each `def self.x` under `class << self` with a bare `private`. Rejected: it moves code, needs many edge-case tests, and gives the same engine behaviour because the engine does not enforce privacy.

## Design decisions

- The rewrite keeps the original argument spelling: it joins each argument's `source`.
- The cop message says the engine does not enforce privacy, so a reader does not trust the rewritten `private`.
- `config/default.yml` sets `Enabled: true` for both cops and no `AutoCorrect` key: RuboCop 1.91 defaults it to `always`, and the rewrite is certain when it happens. The plugin ships no `TargetRubyVersion`; the consumer sets it, and the tests pass 3.0 to the parser.
- `required_ruby_version` is `>= 3.4`: the host runs the plugin, and the analysed target is a RuboCop setting.
- Runtime constraints use major.minor (`rubocop ~> 1.91`, `lint_roller ~> 1.1`), as the `dependencies` skill says. `~>` excludes the next major, which is the intended bound.

## Integration points

- RuboCop plugin loader, read through the gemspec metadata `default_lint_roller_plugin = "RuboCop::DragonRuby::Plugin"`.
- GitHub Actions: `spinel-coop/setup-rv`, as `~/Developer/journal_administration/.github/workflows/ci.yml` does.
- The shared lefthook config from `eirvandelden/dotfiles`, named as a remote in `lefthook.yml`.

## Files that change

All files are new; the repository holds one empty root commit.

- `rubocop-dragonruby.gemspec`, `Gemfile`, `Gemfile.lock`, `Rakefile`, `.ruby-version`, `.gitignore` — gem skeleton and tasks (`test`, `rubocop`, `rbs:inline`, default).
- `lib/rubocop-dragonruby.rb`, `lib/rubocop/dragonruby.rb`, `lib/rubocop/dragonruby/version.rb`, `lib/rubocop/dragonruby/plugin.rb` — plugin.
- `lib/rubocop/cop/dragonruby_cops.rb`, `lib/rubocop/cop/dragonruby/private_class_method.rb`, `lib/rubocop/cop/dragonruby/public_class_method.rb` — cops.
- `config/default.yml` — department and cop entries (`Enabled: true`, `Description`, `Reference`, `VersionAdded`).
- `docs/cops/dragonruby/private_class_method.md`, `docs/cops/dragonruby/public_class_method.md` — evidence (`## Evidence`, `## Workaround`, `## Autocorrect`, `## Examples`).
- `test/test_helper.rb`, `test/support/cop_runner.rb` (cop runner), `test/support/class_method_cop_tests.rb` (the behaviour both cop tests share), `test/support/docs_contract.rb` (the docs contract), `test/rubocop/cop/dragonruby/private_class_method_test.rb`, `test/rubocop/cop/dragonruby/public_class_method_test.rb`, `test/rubocop/dragonruby/plugin_test.rb`, `test/rubocop/cop/dragonruby/combined_correction_test.rb`, `test/integration/cli_test.rb`, `test/docs_contract_test.rb` — tests.
- `README.md` — install, the `TargetRubyVersion: 3.0` advice, and the cop list.
- `AGENTS.md`, `CLAUDE.md` (symlink), `REVIEW.md`, `.rubocop.yml`, `lefthook.yml`, `.github/workflows/ci.yml`, `.github/dependabot.yml`, `.claude/settings.json` — baseline.
- `BRIEF.md` stays as carried; it is untracked until `deliver` decides.

## Order of work

1. Write the CLI integration test for the first criterion (a `private_class_method` call is reported through `plugins: rubocop-dragonruby`) and watch it fail. The gem skeleton does not exist yet, so the run fails on a missing gem. Then add the minimum Gemfile and gemspec that let the test run, and watch it fail for the right reason: no offense reported.
2. Add the skeleton: gemspec, Gemfile, Rakefile, plugin, `config/default.yml`, empty cop registry. Install gems with `bi`. Run the plugin test until green.
3. Write the cop runner in `test/test_helper.rb` and the `PrivateClassMethod` offense test; run it red; add the cop; green.
4. Write the correctable and flagged-only tables for `PrivateClassMethod`; run red; add the autocorrect; green.
5. Repeat steps 3 and 4 for `PublicClassMethod`.
6. Write the docs contract test; run it red; add both evidence docs; green.
7. Add the baseline: `.rubocop.yml`, `lefthook.yml` and `lefthook install`, CI, dependabot, `AGENTS.md`, `CLAUDE.md`, `REVIEW.md`, `.claude/settings.json`.
8. Run `bundle exec rake`, `bundle exec rubocop` and `bundle exec bundler-audit check --update`; fix findings in production code. Re-read the diff.
9. Record delivery evidence (rake output, a CLI run on a sample file that shows the offense and `-a` correction); `deliver` opens the draft PR.

## Risks

- Parsing at Ruby 3.0 with the `parser_whitequark` engine on host Ruby 4.0 was verified with RuboCop 1.91.0 and `lint_roller` 1.1.0 during the critique. The CI matrix (3.4 and 4.0) stays as the regression guard.
- The hand-built cop runner copies the logic of RuboCop's RSpec `CopHelper`. A RuboCop internal change can break it; the integration test through the CLI covers the public path.
- An autocorrect that is certain on CRuby but changes meaning in the engine: the probe shows the engine ignores visibility, so the rewrite is a crash fix only. Documented.
- `rubocop-eirvandelden` comes from GitHub; CI needs access to it. A private or unreachable source blocks the lint job.
- Rejected: a Steep check (declined) and a shared mixin (declined).

## Proof

- Criterion 1, offense for `private_class_method` → `test/rubocop/cop/dragonruby/private_class_method_test.rb` `test_reports_private_class_method`
- Criterion 2, offense for `public_class_method` → `test/rubocop/cop/dragonruby/public_class_method_test.rb` `test_reports_public_class_method`
- Criterion 3, rewrite shape and indentation → both cop tests, `test_corrects_literal_symbol_arguments_in_class_body` and `test_corrects_call_nested_in_module`
- Criterion 4, string argument → both cop tests, `test_corrects_string_argument`
- Criterion 5, calls left unchanged → both cop tests, `test_reports_without_correcting_explicit_receiver`, `..._safe_navigation_receiver`, `..._inline_def`, `..._splat`, `..._variable`, `..._array`, `..._no_arguments`, `..._inside_singleton_class`, `..._inside_class_new_block`, `..._inside_method`, `..._inside_conditional`, `..._after_semicolon`, `..._multiline_after_semicolon`, `..._inside_explicit_begin`, `..._heredoc_argument`, `..._interpolated_argument`, `..._comment_inside_arguments`, `..._used_as_value`; and `test_corrects_a_call_with_a_trailing_comment_and_keeps_the_comment`; and `test_corrects_sole_statement_and_each_statement_of_a_multi_statement_body`
- Criterion 6, corrected source → both cop tests, `test_correction_parses_at_ruby_3_0_and_second_pass_changes_nothing`, `test_corrected_calls_leave_no_offense_and_uncorrectable_calls_keep_theirs`, `test_correction_moves_no_def`
- Criterion 6a, several calls corrected together → `test/rubocop/cop/dragonruby/combined_correction_test.rb` `test_corrects_calls_of_both_cops_in_one_file`
- Criterion 7, message and doc about privacy → both cop tests `test_message_names_the_engine_and_the_workaround_and_not_privacy`, and `test/docs_contract_test.rb` `test_docs_state_engine_does_not_enforce_privacy`
- Criterion 8, plugin enables both cops from `.rubocop.yml` → `test/integration/cli_test.rb` `test_plugin_enables_both_cops` (runs `bundle exec rubocop` in a temporary project, through the gemspec entry point; asserts both cop names, the exit status and the `-a` output)
- Criterion 9, host Ruby independence → `test/integration/cli_test.rb` `test_analyses_ruby_3_0_code_on_the_host_ruby`; CI matrix 3.4 and 4.0; `test/docs_contract_test.rb` `test_readme_tells_consumers_to_target_ruby_3_0`
- Criterion 10, evidence doc for every cop → `test/docs_contract_test.rb` `test_every_cop_has_an_evidence_doc_with_error_text_project_build_and_workaround`, `test_contract_fails_for_a_cop_without_a_doc`, `test_contract_fails_for_a_doc_missing_a_field`
- Criterion 11, baseline → check: `bundle exec rake` is green, `lefthook run pre-commit` is green, `.github/workflows/ci.yml` passes on the PR
- Invariant: one offense per send, enforced by `RESTRICT_ON_SEND` → both cop tests `test_reports_each_call_once`
- Invariant: plugin loads without the engine, enforced by the CLI integration test → `test/integration/cli_test.rb` `test_plugin_enables_both_cops`
- Invariant: a correction happens only for a correctable call → both cop tests, the `test_reports_without_correcting_*` cases above

Per changed file, the unit tests expected, named as behaviour:
- `lib/rubocop/dragonruby/plugin.rb`: `Plugin#about names the gem and version`, `#supported? is true for rubocop only`, `#rules points at an existing default.yml that names both cops`
- `lib/rubocop/cop/dragonruby/private_class_method.rb`: `#on_send reports and corrects correctable calls`, `#on_send reports without correcting any other call`
- `lib/rubocop/cop/dragonruby/public_class_method.rb`: the same two behaviours with `public`

Test setup: a `CopRunner` helper builds a `RuboCop::ProcessedSource` at Ruby 3.0 with the `parser_whitequark` engine, sets `ProcessedSource#config`, fails on a syntax error, runs cop instances through `RuboCop::Cop::Team` with `raise_error: true`, reads `report.offenses` and `report.correctors`, and applies the corrections in memory so no file is written. The CLI test writes a temporary project, runs `bundle exec rubocop` from the repository Gemfile (which loads the gem through its gemspec), and reads the exit status and output. No engine runs.

---
Domain skills applied: software-design, diagrams, ruby-style, dependencies, new-repo-setup, rails-testing (Minitest conventions only).

## Critique

### Round 1 (Codex)

- `body_level?` checks ancestry without the child's role, so `class A < private_class_method(:a)` passes → fixed (the call must be the class or module body node, or a statement of its bare begin; new test `..._used_as_value`)
- "Bare begin" needs an exact definition → fixed (a `begin` node with no `begin` keyword; tests for a sole statement, several statements and an explicit `begin … end`)
- The autocorrect guard omits the semicolon restriction → fixed (new guard `starts_line?`; tests `..._after_semicolon` and `..._multiline_after_semicolon`)
- The Proof list omits heredoc, interpolated and combined-correction boundaries → fixed (tests `..._heredoc_argument`, `..._interpolated_argument` and `combined_correction_test.rb`)
- `on_send` does not receive safe-navigation calls → fixed (`alias on_csend on_send`; report without correction; test `..._safe_navigation_receiver`)
- The cop runner is underspecified → fixed (`## Proof` test setup now lists config, registry, syntax-error failure, `raise_error: true`, in-memory correction)
- The Ruby 4.0 parser risk is already resolvable → fixed (the risk now records the verified result; the CI matrix stays as the regression guard)
- Passing `3.0` only in tests does not satisfy the runtime parsing constraint → fixed (the consumer sets `TargetRubyVersion`; the plugin ships none; criterion 9 and `README.md` say so)
- The configuration description is inconsistent → fixed (`Enabled: true` listed for both cops; no `AutoCorrect` key, because the 1.91 default is `always`)
- The "no remaining offense" invariant conflicts with retained uncorrectable calls → fixed (invariant and criterion 6 reworded; two tests split)
- The Proof list does not fully prove the messages or the evidence contract → fixed (message test asserts engine and workaround text; contract test checks every evidence field and has two failing-case tests)
- The CLI proof needs normal plugin discovery → fixed (`bundle exec rubocop` from the repository Gemfile; asserts cop names, exit status and `-a` output)
- "Major.minor with no upper bound" misdescribes `~>` → fixed (the decision now says `~>` excludes the next major, as intended)
