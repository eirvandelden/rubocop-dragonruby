# Delivery account: release-on-merge

Plan: `docs/changes/release-on-merge/plan.md`, accepted 2026-12-18, `Delivery: autonomous`, `Codex: no`. Plan critique: one fresh-Claude round, twelve findings, all fixed before acceptance.

## Behaviour delivered

- Each merge to `main` cuts a semver release `X.Y.Z` with no `v` prefix. `.github/workflows/release.yml` runs `tools/semver/bin/release`: it stamps `lib/rubocop/dragonruby/version.rb`, both `rubocop-dragonruby (X.Y.Z)` lines in `Gemfile.lock`, the `tag:` pin of the README install snippet, `VersionAdded: "<<next>>"` in `config/default.yml` and `CHANGELOG.md`. It deletes the `changelog.d/` fragments, commits `Release X.Y.Z` and pushes it with the tag in one atomic push. Then it moves the major tag and creates a GitHub Release with the changelog section as notes.
- A pull request declares its level in `changelog.d/<branch-slug>.md`. `.github/workflows/changelog-check.yml` runs `tools/semver/bin/surface` and fails the pull request when its diff needs a higher level. The surface rules cover cops, cop options, engine builds, gemspec runtime dependencies and `required_ruby_version`.
- The release tooling is a copy of appkit's `script/semver/` in `tools/semver/`. Only `stamp.rb`, `rules.rb`, `parsers.rb`, `findings.rb` (`&block`) and the usage line of `bin/surface` differ. It is not in the gem.
- History: retro tags `0.1.0` (`ab0f51d`), `0.1.1` (`e0c5654`), `0.2.0` (`de130d7`) and `0.3.0` (`f8b9812`) are on `origin`, and `CHANGELOG.md` has a section for each. `VersionAdded` is `"0.2"` for `DragonRuby/MrubyMethods` and `"0.3"` for `DragonRuby/NoRegexp`. This merge releases `0.4.0` (fragment `level: minor`).
- Docs: `AGENTS.md` "Releases and versions" (fragments, levels, overrides, Dependabot, branch protection); the README install snippet pins a tag and links `CHANGELOG.md`; nine new terms in `GLOSSARY.md`.

## Evidence

- Release rehearsal at `3ad588e`, in a scratch clone with a local bare `origin` that holds the four retro tags and a `gh` stub: merging this branch and running `ruby tools/semver/bin/release` gave the commit `Release 0.4.0`, which touches `CHANGELOG.md`, `Gemfile.lock`, `README.md`, `version.rb` and the deleted fragment. Tags `0.4.0` and `0` are on it. `VERSION`, both lockfile lines and the README pin say `0.4.0`, and `CHANGELOG.md` starts with `## 0.4.0`. It called `gh release create` for `0.1.0` to `0.4.0`. A second run on the same commit left every ref on `origin` unchanged.
- This branch's own check: `ruby tools/semver/bin/surface --base origin/main --head HEAD` gives declared level minor, exit 0.
- Retro tags: `git ls-remote --tags origin` and `git rev-list -n1` give the four commits above.
- Gem contents: `Gem::Specification.load` lists 19 files, none under `tools/` or `changelog.d/`.

## Checks

- Tests: `bundle exec rake test`, 303 runs, 733 assertions, 0 failures.
- Lint: `bundle exec rubocop`, 80 files, no offenses.
- Audit: `bundle exec bundler-audit check --update`, no vulnerabilities.

## Review

Claude reviewer only, four rounds.

- Round 1: 1 Important and 5 nits, all fixed. The acceptance test now asserts every stamped file, the release notes and the major tag. The parsers read a cop or engine build with no body as empty instead of crashing. `load_yaml` is private. The override example in `AGENTS.md` is a widened gemspec constraint, not a cop rename. The release now stamps the README pin. `changelog-check.yml` drops its checkout credentials.
- Round 2: 1 nit, fixed: the plan now records the README pin stamp.
- Round 3: 1 nit, fixed: the last "four files" count in the plan.
- Round 4: no findings.

## Limitations

- GitHub Actions itself, the real `gh` CLI and the `GITHUB_TOKEN` push to `main` are proved only by the first real merge. The rehearsal used a local bare `origin` and a `gh` stub.
- The README pin stamp was added in review round 1, beyond the accepted plan's list of stamped files. The plan records it.
- The retro tags `0.1.1`, `0.2.0` and `0.3.0` check out a `version.rb` that says `0.1.0`. The first stamped version is `0.4.0`.
- A branch protection rule on `main` would need a bypass for `github-actions[bot]`. `main` has none today.

## Incident

Two plan panes ran on this slug: `t29m`, started by the coordinator, and `t29p`, whose origin is unknown. Etienne stopped `t29m` and kept the plan of `t29p`. The implement pane's report file stayed empty, so the coordinator verified its commits directly. A commit of the plan first failed on an unreachable 1Password SSH agent and succeeded on retry. Signing was never turned off.
