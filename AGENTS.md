# rubocop-dragonruby

## What this is

A RuboCop plugin gem for developers of DragonRuby games. DragonRuby runs its own mRuby runtime, never host CRuby, so code that passes CRuby tests and RuboCop can still crash the engine at startup. The cops find such constructs statically and rewrite them when the replacement is certain. First user: `eirvandelden/triple-triad`.

## Domain

- **Engine evidence**: a recorded fact that the engine fails on a construct: exact error text, project, engine build and workaround. Every cop has it in `docs/cops/dragonruby/<cop>.md`; a test fails without it.
- **Correctable call**: a receiverless `private_class_method` or `public_class_method` call directly in a class or module body, on its own line, with no comment inside the call, and with only symbol or plain string literal arguments. Only a correctable call is rewritten into a `class << self` block. Any other call is reported and left alone.
- Terms of the `DragonRuby/MrubyMethods` cop (**Engine build**, **Missing-method list**, **Probe**, **Project definition**, **Definition paths**) are in `GLOSSARY.md`.
- The engine does not enforce privacy. The rewrite fixes the crash only, and the message and docs say so.
- Only crashes or misbehaviour in the engine belong here. No style cops.

## Commands

- `bi`: install gems.
- `bundle exec rake test`: the tests. `bundle exec rake`: tests and RuboCop.
- `bundle exec rake rbs:inline`: generate the ignored `sig/` from the `#:` comments. Nothing checks it; Steep is declined.
- `bundle exec bundler-audit check --update`: audit gems.
- `tools/generate_mruby_methods --build <version> --engine <path to dragonruby> --ruby <ruby 3.4> --ruby <ruby 4.0>`: regenerate one build's list in `data/mruby_methods.yml` after a new engine release. It runs the engine on `tools/mruby_probe` and each host Ruby with `--disable-gems`. Run it on a maintainer machine only.
- `(cd "$(dirname <path to dragonruby>)" && ./dragonruby <repo>/tools/regexp_probe)`: run the regexp probe on one engine build. It writes `tools/regexp_probe/results.txt` with one line per case: every regexp case `RAISED NameError`, every control `OK`. Read it, then remove `results.txt`, `logs` and `errors` from the probe folder. Run it on a maintainer machine only.
- `ruby tools/semver/bin/surface --base origin/main --head HEAD`: run the PR changelog check on this branch. It exits 1 when the declared level is below the floor the diff sets.

## Releases and versions

Each merge to `main` cuts a semver release `X.Y.Z` with no `v` prefix: it stamps `lib/rubocop/dragonruby/version.rb`, both `rubocop-dragonruby (X.Y.Z)` lines in `Gemfile.lock`, the `tag:` pin of the README install snippet and `CHANGELOG.md`, tags the commit, moves the major tag and creates a GitHub Release. Never edit `lib/rubocop/dragonruby/version.rb` or `CHANGELOG.md` by hand, and never tag by hand.

Write one fragment per pull request: `changelog.d/<branch-slug>.md`. It starts with front matter that holds `level:`, then the sections `### Added`, `### Changed`, `### Fixed` and `### Upgrading`. A pull request without a fragment releases a patch, with the commit subjects as notes.

- `level: patch`: a fix, a doc or a change to a cop's `Description`.
- `level: minor`: a new cop, a new cop option, a new engine build, or a changed missing-method list of an existing build.
- `level: major`: a removed cop, option or engine build, a changed cop default (`Enabled`, `EngineVersion` or any option), a changed `required_ruby_version`, or an added or changed gemspec runtime dependency. A consumer's lint run can gain an offense, so it is breaking.

The `Changelog check` workflow fails a pull request whose diff sets a floor above its declared level. The rule ids are `cops`, `cop_options`, `engine_builds`, `gemspec` and `ruby`. To silence a rule, add `overrides:` to the fragment with the rule id and a reason, for example `overrides:` then `  gemspec: the constraint only widens the range`. A rename of a cop or an option is never such a case: a consumer's `.rubocop.yml` names the old one. An override without a reason, or with an unknown id, fails the check.

- Use `"<<next>>"` as `VersionAdded` for a new cop. The release replaces it with the release's `major.minor`.
- The surface rules read config, never behaviour. Judge a change of a cop's behaviour with the same config by hand.
- A Dependabot pull request that changes a gemspec runtime constraint fails the check. Add a fragment with `level: major`, or an `overrides:` entry with a reason, to its branch.
- A branch protection rule on `main` needs a bypass for `github-actions[bot]`, or the release run fails and publishes nothing.

## Gotchas

- The plugin analyses at Ruby 3.0 level, set by the consumer's `TargetRubyVersion`. The plugin ships none. Tests pass 3.0 to the parser through `test/support/cop_runner.rb`.
- The tests never run the DragonRuby engine. Only the generator and the engine evidence do.
- `tools/` is maintainer tooling and is not in the gem. Only `data/mruby_methods.yml` ships.
- The two class-method cops share a shape and duplicate their private helpers on purpose. `DragonRuby/MrubyMethods` shares none of those helpers. Extract a mixin at the first change to a shared helper.
- The probe files under `tools/` load on mruby and CRuby: they use only what both have, no `private_class_method`, and no regexp literal or `Regexp`/`MatchData` reference outside a lambda body.
- Never name a cop helper `correctable?`: it clashes with `RuboCop::Cop::Base`.
- `tools/semver/` runs on CRuby only, with the standard library. It is byte-copied from appkit's `script/semver/`: take a fix from there as a file, and keep the named adaptations (`findings.rb` `&block`, `bin/surface` usage path, `stamp.rb`, `rules.rb`, `parsers.rb`).
