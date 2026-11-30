# Review: private-class-method-cop

## Round 1 — 2026-11-30T13:39Z — 2af1683

Passes run: Bugs, Security, Compliance, Design. `bundle exec rake` is green: 69 runs, 0 failures, 20 files with no offenses. The working tree holds only the untracked `BRIEF.md`, as the plan says.

- [ ] Important: Autocorrect deletes comments inside the call's range. `private_class_method :a, # keep me` with `:b` on the next line becomes `class << self` / `private :a, :b` / `end`, and the comment is gone. The rewrite replaces the whole node range and rebuilds it from argument sources, so `rubocop -a` silently loses user text. Refuse the rewrite when the call's range holds a comment (for example `processed_source.contains_comment?(node.source_range)`), and add a `..._comment_inside_arguments` case to `ClassMethodCopTests::UNCORRECTABLE`; both cops need the change — `lib/rubocop/cop/dragonruby/private_class_method.rb:31` → fixed (fix: keep comments inside a class-method call by refusing its autocorrect)
- [ ] Nit: `test_autocorrect_rewrites_both_calls` corrects only a `private_class_method` call; the name promises both cops. Add a `public_class_method` call or rename the test — `test/integration/cli_test.rb:23` → fixed (test: cover both cops in the CLI autocorrect test)
- [ ] Nit: The plan's test setup says the runner sets `ProcessedSource#config` and `#registry`; `CopRunner.processed_source` sets only `config`. Set the registry or correct the plan line — `test/support/cop_runner.rb:28` → fixed (docs: align plan with the implemented helpers, files and runner)
- [ ] Nit: `spinel-coop/setup-rv@main` is a third-party action on a mutable branch ref, in both CI jobs. A push to that branch runs in this CI with no review, and dependabot cannot bump it. Pin a release tag or commit SHA — `.github/workflows/ci.yml:17` → dismissed: the workflow mirrors the reference repo's CI (journal_administration also uses `@main`), and the `v1` tag is unverified with `ruby-version: current`; CI has not run yet
- [ ] Nit: The plan's Design signs the private helper `correctable?`; the code names it `rewritable?`. The reason (a clash with `RuboCop::Cop::Base`) is in `AGENTS.md`, but the Signatures in `plan.md` still say `correctable?` — `lib/rubocop/cop/dragonruby/private_class_method.rb:39` → fixed (docs: align plan with the implemented helpers, files and runner)
- [ ] Nit: Files that change names `test/test_helper.rb` as the cop runner. The diff adds three files it does not list: `test/support/cop_runner.rb`, `test/support/class_method_cop_tests.rb` and `test/support/docs_contract.rb`. Add them to the plan's list — `test/support/cop_runner.rb:1` → fixed (docs: align plan with the implemented helpers, files and runner)

2 more nits not listed.

## Round 2 — 2026-11-30T13:42Z — 0119373

Passes run: Bugs, Security, Compliance, Design. `bundle exec rake` is green: 71 runs, 0 failures, 20 files with no offenses. Round 1's fixes hold: the comment case is refused in both cops and has a test, the CLI test corrects both cops, and `plan.md` names `rewritable?`, the support files and the runner setup. The working tree holds only the untracked `BRIEF.md` and this file.

- [ ] Nit: `comment_inside?` uses `ProcessedSource#contains_comment?`, which checks whole lines, not the call's range. So `private_class_method :a # used by build` is reported but never corrected, although the comment is outside the call and `plan.md` and the code comment say "inside the call". Verified with `CopRunner`: 1 offense, source unchanged. The result is safe but refuses a common form. Check only comments within the range (for example `processed_source.comments.any? { |comment| node.source_range.contains?(comment.source_range) }`) and add a trailing-comment case to the correctable tests, or keep the line rule and say "a comment on the call's lines" in the plan and the code comment — `lib/rubocop/cop/dragonruby/private_class_method.rb:73` → fixed (fix: rewrite a class-method call that has a trailing comment)
- [ ] Nit: Both cop docs list when a call is correctable and every refused case, but not the comment condition added in round 1. The "Correctable call" definition in `AGENTS.md` and the plan's Domain terms omit it too. Add "no comment in the call" to the definition and the refused list — `docs/cops/dragonruby/private_class_method.md:32` → fixed (docs: state the comment condition of a correctable call)

## Round 3 — 2026-11-30T13:44Z — 24915b3

Passes run: Bugs, Security, Compliance, Design. `bundle exec rake` is green: 73 runs, 0 failures, 20 files with no offenses. Round 2's fixes hold: `comment_inside?` checks only comments within the call's range, and a trailing-comment test proves the rewrite keeps the comment after `end`. Probed with `CopRunner`: a trailing comment on a multi-line call, two calls with trailing comments, a call followed by `; foo # c`, a comment inside parentheses, and an `=begin` block inside the call. Each result parses at Ruby 3.0, and each comment inside a call blocks the rewrite. The docs, `AGENTS.md` and the plan's Domain terms now state the comment condition. The working tree holds only the untracked `BRIEF.md` and this file.

- [ ] Nit: The plan's `on_send` sketch still says `if correctable?(node)`; round 1 renamed the helper to `rewritable?` and the sketch two lines below says so. Change the sketch to `rewritable?(node)` — `docs/changes/private-class-method-cop/plan.md:187` → fixed (docs: use rewritable? in the plan's on_send sketch)

## Round 4 — 2026-11-30T13:46Z — 069823b

Passes run: Bugs, Security, Compliance, Design. `bundle exec rake` is green: 73 runs, 0 failures, 20 files with no offenses. Round 3's fix holds: the plan's `on_send` sketch now says `rewritable?(node)`, and the only other `correctable?` in the plan explains the clash. Probed with `CopRunner`: tab indentation, a modifier `if`, a modifier `rescue`, both cops in one class, `?a` and `%q()` and `:"c"` arguments, a multi-line parenthesised call, a call followed by `; def`, CRLF line endings, a `Class.new do` block assigned to a constant, and a call after `class A; end;` at top level. Each result parses at Ruby 3.0, each refused form stays unchanged, and tab indentation is kept. The working tree holds only the untracked `BRIEF.md` and this file.

No findings.
