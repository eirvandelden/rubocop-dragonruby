# Delivery account: regexp-cop

Plan: `docs/changes/regexp-cop/plan.md`, accepted 2026-12-08, `Delivery: autonomous`, `Codex review: no`. Plan critique: one Codex round, four findings, all fixed before acceptance.

## Behaviour delivered

- New cop `DragonRuby/NoRegexp`, `Enabled: pending`, report only. It reports each regexp literal (`/a/`, `%r{a}`, `/#{x}/`) and each top-level `Regexp` or `MatchData` reference, also `::Regexp`, `Regexp.new`, `defined?(Regexp)`, `Regexp::IGNORECASE` and a `< Regexp` superclass. It never reports a namespaced constant such as `Game::Regexp` or the name of a `class`/`module` definition.
- `DragonRuby/MrubyMethods` skips a call whose receiver or first argument is a regexp literal, so `"a".scan(/a/)` gets a NoRegexp report only. `"a".scan("a")` is still reported.
- Regexp probe `tools/regexp_probe` (not shipped): one engine run writes one result line per case. The command is in `AGENTS.md`.
- Docs: `docs/cops/dragonruby/no_regexp.md` with engine evidence for 6.53 and 7.25, README, `mruby_methods.md` (the skip and its gap), `AGENTS.md`, `GLOSSARY.md` (widened **Probe**; new **Method probe**, **Regexp probe**, **Regexp construct**). Credit to MatheusRich in the README, the cop doc and a co-author trailer on every commit.

## Evidence

- Regexp probe at `7997454` on 6.53 (git `24ca6faf`) and 7.25 (git `3b429fe1`): identical output; all 16 regexp cases `RAISED NameError` (`uninitialized constant Regexp`, or `RegexpCases::Regexp` / `RegexpCases::MatchData` for bare constants inside the module); all 7 string-pattern controls `OK`.
- Plan-stage scratch run, 8 Dec 2026, both builds: an unrescued top-level literal stops the file loading (`* ERROR: Exception while requiring …`, `uninitialized constant Regexp`); a literal in an uncalled method loads; `Object.const_defined?(:Regexp)` is `false`; `$~` and `$1` are `nil`.
- triple-triad, linted read-only with its own config plus the plugin (`NewCops: enable`): 0 NoRegexp reports in `mygame/`; 3 in its CRuby test `tests/integration/ruby_version_test.rb` (10:18, 14:18, 28:48). The plan's criterion said two; the plan-stage grep missed the `String#[]` regexp on line 28. The behaviour is the agreed one.
- Gem build: contains `docs/cops/dragonruby/no_regexp.md` and `lib/rubocop/cop/dragonruby/no_regexp.rb`, nothing under `tools/`.

## Checks

- Tests: `bundle exec rake test`, 175 runs, 445 assertions, 0 failures.
- Lint: `bundle exec rubocop`, 46 files, no offenses.
- Audit: `bundle exec bundler-audit check --update`, no vulnerabilities.

## Review

Claude reviewer only, three rounds.

- Round 1: 5 nits. Fixed: the implement commit split into the cop and the MrubyMethods skip; the workaround String methods added as probe controls and rerun on both builds; the interpolated probe case uses a variable; the off-by-default CLI test refutes the offense line. Dismissed: the triple-triad count (this account states it).
- Round 2: 1 Important (the changed probe's engine run was not recorded) and 2 nits. The probe was rerun and recorded at `7997454`, matching the doc, so the Important was dismissed with that evidence; the helper move is required by `Obsession/MethodOrder` (dismissed); the doc's "three rows" fixed to four facts.
- Round 3: no findings.

## Limitations

- With only `DragonRuby/MrubyMethods` enabled, `"a".scan(/a/)` gets no report: the skip does not check whether NoRegexp runs. Decided in the plan and documented.
- The cop inspects every file; consumers exclude CRuby-only files such as tests.
- A regexp in a variable, a parenthesised literal or a literal as second argument is still reported by MrubyMethods by name.
- A later engine build that adds `Regexp` would make the cop report working code until the regexp probe is rerun on it.

## Incident

During evidence gathering, `bundle exec` run from triple-triad's folder (Ruby 3.4.13) auto-installed `bundler 4.1.1` into that Ruby. It was reported to Etienne and not undone (playbook rule 8). No repository changed.
