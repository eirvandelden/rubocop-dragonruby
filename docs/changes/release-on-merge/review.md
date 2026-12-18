# Review: Release on merge

## Round 1 — 2026-12-18T14:16Z — 80e191f

Base `origin/main` (fetched). Working tree clean. Passes: Bugs, Security, Compliance, Design.

- [ ] Important: The acceptance test proves less than its Proof line promises. The Proof maps the first acceptance criterion to `test_minor_fragment_releases_next_minor_tag_and_release` "with every stamp, tag, major tag and GitHub Release". The test asserts the `X.Y.Z` tag, that a GitHub Release exists, `VERSION`, the changelog section and the deleted fragment. It does not assert both `Gemfile.lock` lines, the `"<<next>>"` replacement in `config/default.yml` (its fixture writes one), the major tag on the new release, or GitHub Release notes equal to the changelog section. Unit tests cover each piece (`stamp_test.rb`, `remote_test.rb` `test_the_moving_major_tag_follows_the_newest_release`, `repository_test.rb:54`), and the rehearsal below shows the whole flow works, but the one integration test the plan names does not prove the criterion end to end. Fix: assert both lockfile lines say `1.3.0`, `config/default.yml` says `VersionAdded: "1.3"`, `git ls-remote origin refs/tags/1` equals the `1.3.0` tag, and `@runner.releases["1.3.0"]` equals the new section body — `test/tools/semver/release_flow_test.rb:29` → fixed (Stamp the README install pin at each release)
- [ ] Nit: `cop_options` and `engine_builds` raise `NoMethodError` when a top-level key has no mapping (`Foo/Bar:` with nothing under it, or a build key with no body). `bin/surface` rescues only `ArgumentError`, `KeyError` and `CommandFailed`, so the check dies with a backtrace that names no file. It fails closed. Treat a non-Hash value as `unparsed:yaml`, or read it with `Hash(options)` — `tools/semver/parsers.rb:15` → fixed (Read a cop or engine build with nothing under it as empty)
- [ ] Nit: The override example `cops: internal rename` points the wrong way. A cop rename breaks a consumer whose `.rubocop.yml` names the old cop, and it also fires `cop_options` removed (major), so that override alone does not pass. Pick an example that is truly not consumer-facing, or drop it — `AGENTS.md:33` → fixed (Give the override example a case that does not reach consumers)
- [ ] Nit: The pin `tag: "0.3.0"` is stale at this merge (`0.4.0`) and after each later release, and the `0.3.0` retro tag carries `VERSION = "0.1.0"`. The text says to take the newest tag from the Releases page, so this is cosmetic. `Stamp` could rewrite the pin in a later PR — `README.md:15` → fixed (Stamp the README install pin at each release)
- [ ] Nit: `Semver::Parsers.load_yaml` is public, but the plan's Signatures sign only the five parsers. It is a helper; make it private (`class << self` with `private`) — `tools/semver/parsers.rb:40` → fixed (Read a cop or engine build with nothing under it as empty)
- [ ] Nit: Checkout keeps its credentials while the job runs PR-head code. The token is read-only, so the risk is low, but `persist-credentials: false` costs nothing, as in `release.yml`. It would be a named adaptation of appkit's file — `.github/workflows/changelog-check.yml:16` → fixed (Drop the checkout credentials in the changelog check)

What was checked:

- Byte copies: `tools/semver.rb`, `bin/release`, `level`, `version`, `fragment`, `release`, `repository`, `check`, `rule`, `surface_change` and `finding` are byte-equal to appkit `origin/HEAD:script/semver/`. `findings.rb` differs only in `&block`, `bin/surface` only in the usage path: the named adaptations.
- `bundle exec rake`: 299 runs, 0 failures, 0 errors, 0 skips; RuboCop 80 files, no offenses.
- `ruby tools/semver/bin/surface --base origin/main --head HEAD`: declared minor, exit 0.
- Surface rules on real history: `0.1.1..0.2.0` and `0.2.0..0.3.0` give a minor floor (cops, cop options, engine builds); `0.1.0..0.1.1` gives no finding. That matches the retro levels.
- Retro tags on `origin`: `0.1.0` `ab0f51d`, `0.1.1` `e0c5654`, `0.2.0` `de130d7`, `0.3.0` `f8b9812`, lightweight.
- Rehearsal in a scratch clone (bare `origin` seeded by fetch, `gh` stub): merging this branch and running `ruby tools/semver/bin/release` gives commit `Release 0.4.0`, tags `0.4.0` and `0` on it, `VERSION = "0.4.0" #: String`, both lockfile lines `0.4.0`, a `## 0.4.0 - 2026-12-18` section, the fragment deleted, and `gh release create` for `0.1.0` to `0.4.0` with their changelog sections. `bundle check` passes on the stamped lockfile.
- Compliance: every test the Proof names exists. Each release and check criterion maps to its Proof test; the first criterion is covered in parts (finding above). `check_test.rb` has 13 tests against the plan's 14: appkit's `test_patch_fragment_below_floor_fails_with_file_and_level` is folded into `test_added_cop_fails_with_patch_and_passes_with_minor`, which keeps its file-and-level assertion. No existing test is weakened.
- Security: `release.yml` keeps the token in the "Cut the release" step only, masks the auth header and checks out with `persist-credentials: false`. `changelog-check.yml` runs on `pull_request`, not `pull_request_target`, with `contents: read`.
- Files the plan keeps unchanged (`version.rb`, `Gemfile`, gemspec, `Rakefile`) are unchanged. GLOSSARY has no `Avoid:` words.

## Round 2 — 2026-12-18T14:49Z — 3ad588e

Base `origin/main` (fetched). Working tree clean apart from this file. Passes: Bugs, Security, Compliance, Design. Scope: the four fix commits since `80e191f`, plus a reread of the full diff.

- [ ] Nit: The plan no longer describes the stamp that was built. `Stamp.apply` now writes five files and `write_readme` is a new public method, but `### Signatures` under `## Design` signs only `write_version`, `write_lockfile`, `write_cop_config` and `write_changelog` and says "writes all four files". `### Complexity` says "4 reads, 4 writes", the invariant names only `VERSION` and the lockfile lines, and `## Files that change` and Design decisions say four stamped files. Record the README pin in `plan.md` (signature, invariant, files, the decision that the round 1 nit moved it into this change) — `tools/semver/stamp.rb:43` → fixed (docs: record the README pin stamp in the plan)

What was checked:

- Round 1 fixes: each `→ fixed` subject names a commit on this branch, and each change does what the finding asked.
- `release_flow_test.rb` now asserts `VERSION` with its `#: String`, both lockfile lines, `VersionAdded: "1.3"`, the README pin, the GitHub Release notes equal to the section body, and the major tag `1` on the same commit as `1.3.0` through `ls-remote` (peeled). The first acceptance criterion is proven end to end.
- `Parsers.cop_options` and `engine_builds` read a nil value as no options through the private `mapping`; `load_yaml` is private. `parsers_test.rb` covers both nil cases.
- `Stamp::README_PIN` matches exactly one line of the real `README.md` and rewrites only the version (applied in memory: `tag: "0.4.0"`). `stamp_test.rb` proves another gem's `tag:` stays.
- `changelog-check.yml` checks out with `persist-credentials: false`; `workflows_test.rb` asserts the key is present and false.
- The AGENTS.md override example is now `gemspec: the constraint only widens the range`, and it says a rename is never such a case.
- `bundle exec rake`: 303 runs, 0 failures, 0 errors, 0 skips; RuboCop 80 files, no offenses.
- `ruby tools/semver/bin/surface --base origin/main --head HEAD`: declared minor, exit 0.
- No test weakened, skipped or deleted. No new dependency.

## Round 3 — 2026-12-18T15:05Z — 1bb828c

Base `origin/main` (fetched). Working tree clean apart from this file. Passes: Bugs, Security, Compliance, Design. Scope: the one fix commit since `3ad588e`, plus a reread of the full diff.

- [ ] Nit: One count in the plan still says four. The Design decision on ported tests says every releasing fixture calls `write_stamped_files` "because `Stamp.apply` reads four files"; it now reads five, and the test setup line and `semver_test_helper.rb:201` already say five. Change "four" to "five" — `docs/changes/release-on-merge/plan.md:300` → fixed (docs: count five stamped files and five workflow tests in the plan)

What was checked:

- Round 2 fix: `1bb828c` records the README pin in Scope, the `Stamp` signatures (`README`, `README_PIN`, `write_readme`), Complexity (5 reads, 5 writes), the invariant, Design decisions, Files that change, Proof and the test setup. Each matches `tools/semver/stamp.rb`.
- `stamp_test.rb` holds the five tests the Proof names, `test_readme_pin_names_the_release` included. `write_stamped_files` writes five files and a second `tag:` line that must stay.
- `Stamp::README_PIN` matches the one install line of the real `README.md` (`tag: "0.3.0"`).
- `bundle exec rake`: 303 runs, 733 assertions, 0 failures, 0 errors, 0 skips; RuboCop 80 files, no offenses.
- `ruby tools/semver/bin/surface --base origin/main --head HEAD`: declared minor, exit 0.
- No code changed since round 2; no test weakened, skipped or deleted; no new dependency.

## Round 4 — 2026-12-18T15:02Z — d458175

Base `origin/main` (fetched, `f8b9812`). Working tree clean apart from this file. Passes: Bugs, Security, Compliance, Design. Scope: the one fix commit since `1bb828c`, plus a reread of both workflows and the fragment.

No findings.

What was checked:

- Round 3 fix: `d458175` changes "four" to "five" in the ported-tests decision (`plan.md:300`). It also names `test_check_workflow_drops_the_checkout_credentials_before_it_runs_pull_request_code` in the Proof's `workflows_test.rb` line; that test exists, and the file holds five tests.
- The one "four stamped files" left in the plan sits in the round 1 critique record (`plan.md:416`). It records the plan as it stood then, so it stays.
- `release.yml`: serialised `release` group without cancel, `persist-credentials: false`, the token only in "Cut the release", auth header masked. `changelog-check.yml`: `pull_request` with `contents: read`, `persist-credentials: false`, base and head SHAs passed through `env`, not interpolated into the script.
- `changelog.d/release-on-merge.md` declares `level: minor`; `ruby tools/semver/bin/surface --base origin/main --head HEAD` gives declared minor, exit 0.
- `bundle exec rake`: 303 runs, 733 assertions, 0 failures, 0 errors, 0 skips; RuboCop 80 files, no offenses.
- No code changed since round 2; no test weakened, skipped or deleted; no new dependency.
