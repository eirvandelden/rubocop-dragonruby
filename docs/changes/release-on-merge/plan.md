# Plan: Release on merge

Author: Etienne van Delden. Status: accepted (2026-12-18). Type: feature. Delivery: autonomous. Codex: no.

## Problem

rubocop-dragonruby has no releases. `lib/rubocop/dragonruby/version.rb` says `0.1.0` since PR #1 and never moves, no git tag exists, and there is no changelog. A consumer such as `eirvandelden/triple-triad` cannot pin a known version, cannot see what changed between two commits, and cannot tell whether an update breaks its lint run. Nothing tells a contributor which changes break consumers.

## Proposed outcome

Each merge to `main` cuts a semver release `X.Y.Z` (no `v` prefix): it bumps `VERSION`, writes a `CHANGELOG.md` section, tags the commit, moves the major tag and creates a GitHub Release. A pull request declares its level in a fragment, and a PR check fails when the diff touches the public surface with a level below the floor it detects. The history gets retro versions, so the first automatic release continues a real sequence.

## Affected users and systems

- Maintainers (Etienne, agents): write a fragment per PR instead of a version.
- Consumers (`eirvandelden/triple-triad`): can pin `tag: "X.Y.Z"`; the unpinned GitHub source keeps working.
- GitHub: two new workflows (release, changelog check), tags, GitHub Releases, one bot commit on `main` per merge.

## Constraints

- Copy appkit's strategy (`~/Developer/appkit` at `origin/HEAD`: `script/semver/`, `.github/workflows/release.yml`, `.github/workflows/changelog-check.yml`, `test/semver/`) with no local variations beyond what this repository needs.
- Playbook rule 11: no new gems. The port uses the standard library and Minitest only. appkit's tests use `ActiveSupport::TestCase`; ActiveSupport is in `Gemfile.lock` only as a transitive dependency of `rubocop-rails`, never a direct one, so the tests do not use it. Adding a gem stays a stop-and-ask.
- RuboCop lints the whole repository at `TargetRubyVersion: 3.0` with `rubocop-eirvandelden`. The port uses Ruby 3.0 syntax: no anonymous block parameter (`def each(&)`), no hash shorthand. `Data.define` (a 3.2 API, not syntax) is fine: `tools/semver` never ships in the gem, and the Rubies that run it are CI's 3.4 and 4.0 and the release runner's `.ruby-version` (4.0.10). Piping each appkit file through `rubocop --stdin` with this repository's config flags only `findings.rb` (`def each(&)`).
- `tools/` is maintainer tooling outside the gem; the gemspec `files` list is an allow-list that names neither `tools/` nor `changelog.d/`.
- `Gemfile.lock` is committed and names the gem twice: `rubocop-dragonruby (0.1.0)` under `PATH` (line 20) and under `CHECKSUMS` (line 201). A release stamps both.
- `main` has no branch protection, so `github-actions[bot]` can push the release commit. A push with `GITHUB_TOKEN` triggers no other workflow, so the release commit starts no second run.
- `Release` refuses to run without a baseline `X.Y.Z` tag, so the retro tags must be on `origin` before this change merges.
- Approved permissions: adding `.github/workflows/release.yml` and `.github/workflows/changelog-check.yml` (playbook rule 13); pushing the four retro tags to `origin` before merge.

## In scope

- Release tooling ported from appkit into `tools/semver/`, with tests in `test/tools/semver/`.
- `.github/workflows/release.yml` and `.github/workflows/changelog-check.yml`.
- Surface rules for this repository's public surface: cops, cop options, engine builds, gemspec runtime dependencies, `required_ruby_version`.
- The release stamps `version.rb`, both `Gemfile.lock` lines, `"<<next>>"` in `config/default.yml`, the README install pin, and `CHANGELOG.md`.
- `CHANGELOG.md` with retro sections; retro tags `0.1.0`, `0.1.1`, `0.2.0`, `0.3.0` on `origin`.
- This change's own fragment, `changelog.d/release-on-merge.md`, `level: minor`.
- AGENTS.md section "Releases and versions"; README install snippet pins a tag and links `CHANGELOG.md`.

## Out of scope

- Publishing to RubyGems.
- Branch protection on `main`.
- Changes to the cops' behaviour, to cop option defaults or to `data/mruby_methods.yml`.
- A retro script (appkit's `retro.rb`): four tags are made by hand.
- Updating `eirvandelden/triple-triad` to pin a tag.
- Sharing the release tooling between personal repositories.

## Acceptance criteria

Release (one merge to `main`; last release `0.4.0` in each example unless named):

- Merging a PR with a `level: minor` fragment releases `0.5.0`: `VERSION` and both `Gemfile.lock` lines say `0.5.0`, `CHANGELOG.md` starts with `## 0.5.0 - <date>` and the fragment's sections, the fragment is gone, tag `0.5.0` and a GitHub Release `0.5.0` with the same notes exist, and tag `0` points at `0.5.0`.
- Merging a PR without a fragment releases `0.4.1`, whose notes list the commit subjects since `0.4.0` under `### Changed`.
- With a `patch` and a `minor` fragment pending, the release is `0.5.0`; with a `major` fragment pending, the release is `1.0.0`.
- A cop with `VersionAdded: "<<next>>"` released as `0.5.0` says `VersionAdded: "0.5"` afterwards, and `VERSION = "0.5.0" #: String` keeps its comment.
- When another push lands on `main` during a run, the run replans from the new tip and publishes; after three rejected pushes it fails, and no tag stays behind.
- The release pushes `main` and the new `X.Y.Z` tag in one atomic push, then the major tag, and nothing else; only the step that runs the release sees the token.
- A run on a commit that already carries the newest tag publishes nothing.
- A run on a branch with no `X.Y.Z` tag stops with "run the retro first".
- A tag that has no GitHub Release gets one on the next run, with its `CHANGELOG.md` section as notes.

Changelog check (one PR against `main`):

- A PR that adds a cop to `config/default.yml` fails with `level: patch` and passes with `level: minor`.
- A PR that removes a cop, removes an engine build, changes a cop's `Enabled` or `EngineVersion` default, changes `required_ruby_version`, or adds or changes a runtime dependency needs `level: major`.
- A PR that adds an engine build or changes the missing-method list of an existing build needs `level: minor`.
- A PR that changes only a cop's `Description`, a doc or a test passes with no fragment.
- An `overrides:` entry with a rule id and a reason silences that rule; an override without a reason, or with an unknown rule id, fails the check.
- A PR that deletes a pending fragment, or lowers its level, fails the check.

History and docs:

- Before this change merges, `origin` has tags `0.1.0` (`ab0f51d`), `0.1.1` (`e0c5654`), `0.2.0` (`de130d7`) and `0.3.0` (`f8b9812`), and `CHANGELOG.md` has one section per tag.
- The merge of this change releases `0.4.0` (its own fragment is `level: minor`).
- `DragonRuby/MrubyMethods` says `VersionAdded: "0.2"` and `DragonRuby/NoRegexp` says `VersionAdded: "0.3"`, the releases that added them.
- The built gem holds no file from `tools/semver/` or `changelog.d/`.
- AGENTS.md tells an agent to write `changelog.d/<branch-slug>.md` with a level, and never to edit `version.rb` or `CHANGELOG.md` by hand.
- The README install snippet pins `tag: "X.Y.Z"`.

## Decisions

- Each merge to `main` cuts a release and bumps the version — Etienne's stated goal.
- Versions follow semver; tags are `X.Y.Z` with no `v` prefix — Etienne's stated goal.
- Copy the strategy of an existing personal repository rather than invent one — Etienne's request.
- Plan the release on merge and the PR changelog check in this one change — same strategy as appkit, no local variations.
- Retro-version the history — same strategy as appkit, no local variations.
- Keep appkit's moving major tag — same strategy as appkit, no local variations.
- A `level: major` fragment on `0.y.z` releases `1.0.0` (plain semver, appkit's `Version#bump` unchanged) — no special-case code.
- The merge of PR #1 (`ab0f51d`) is `0.1.0`; then `0.1.1` (#2, docs), `0.2.0` (#3, new cop), `0.3.0` (#4, new cop) — PR #1 is the first commit with a `version.rb`.
- Port appkit's copy into `tools/semver/` — one maintainer-tooling folder beside the probes and the generator.
- RubyGems publishing stays out of scope — it needs an API key secret and a gem name decision.
- Surface rules: cop added → minor, removed → major; cop option added → minor, removed → major; engine build added → minor, removed → major; gemspec runtime dependency added → major, removed → minor, changed → major; `required_ruby_version` changed → major — proposed by Claude, accepted by Etienne.
- A changed cop default (`Enabled`, `EngineVersion`, any option) needs `level: major` — a new offense in a consumer's CI is a breaking change; RuboCop enables pending cops only in a major.
- A changed missing-method list of an existing engine build needs `level: minor` — a list change that adds offenses is never a patch.
- The release replaces `"<<next>>"` in `config/default.yml` with the release's `major.minor` — no PR knows its release version in advance.
- The README install snippet pins `tag: "X.Y.Z"` — the point of a release is a pin.
- A Dependabot PR that changes a gemspec runtime constraint fails the check until a fragment or an override with a reason is added; AGENTS.md documents the fix — same as appkit; no consumer-facing constraint change slips through.
- Adding `.github/workflows/release.yml` and `.github/workflows/changelog-check.yml` is approved (playbook rule 13).
- Pushing the four retro tags to `origin` before merge is approved.
- The top risk is the bot push to `main`: a test proves the release pushes only `main` and the `X.Y.Z` tag atomically, with the token in one step — it is the only step that writes to `main`.
- Delivery is autonomous without Codex — a fresh Claude critiques the plan and Claude alone reviews the code.

## Open questions

None.

## Design

### Domain terms

Existing glossary terms used: **Engine build**, **Missing-method list**. New terms, for the glossary on acceptance:

- **Fragment** — one pull request's changelog entry, `changelog.d/<branch-slug>.md`: a level, optional overrides and the sections Added, Changed, Fixed and Upgrading.
- **Level** — `patch`, `minor` or `major`, in that order.
- **Declared level** — the highest level among a pull request's own new fragments; `patch` when it adds none.
- **Surface rule** — a rule id, a glob, a parser and a level for each of added, removed and changed facts of one file; the rule id is the word an override uses.
- **Floor** — the highest level among the findings of a diff.
- **Override** — a rule id and a reason in a fragment's front matter; it silences that rule.
- **Major tag** — the bare major number (`0`, `1`), moved to the newest release of that major.
- **Next placeholder** — the literal `"<<next>>"` in `config/default.yml`, replaced at release by the release's `major.minor`.
- **Retro version** — a tag given by hand to a merge that happened before releases existed.

### Diagrams

Release side; «copy» files are byte copies of appkit, «repo» files belong to this repository.

```mermaid
classDiagram
  class Release { <<copy>> +pending()$ +version() +due?() +notes() +cut() }
  class Repository { <<copy>> +merged_versions() +head_is?() +subjects_since() +in_added_order() +reconcile() +stage() +refresh() +publish() +ensure_release() }
  class Fragment { <<copy>> +pending(dir)$ +validate!() }
  class Version { <<copy>> +bump(level) +tag() +major_tag() }
  class Level { <<copy>> }
  class Stamp { <<repo>> +apply(version, notes, fragments)$ }
  Release --> Repository : asks tags, pushes through
  Release --> Fragment : reads pending
  Release --> Stamp : writes files through
  Release --> Version : bumps
  Fragment --> Level : has one
```

Check side.

```mermaid
classDiagram
  class Check { <<copy>> +between()$ +verdict() +declared() +fragments() +fragment_problems() }
  class SurfaceChange { <<copy>> +between()$ +findings() +check() +added_paths() +edited() }
  class Verdict { <<copy>> +passed?() +lines() }
  class Findings { <<adapted>> +floor() +unmet() }
  class Rule { <<copy>> +match?() +findings() }
  class Rules { <<repo>> ALL }
  class Parsers { <<repo>> }
  Check --> SurfaceChange : asks for the verdict
  SurfaceChange --> Rule : applies each match
  SurfaceChange --> Verdict : builds
  Verdict --> Findings : asks unmet
  Rules --> Rule : fills Rule ALL
  Rule --> Parsers : calls one
```

One release run.

```mermaid
sequenceDiagram
  participant WF as release.yml
  participant R as Release
  participant Repo as Repository
  participant S as Stamp
  WF ->> R : pending(repository).cut
  R ->> Repo : refresh, reconcile(merged_versions)
  loop at most 3 attempts
    R ->> Repo : refresh
    R ->> R : pending again from the tip of main
    alt due?
      R ->> S : apply(version, notes, fragments)
      S -->> R : version.rb, Gemfile.lock, default.yml, CHANGELOG.md, fragments
      R ->> Repo : stage, publish (commit, tag, atomic push, major tag)
      R ->> Repo : ensure_release(version, body)
    end
  end
```

ER diagram: not affected, no database. State diagram: not affected, the retry loop is in the sequence.

### Signatures

Copied byte for byte from appkit `origin/HEAD` (paths relative to `tools/`; the public interface is appkit's, each `def` already carries its `#:` comment):

- `semver.rb` (loader), `semver/bin/release`.
- `semver/level.rb` — `Semver::Level`, an ordered bump level: `self.parse`, `<=>`, `to_s`; `PATCH`, `MINOR`, `MAJOR`.
- `semver/version.rb` — `Semver::Version`, a semver number: `self.parse`, `bump`, `<=>`, `to_s`, `tag`, `major_tag`, `major`, `eql?`, `hash`.
- `semver/fragment.rb` — `Semver::Fragment`, one PR's changelog entry: `self.parse`, `self.validate!`, `self.pending`, `self.refuse_nested!`, `validate!`; readers `level`, `overrides`, `sections`, `path`.
- `semver/release.rb` — `Semver::Release`, the next release cut from the pending fragments: `self.pending(repository:, dir: "changelog.d", today:)`, `version`, `due?`, `notes`, `cut`.
- `semver/repository.rb` — `Semver::Repository`, the git and gh edge: `merged_versions`, `head_is?`, `subjects_since`, `in_added_order`, `reconcile`, `stage`, `refresh`, `publish`, `ensure_release`.
- `semver/check.rb` — `Semver::Check`, declared level against the floor: `self.between`, `verdict`, `declared`, `fragments`, `fragment_problems`.
- `semver/rule.rb` — `Semver::Rule`, one surface rule: `match?`, `findings`; reader `id`; `ALL`.
- `semver/surface_change.rb` — `Snapshot` (`self.at`, `paths`, `read`, `git`), `Verdict` (`passed?`, `lines`), `SurfaceChange` (`self.between`, `findings`, `check`, `added_paths`, `edited`).
- `semver/finding.rb` — `Semver::Finding`, a `Data.define` of rule, path, level, reason.

Adapted:

- `semver/bin/surface` — the usage comment names `tools/semver/bin/surface`.
- `semver/findings.rb` — `Semver::Findings`; `def each(&)` becomes:

  ```ruby
  #: () { (Finding) -> void } -> void
  def each(&block)
    @list.each(&block)
  end
  ```

Repository-specific (appkit's module names and method shapes, new content):

- `semver/stamp.rb` — `Semver::Stamp`, the files a release commit rewrites in this repository.

  ```ruby
  VERSION_FILE = "lib/rubocop/dragonruby/version.rb" #: String
  LOCKFILE = "Gemfile.lock" #: String
  COP_CONFIG = "config/default.yml" #: String
  CHANGELOG = "CHANGELOG.md" #: String
  README = "README.md" #: String
  README_PIN = /(gem "rubocop-dragonruby",[^\n]*\btag: ")\d+\.\d+\.\d+(")/ #: Regexp

  #: (version: Version, notes: String, fragments: Array[Fragment]) -> Array[String]
  def self.apply(version:, notes:, fragments:)   # writes all five files, deletes the fragments, returns the paths
  #: (Version) -> void
  def self.write_version(version)                # appkit's body; replaces only the quoted value, so ` #: String` stays
  #: (Version) -> void
  def self.write_lockfile(version)               # both `  rubocop-dragonruby (X.Y.Z)` lines (PATH and CHECKSUMS)
  #: (Version) -> void
  def self.write_cop_config(version)             # every "<<next>>" becomes "X.Y"
  #: (Version) -> void
  def self.write_readme(version)                 # the `tag:` pin of the rubocop-dragonruby gem line only
  #: (String) -> void
  def self.write_changelog(notes)                # appkit's body
  ```

- `semver/rules.rb` — `Semver::Rules`, this repository's surface rules; appkit's `self.build` and `Rule::ALL.replace(ALL)` unchanged.

  | id | glob | added | removed | changed |
  |---|---|---|---|---|
  | `cops` | `config/default.yml` | minor | major | — |
  | `cop_options` | `config/default.yml` | minor | major | major |
  | `engine_builds` | `data/mruby_methods.yml` | minor | major | minor |
  | `gemspec` | `rubocop-dragonruby.gemspec` | major | minor | major |
  | `ruby` | `rubocop-dragonruby.gemspec` | major | minor | major |

- `semver/parsers.rb` — `Semver::Parsers`, pure functions from file text to facts. YAML that does not parse gives `{ "unparsed:yaml" => text }`, which `Rule` ranks major.

  ```ruby
  #: (String) -> Hash[String, String]
  def self.cops(text)                  # each top-level key => ""
  #: (String) -> Hash[String, String]
  def self.cop_options(text)           # "<Cop> <Key>" => value.inspect; skips Description, Reference, VersionAdded, VersionChanged
  #: (String) -> Hash[String, String]
  def self.engine_builds(text)         # "<build>" => missing list joined; the engine label and cruby list are not facts
  #: (String) -> Hash[String, String]
  def self.gemspec_runtime(text)       # appkit's body
  #: (String) -> Hash[String, String]
  def self.required_ruby_version(text) # { "required_ruby_version" => requirement }, or {}
  ```

Not checked: rubocop-dragonruby declined Steep and rbs_rails.

### Complexity

- Release run: 1 tag list, 1 `git log` per pending fragment, 1 `gh release list`, 1 `gh` call per tag without a GitHub Release (4 on the first run, then 0 or 1), 1 `ls-remote` per major; each attempt adds 3 refresh calls, 3 publish calls and 1–2 `gh` calls, at most 3 attempts. O(fragments + missing releases + majors).
- Stamp: 5 reads, 5 writes, one delete per fragment; each linear in file size.
- Check: 1 `merge-base`, 1 `diff`, 2 `git show` per changed path per matching rule (at most 10 for the three surface files), plus 1–2 per touched fragment.
- No database; no query count applies.

### Invariants

- A copied file is byte-equal to its appkit source, except `findings.rb` (`&block`) and `bin/surface` (usage path). Enforced by review against `git -C ~/Developer/appkit show origin/HEAD:<path>`; no test.
- After a release commit, `VERSION`, both `Gemfile.lock` lines, the README install pin and the new tag hold the same `X.Y.Z`, and no `"<<next>>"` remains. Enforced by `Stamp.apply` in one commit and the atomic push in `Repository#publish`. Test: `stamp_test.rb`, `release_flow_test.rb`.
- The release commit and its tag reach `origin` together or not at all; a rejected push leaves no local tag. Enforced by `Repository#push_atomic`. Test: `repository_test.rb`, `remote_test.rb`.
- Only the "Cut the release" step sees the token, and checkout keeps no credentials. Enforced by `release.yml`. Test: `workflows_test.rb`.
- A release run with no `X.Y.Z` tag merged into HEAD fails before it writes anything. Enforced by `Release::NoBaseline`. Test: `release_test.rb`.
- A PR passes only when its declared level is at least the floor, apart from overridden rules. Enforced by `Verdict#passed?`. Test: `check_test.rb`.
- An override names a rule id from `Rules::ALL` and carries a reason. Enforced by `Fragment#validate!`. Test: `fragment_test.rb`, `check_test.rb`.
- A tag matches `\A\d+\.\d+\.\d+\z`, no `v`. Enforced by `Version::PATTERN`, `Repository::TAG_PATTERN`. Test: `version_test.rb`.

### Alternatives

- **A, least divergence (chosen).** The engine is a byte copy of appkit; only `stamp.rb`, `rules.rb`, `parsers.rb` differ. A later appkit fix copies over as a file. Matches the decision to copy appkit's strategy whole.
- **B, deepest modules (rejected).** Six classes, 16 public methods instead of ~73, `Gem::Version` and Integer levels. Rejected: it rewrites almost every file, so appkit fixes no longer copy over, and its unit tests become coarse.
- **C, one repository seam (rejected).** A generic engine with an injected `Profile`, no global `Rule::ALL`. Rejected: the seam pays off only when the engine is shared, which is out of scope, and it changes the signatures of `Release`, `Repository`, `Rule` and `Stamp`.

## Design decisions

- Etienne picked design A at the design gate; his typed "accepted" on this plan closes that gate.
- `required_ruby_version` gets its own rule id, `ruby`, so `gemspec_runtime` stays appkit's byte copy. An added line counts major and a removed line minor, the same as a runtime dependency; only "changed → major" was asked.
- `Stamp` rewrites both `rubocop-dragonruby (X.Y.Z)` lines in `Gemfile.lock`: Bundler writes both, and a stale `CHECKSUMS` line contradicts the `PATH` line.
- `Stamp` also rewrites the `tag:` pin of the README install snippet, added during review round 1: a pin written by hand went stale at the next merge. Only the `rubocop-dragonruby` gem line changes; another `tag:` in the README stays.
- No `upstream.yml` hash test: it adds a step to every copy from appkit and guards nothing a review cannot see.
- `NoBaseline` keeps appkit's message "run the retro first"; here the retro is the hand tagging in this plan.
- Tests port to plain `Minitest::Test` with `require "test_helper"`; each `assert_not*` becomes its `refute*` form, the style this repository already uses. `ActiveSupport` stays out (rule 11).
- `test/tools/semver/semver_test_helper.rb` deletes `GIT_DIR`, `GIT_INDEX_FILE`, `GIT_WORK_TREE`, `GIT_PREFIX` and `GIT_OBJECT_DIRECTORY` from `ENV` when it loads: the lefthook pre-commit hook runs the suite with git's hook environment, and a fixture git call would otherwise write into the real commit's index.
- Ported tests carry these named adaptations against appkit: `__dir__` paths one level deeper (`test/tools/semver/` against `test/semver/`); `lib/appkit/version.rb` becomes `lib/rubocop/dragonruby/version.rb`; every fixture that releases calls `write_stamped_files`, because `Stamp.apply` reads five files; `assert_not*` becomes `refute*`. All of appkit's `rule_test.rb` and its rule-bound `surface_change_test.rb` tests are rewritten: a test-local `Rule` on a lambda parser, one callable-level test with a lambda level, and surface fixtures on `config/default.yml` and `data/mruby_methods.yml`. Only `added_paths` and `snapshot_reads_paths` port almost unchanged.
- The retro tags are lightweight and unsigned (`git -c tag.gpgsign=false tag X.Y.Z <sha>`), like the bot's tags: the global git config signs tags with a 1Password prompt that stalls an autonomous pane.
- This change sets `VersionAdded` of `DragonRuby/MrubyMethods` to `"0.2"` and of `DragonRuby/NoRegexp` to `"0.3"`, matching their retro versions; the `cop_options` rule skips `VersionAdded`, so the floor does not move.
- appkit's `test/semver/gemspec_test.rb` is not ported. `test/gemspec_test.rb` already proves `tools/` is not shipped; it gets one `changelog.d/` assertion as a regression guard. It passes before the change, because the gemspec `files` list is an allow-list.
- The workflows keep appkit's SHA pin of `spinel-coop/setup-rv` and `actions/checkout@v7`; `workflows_test.rb` requires a SHA pin for each third-party action. `ci.yml` stays as it is.
- The retro `CHANGELOG.md` sections are dated by their merge commits: `0.1.0 - 2026-12-01`, `0.1.1 - 2026-12-01`, `0.2.0 - 2026-12-03`, `0.3.0 - 2026-12-09`. Their text comes from each PR's diff and title.

## Integration points

- GitHub Actions: `push` to `main`, `workflow_dispatch`, `pull_request`; `GITHUB_TOKEN` with `contents: write` for the release, `contents: read` for the check.
- `gh` CLI on the runner: `gh release list|view|create`.
- git on `origin`: atomic push of `main` and the tag; force push of the major tag.
- Bundler: the stamped `Gemfile.lock` must stay valid for `ci.yml`'s `install-gems: true`.
- Consumers: `eirvandelden/triple-triad` (unchanged by this change).

## Files that change

- `tools/semver.rb`, `tools/semver/bin/release`, `tools/semver/{level,version,fragment,release,repository,check,rule,surface_change,finding}.rb` — byte copies of appkit.
- `tools/semver/bin/surface`, `tools/semver/findings.rb` — appkit with the named adaptations.
- `tools/semver/{stamp,rules,parsers}.rb` — this repository's stamp, rules and parsers.
- `.github/workflows/release.yml` — appkit's, running `ruby tools/semver/bin/release`.
- `.github/workflows/changelog-check.yml` — appkit's, running `ruby tools/semver/bin/surface --base "$BASE_SHA" --head "$HEAD_SHA"`.
- `test/tools/semver/semver_test_helper.rb` — appkit's `GitFixture`, `FakeRunner`, `fragment_text`; clears the git hook environment at load; `write_stamped_files(fixture, version)` writing a minimal `version.rb`, a `Gemfile.lock` with both lines, a `config/default.yml` with `"<<next>>"` and `CHANGELOG.md`.
- `test/tools/semver/*_test.rb` — appkit's tests ported with the named adaptations (see Design decisions and Proof); new `stamp_test.rb`, `parsers_test.rb`, `surface_cli_test.rb` and `changelog_file_test.rb`; `rule_test.rb` and the rule-bound `surface_change_test.rb` tests rewritten; `check_test.rb` rebuilt on cop changes.
- `test/gemspec_test.rb` — one `changelog.d/` assertion (regression guard).
- `CHANGELOG.md` — new: header note, retro sections `0.3.0` to `0.1.0`, newest first.
- `changelog.d/release-on-merge.md` — this change's fragment, `level: minor`, `### Added`.
- `config/default.yml` — `VersionAdded` `"0.2"` for `DragonRuby/MrubyMethods`, `"0.3"` for `DragonRuby/NoRegexp`.
- `AGENTS.md` — section "Releases and versions": fragment format, level meanings for this repository, rule ids, overrides, `"<<next>>"`, never edit `version.rb` or `CHANGELOG.md`, the Dependabot gemspec case; Commands gets `ruby tools/semver/bin/surface --base origin/main --head HEAD`; Gotchas notes `tools/semver/` is CRuby-only.
- `README.md` — install snippet pins `tag: "X.Y.Z"`, says to take it from the newest GitHub Release, links `CHANGELOG.md`; each release rewrites the pin.
- `GLOSSARY.md` — the agreed terms (separate commit at acceptance).
- Not changed: `lib/rubocop/dragonruby/version.rb` (the first release stamps it), `Gemfile`, gemspec, `Rakefile` (its glob already finds `test/tools/semver/*_test.rb`).

## Order of work

1. Write `test/tools/semver/semver_test_helper.rb` and the acceptance test `release_flow_test.rb` (`test_minor_fragment_releases_next_minor_tag_and_release`), run it, watch it fail on the missing `tools/semver`.
2. Copy the byte-copy engine files and adapt `findings.rb`; port `level`, `version`, `fragment`, `findings` tests; green.
3. Write `stamp.rb` with `stamp_test.rb`; port `repository`, `release`, `remote` tests; the acceptance test goes green.
4. Write `parsers.rb` and `rules.rb` with `parsers_test.rb`; port `rule`, `surface_change`, `check` tests against this repository's rules; green.
5. Add `bin/surface` with `surface_cli_test.rb`; run it on this branch against `origin/main`.
6. Add both workflows with `workflows_test.rb`.
7. AGENTS.md section with `agent_rules_test.rb`; README; `test/gemspec_test.rb`.
8. `CHANGELOG.md` retro sections with `changelog_file_test.rb`, `changelog.d/release-on-merge.md`, and the two `VersionAdded` values.
9. Tag `ab0f51d` `0.1.0`, `e0c5654` `0.1.1`, `de130d7` `0.2.0`, `f8b9812` `0.3.0` with `git -c tag.gpgsign=false tag`; push the four tags; verify with `git ls-remote --tags origin`.
10. Rehearse a release end to end in a scratch clone with `commit.gpgsign false` and `tag.gpgsign false` set locally (see Proof); commit once from the worktree with the pre-commit hook active and confirm the commit holds only the intended files; `bundle exec rake`, `bundle exec bundler-audit check --update`.

## Risks

- Branch protection added to `main` later blocks the bot push; the run fails loudly and publishes nothing. AGENTS.md says a protection rule needs a bypass for `github-actions[bot]`.
- A retro tag checks out a `version.rb` that says `0.1.0` (for `0.1.1`, `0.2.0`, `0.3.0`), and its `config/default.yml` says `VersionAdded: "0.1"` for every cop. Accepted: appkit's retro has the same property; the first stamped version is `0.4.0`, which carries the corrected `VersionAdded` values.
- The release commit gets no CI run (a `GITHUB_TOKEN` push triggers no workflow). It changes only stamped files; the tests cover the stamp.
- RuboCop at 3.0 may flag appkit code that passed at 4.0 beyond `def each(&)`. Fix in place; each fix to a byte-copy file is a named adaptation in this plan's spirit, listed in the PR.
- A Dependabot gemspec PR fails the check until a fragment is added (decided).
- The surface parsers are a heuristic: they cannot see a changed cop behaviour with the same config. AGENTS.md says to judge those by hand.
- The first workflow run happens only after merge; delivery cannot observe it. The rehearsal in step 10 stands in for it.

## Proof

- Minor fragment releases `0.5.0` with every stamp, tag, major tag and GitHub Release → `test/tools/semver/release_flow_test.rb` `test_minor_fragment_releases_next_minor_tag_and_release`
- No fragment releases a patch from commit subjects → `test/tools/semver/release_test.rb` `test_no_fragment_releases_patch_from_commit_subjects`
- Highest level wins → `test/tools/semver/release_test.rb` `test_highest_level_wins_in_either_order`
- Major on `0.y.z` gives `1.0.0` → `test/tools/semver/version_test.rb` `test_bump_major_on_zero_major_gives_one_zero_zero`
- `"<<next>>"` becomes `"0.5"` and `#: String` stays → `test/tools/semver/stamp_test.rb` `test_next_placeholder_becomes_the_release_major_minor`, `test_version_line_keeps_its_rbs_comment`
- Replans after a moved `main`; fails after three rejections; no tag stays → `test/tools/semver/remote_test.rb` `test_rejected_push_replans_from_the_advanced_remote_tip`, `test_run_fails_after_three_rejected_attempts`, `test_rejected_atomic_push_changes_nothing`
- Pushes `main` and the tag atomically, then the major tag, nothing else; token in one step → `test/tools/semver/repository_test.rb` `test_publish_pushes_main_and_the_tag_atomically_then_the_major_tag`; `test/tools/semver/workflows_test.rb` `test_release_workflow_pins_third_party_actions_and_keeps_the_token_to_one_step`
- Rerun on a tagged commit publishes nothing → `test/tools/semver/release_test.rb` `test_rerun_on_release_commit_creates_no_second_tag`
- No baseline stops the run → `test/tools/semver/release_test.rb` `test_release_refuses_when_no_version_tag_exists`
- Missing GitHub Release is repaired from the changelog → `test/tools/semver/release_test.rb` `test_missing_github_release_is_repaired`
- Added cop: patch fails, minor passes → `test/tools/semver/check_test.rb` `test_added_cop_fails_with_patch_and_passes_with_minor`
- Removed cop, removed build, changed `Enabled`, changed `EngineVersion`, changed `required_ruby_version`, added or changed dependency need major → `test/tools/semver/surface_change_test.rb` `test_removed_cop_floor_is_major`, `test_removed_engine_build_floor_is_major`, `test_changed_enabled_default_floor_is_major`, `test_changed_engine_version_default_floor_is_major`, `test_changed_required_ruby_version_floor_is_major`, `test_added_runtime_dependency_floor_is_major`, `test_changed_runtime_dependency_floor_is_major`
- Added build and changed missing-method list need minor → `test/tools/semver/surface_change_test.rb` `test_added_engine_build_floor_is_minor`, `test_changed_missing_method_list_floor_is_minor`
- Description, doc or test only passes with no fragment → `test/tools/semver/check_test.rb` `test_description_doc_and_test_changes_pass_without_a_fragment`
- Override with reason passes; blank reason or unknown id fails → `test/tools/semver/check_test.rb` `test_override_in_the_fragment_passes`; `test/tools/semver/fragment_test.rb` `test_blank_override_reason_raises`, `test_unknown_override_rule_is_refused`
- Deleted or lowered pending fragment fails → `test/tools/semver/check_test.rb` `test_deleting_a_pending_fragment_is_a_problem`, `test_lowering_a_pending_fragment_is_a_problem`
- Retro tags on `origin` → check: `git ls-remote --tags origin` lists `0.1.0 0.1.1 0.2.0 0.3.0`, and `git rev-list -n1 <tag>` gives `ab0f51d e0c5654 de130d7 f8b9812` in order
- `CHANGELOG.md` has one section per retro tag → `test/tools/semver/changelog_file_test.rb` `test_changelog_has_the_retro_sections_newest_first` (static headings `## 0.3.0 - 2026-12-09`, `## 0.2.0 - 2026-12-03`, `## 0.1.1 - 2026-12-01`, `## 0.1.0 - 2026-12-01`; the tag-to-commit link is the `git ls-remote` check above)
- The merge releases `0.4.0` → check: rehearsal in a scratch clone with a local bare `origin` carrying the four tags and a `gh` stub on `PATH`: `ruby tools/semver/bin/release` produces tag `0.4.0`, tag `0` on it, `VERSION = "0.4.0"`, both lockfile lines `0.4.0`, a `## 0.4.0` section, `changelog.d/release-on-merge.md` deleted, and `gh release create` calls for `0.1.0`–`0.4.0`
- This branch passes its own check → check: `ruby tools/semver/bin/surface --base origin/main --head HEAD` exits 0
- Gem ships nothing from `tools/semver/` or `changelog.d/` → `test/gemspec_test.rb` `test_gem_does_not_ship_the_maintainer_tooling` (existing) and `test_gem_does_not_ship_changelog_fragments` (regression guard)
- The check command fails and passes end to end → `test/tools/semver/surface_cli_test.rb` `test_added_cop_with_patch_exits_one_and_names_the_rule`, `test_added_cop_with_minor_exits_zero`, `test_deleted_pending_fragment_exits_one`
- The fixture tests leave a real commit alone → check: commit once from the worktree with the lefthook pre-commit hook active; `git show --stat HEAD` lists only the intended files
- `VersionAdded` matches the retro versions → `test/tools/semver/changelog_file_test.rb` `test_version_added_matches_the_release_that_added_each_cop`
- AGENTS.md names the fragment path, levels and hands-off files → `test/tools/semver/agent_rules_test.rb` `test_agents_md_names_fragment_folder_and_level_rules`
- README pins a tag → `test/tools/semver/agent_rules_test.rb` `test_readme_install_snippet_pins_a_tag`
- Invariant: stamped files and tag agree, enforced by `Stamp.apply` and `Repository#publish` → `test/tools/semver/stamp_test.rb` `test_apply_writes_both_lockfile_lines`, `test_readme_pin_names_the_release`, `release_flow_test.rb` above
- Invariant: release in plain Ruby, enforced by the loader requiring only the standard library → `test/tools/semver/release_test.rb` `test_release_builds_in_plain_ruby_without_active_support`, whose child Ruby runs with `--disable-gems` and without `RUBYOPT`, `BUNDLE_GEMFILE` and `BUNDLE_BIN_PATH`

Per changed file, the unit tests expected (appkit's names where ported, all of appkit's tests for byte-copy files):

- `tools/semver/level.rb`: `level_test.rb` — appkit's three tests.
- `tools/semver/version.rb`: `version_test.rb` — appkit's six, plus `test_bump_major_on_zero_major_gives_one_zero_zero`.
- `tools/semver/fragment.rb`: `fragment_test.rb` — appkit's fifteen.
- `tools/semver/findings.rb`: `findings_test.rb` — appkit's four.
- `tools/semver/repository.rb`: `repository_test.rb` — appkit's fourteen, plus `test_publish_pushes_main_and_the_tag_atomically_then_the_major_tag`.
- `tools/semver/release.rb`: `release_test.rb`, `remote_test.rb` — appkit's ten and ten.
- `tools/semver/rule.rb`: `rule_test.rb` — rewritten on a test-local `Rule` with a lambda parser: added, removed and changed facts; a nil level is not detected; match follows the glob; a callable level sees the fact value; an `unparsed:` key is major.
- `tools/semver/surface_change.rb`: `surface_change_test.rb` — `added_paths` and `snapshot_reads_paths` ported; rename is remove plus add, changes on `main` after the fork are ignored, an overridden rule line shows the reason, and a failing verdict names the file and level, all rebuilt on `config/default.yml` and `data/mruby_methods.yml`; plus the rule tests named above.
- `tools/semver/check.rb`: `check_test.rb` — appkit's twelve, rebuilt on a cop change, plus the two named above.
- `tools/semver/stamp.rb`: `stamp_test.rb` — `test_version_line_keeps_its_rbs_comment`, `test_apply_writes_both_lockfile_lines`, `test_next_placeholder_becomes_the_release_major_minor`, `test_readme_pin_names_the_release`, `test_apply_prepends_the_changelog_section_and_deletes_fragments`.
- `tools/semver/parsers.rb`: `parsers_test.rb` — `cops` lists top-level keys; `cop_options` skips Description, Reference, VersionAdded, VersionChanged; `cop_options` reads nested values such as `DefinitionPaths`; `engine_builds` ignores the engine label and cruby list; `required_ruby_version`; invalid YAML gives an `unparsed:` fact.
- `.github/workflows/*.yml`: `workflows_test.rb` — appkit's four, plus `test_check_workflow_drops_the_checkout_credentials_before_it_runs_pull_request_code`.
- `tools/semver/bin/surface`: `surface_cli_test.rb` — the three tests named above.
- `CHANGELOG.md`, `config/default.yml`: `changelog_file_test.rb` — `test_changelog_has_the_retro_sections_newest_first`, `test_version_added_matches_the_release_that_added_each_cop`.
- `AGENTS.md`, `README.md`: `agent_rules_test.rb` — the two tests named above.

Test setup: `GitFixture` (a tmp repo with a bare `origin`, signing off locally) and `FakeRunner` (real git, faked `gh`), ported from appkit to plain Minitest, with the git hook environment cleared at load; `write_stamped_files` builds the five stamped files. No network, no real `gh`.

---
Domain skills applied: software-design, glossary, diagrams, ruby-style, dependencies.

## Critique

### Round 1 (Claude, opus, plan mode)

- The GitFixture tests run inside the lefthook pre-commit hook, where git's hook environment (`GIT_INDEX_FILE`) points at the real index, so fixture git calls can leak into the real commit → fixed (the helper clears `GIT_DIR`, `GIT_INDEX_FILE`, `GIT_WORK_TREE`, `GIT_PREFIX` and `GIT_OBJECT_DIRECTORY` at load; a Proof check commits once with the hook active)
- The global git config signs commits and tags through a 1Password prompt, so the retro tags and the rehearsal stall, and annotated tags break the `ls-remote` commit check → fixed (lightweight unsigned retro tags with `git -c tag.gpgsign=false tag`; the rehearsal clone turns signing off locally; the Proof check peels with `git rev-list -n1`)
- "An appkit test copies over with one change, the superclass" is false: paths are one level deeper, the version path differs, and every releasing fixture needs the four stamped files → fixed (Design decisions list the named adaptations per test)
- appkit's rule and surface tests are not generic: they use `importmap_pins`, the `config` and `routes` rules, `config/routes.rb` and rbs fixtures → fixed (rewritten on a lambda-parser `Rule` and on this repository's files; a callable-level test kept)
- The check side has no integration test; nothing runs `bin/surface` and its exit status → fixed (`surface_cli_test.rb` with three end-to-end cases)
- `test_changelog_has_a_section_per_merged_tag` passes vacuously in CI, where the checkout has no tags → fixed (static retro headings; the tag link stays with the `ls-remote` check)
- `VersionAdded: "0.1"` on the cops of PR #3 and #4 contradicts the retro changelog → fixed (`"0.2"` and `"0.3"` in this change, with a criterion and a test; out of scope reworded to behaviour and option defaults)
- The new gemspec test duplicates the existing `tools/` test and cannot fail → fixed (one `changelog.d/` assertion, labelled a regression guard)
- ActiveSupport is in `Gemfile.lock` transitively and `RUBYOPT` carries Bundler into the child Ruby, so the plain-Ruby test proves nothing → fixed (the child runs with `--disable-gems` and without the Bundler variables; the constraint says "not a direct dependency")
- The decision says "no special case to test" while the Proof adds a test for major on `0.y.z` → fixed (the decision now says "no special-case code"; the test stays for its criterion)
- `Data.define` is justified by the gem's Ruby floor, but `tools/semver` is not in the gem → fixed (the reason is now CI's Rubies and the runner's `.ruby-version`)
- Aliasing `assert_not*` to `refute*` adds a second assertion style for little gain → fixed (ported tests use `refute*`; no aliases)
