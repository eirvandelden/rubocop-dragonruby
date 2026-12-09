# Review: regexp-cop

## Round 1 — 2026-12-09T08:01:13Z — ebd6092

Checks: `bundle exec rake` green (175 runs, 0 failures; RuboCop 46 files, no offenses). Delivery evidence fresh at `ebd6092`: tests, lint, audit, regexp probe on 6.53 and 7.25, NoRegexp on triple-triad, gem contents. Extra edge cases run against both cops: `class Regexp::Foo; end`, `Regexp::FOO = 1`, `Foo = Regexp`, `/(?<n>a)/ =~ s`, `s.split(/,/, 2)`, `s.scan(/a/i)` each get one NoRegexp report and no MrubyMethods report; `class ::Regexp; end` gets none.

Bugs: none found. Security: none found. Design: every method has an inline RBS signature and matches `### Signatures`; no Law of Demeter chain; no glossary `Avoid:` word.

Compliance, acceptance criteria to proof:

- `x = /a/` one report → `no_regexp_test.rb` `test_reports_a_slash_literal`
- `%r{a}`, `/#{name}/` → `test_reports_a_percent_r_literal`, `test_reports_an_interpolated_literal`
- `Regexp.new`, `::Regexp.new`, `defined?(Regexp)` → `test_reports_the_constant_of_regexp_new`, `test_reports_a_top_level_regexp_constant`, `test_reports_regexp_inside_defined`
- `MatchData` → `test_reports_a_match_data_constant`
- `Regexp::IGNORECASE` once → `test_reports_a_namespaced_constant_once`
- `class Pattern < Regexp` → `test_reports_a_regexp_superclass`
- No report for `Game::Regexp`, definitions, strings → `test_ignores_a_constant_under_another_namespace`, `test_ignores_a_class_or_module_definition_name`, `test_ignores_a_string`
- `case … when /a/` → `test_reports_a_literal_in_a_when_clause`
- Message → `test_message_names_the_constant_and_the_workaround`
- Both cops, one report per construct → `regexp_reported_once_test.rb` (three tests)
- `"a".scan("a")`, `s.scan(pattern)` still reported → `mruby_methods_test.rb` `test_reports_a_send_on_the_selector`, `test_reports_a_call_whose_regexp_is_not_a_literal_operand`
- `rubocop -a` changes nothing → `test_does_not_autocorrect`
- Pending, `--only`, `NewCops: enable` → `cli_test.rb` four NoRegexp tests
- Evidence doc → docs contract tests green with the new row
- Skip gap documented → `mruby_methods.md:42`, `README.md:43`, `no_regexp.md:59`
- Probe on engines, triple-triad, gem contents → delivery evidence, all fresh
- Probe on CRuby, probe against cop → `regexp_cases_test.rb` (three tests)

Every test named in `## Proof` exists. The two changed `mruby_methods_test.rb` inputs are the decided change from the plan, not a weakened test. No test was skipped or deleted.

- [ ] Nit: Commit `ebd6092` holds the cop, its registration and config, the MrubyMethods skip, both docs, README, AGENTS.md and five test files, but its subject names only CLI tests and docs. Playbook rule 18 asks one logical change per commit, and plan steps 3–8 describe separate steps — `lib/rubocop/cop/dragonruby/no_regexp.rb:1` → fixed (Skip calls on a regexp literal in DragonRuby/MrubyMethods)
- [ ] Nit: The workaround says `sub` works with a string pattern on the engine. Neither the scratch run nor the regexp probe ran `sub` with a string; only `gsub("a", "bb")` is evidence. Playbook rule 22: add a `sub_string` control to the probe or drop the claim — `docs/cops/dragonruby/no_regexp.md:32` → fixed (Probe the workaround String methods with a string pattern)
- [ ] Nit: Acceptance criterion says triple-triad gets "only the two regexps" in `ruby_version_test.rb`; the cop reports three (`10:18`, `14:18`, `28:48`, the last a `String#[]` regexp). The behaviour is right and the evidence records the miss; the PR handover must state it, because the criterion as written does not hold — `docs/changes/regexp-cop/plan.md:95` → dismissed: no code change; the delivery account and the PR body state the three reports and the plan's miscount
- [ ] Nit: `test_no_regexp_is_off_without_new_cops` refutes the message text, not the cop name. A later message change makes the test pass whether the cop runs or not; refute `DragonRuby/NoRegexp` instead — `test/integration/cli_test.rb:135` → fixed (Refute the NoRegexp offense line in the off-by-default CLI test)
- [ ] Nit: The interpolated case is `/#{"a"}/o`, not the plan's `/#{x}/`, and nothing says why the literal interpolation and the `o` flag are there. A reader of the probe cannot tell whether the `o` flag matters for the engine result — `tools/regexp_probe/app/regexp_cases.rb:9` → fixed (Interpolate a variable in the probe's interpolated regexp case)

## Round 2 — 2026-12-09T08:27:09Z — 57cf020

Checks: `bundle exec rake` green at `57cf020` (175 runs, 0 failures; RuboCop 46 files, no offenses). Delivery evidence: tests, lint, audit and the regexp probe are stale (recorded at `ebd6092`); triple-triad and gem contents are fresh. Every commit carries the MatheusRich co-author trailer. Round 1 fixes verified: the cop, the MrubyMethods skip and the probe changes are separate commits; `sub_string` and four more controls are in the probe; the interpolated case interpolates a variable; the off-by-default CLI test refutes `C: DragonRuby/NoRegexp:`.

Bugs: none found. Security: none found. Design: every method has an inline RBS signature and matches `### Signatures`; no Law of Demeter chain; no glossary `Avoid:` word.

- [ ] Important: The doc says the probe ran on both builds and that all 7 controls returned their CRuby values (`"bb"`, `true`, `1`, `["a", "b"]`). The only engine run on record is at `ebd6092`, before `8c70718` and `f31d3c9`: it had one control (`gsub_string`) and the old `/#{"a"}/o` case. The probe folder was last touched at 09:04, before `regexp_cases.rb` changed at 09:23, so the changed probe never ran on an engine. The `sub`, `include?`, `start_with?`, `end_with?`, `index` and `split` controls and the lambda with a default argument are unverified on mruby (plan invariant 7, acceptance criterion "the regexp probe, run once on each engine build", playbook rule 22). Rerun the probe on 6.53 and 7.25 with the `AGENTS.md` command, record it with `delivery-evidence`, and correct the doc if any line differs — `docs/cops/dragonruby/no_regexp.md:11` → dismissed: the changed probe had run on both builds before the commits, unrecorded; it now ran again at 7997454 and is recorded with delivery-evidence, all 16 cases RAISED and all 7 controls OK on both builds, matching the doc line for line, so no doc change
- [ ] Nit: The `names` test helper moved from below `build` to above it with no change. The hunk is not needed by the task (playbook rule 21) — `test/rubocop/cop/dragonruby/mruby_methods_test.rb:119` → dismissed: the move is required, Obsession/MethodOrder reports names out of order once the new tests call it before build
- [ ] Nit: "The probe does not cover three rows" is followed by four facts: the third bullet holds both `Object.const_defined?(:Regexp)` and `$~`/`$1`. Say four, or split the bullet — `docs/cops/dragonruby/no_regexp.md:24` → fixed (Count the four facts the regexp probe does not cover)

## Round 3 — 2026-12-09T08:30:51Z — 7997454

Checks: `bundle exec rake` green at `7997454` (175 runs, 445 assertions, 0 failures; RuboCop 46 files, no offenses). Delivery evidence all fresh: tests, lint, audit and the regexp probe on 6.53 and 7.25 recorded at `7997454`; triple-triad and gem contents recorded at `ebd6092`, still fresh. Working tree holds only this file. Round 2 outcomes verified: the probe rerun on both builds is recorded with `delivery-evidence` at `7997454`; the doc's counts match the probe (16 regexp cases, 7 controls); the "does not cover" list now says four facts with one bullet each.

Bugs: none found. Security: none found. Compliance: the only change since round 2 is the doc count fix; no test added, weakened, skipped or deleted. Design: unchanged since round 2; every method has an inline RBS signature and matches `### Signatures`; no Law of Demeter chain; no glossary `Avoid:` word.

No findings.
