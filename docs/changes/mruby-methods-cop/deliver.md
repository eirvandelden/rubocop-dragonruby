# Delivery account: mruby-methods-cop

Plan: `docs/changes/mruby-methods-cop/plan.md`, accepted 2026-12-02, `Delivery: autonomous`, `Codex review: no`. Plan critique: one Codex round, four findings, all fixed before acceptance.

## Behaviour delivered

- New cop `DragonRuby/MrubyMethods`, `Enabled: pending`, report only. It reports a call or safe-navigation call whose method name the configured engine build lacks, for example `Time.now.strftime("%Y")` gives "DragonRuby 7.25's runtime has no `strftime`".
- It skips a name the project defines (`def`, `def self.`, `attr_*`, `alias_method`, `alias`, literal `define_method`) in the linted file or in a `DefinitionPaths` file (default `mygame/app/**/*.rb`, `mygame/lib/**/*.rb`), and it skips `private_class_method` and `public_class_method`, which their own cops report.
- `EngineVersion` (default `"7.25"`) picks the build. An unknown build stops RuboCop before inspection with a message naming 6.53 and 7.25, exit 2.
- The definition snapshot follows saved files, also in an editor server (`rubocop --lsp`), and RuboCop's result cache follows the definition files through `external_dependency_checksum`. A matching path that is not a readable regular file defines nothing.
- `data/mruby_methods.yml` ships one missing-method list per build: 6.53 (7 Apr 2026, git `24ca6faf`) and 7.25 (25 Oct 2026, git `3b429fe1`), each computed against CRuby 3.4.11 and 4.0.10, 163 names each. The two lists are equal today.
- Maintainer tooling under `tools/` (not shipped): the probe game, the CRuby name script and `tools/generate_mruby_methods`.
- Docs: `docs/cops/dragonruby/mruby_methods.md` with engine evidence for both builds, README, AGENTS.md, a new GLOSSARY.md. Credit to MatheusRich in the README, the cop doc and a co-author trailer on every commit of the port.

## Evidence

- Generator on both real engines with Ruby 3.4.11 and 4.0.10, rerun after the review fixes into a scratch file: byte-identical to the shipped `data/mruby_methods.yml`; probe output removed.
- Engine error text, six runs (`./dragonruby <game> --test <file>` on 6.53 and 7.25): `:strftime method missing on ~Time~.`, `:scan method missing on ~String~.`, `:public_send method missing on ~String~.`. Recorded during implement; not rerun after the review fixes, which changed no code the engine runs.
- Real game: triple-triad `mygame/app` with `EngineVersion: "6.53"`, 20 files, 0 reports, exit 0; a sanity file with `strftime` reports once. triple-triad unchanged.
- Editor server: one `RuboCop::LSP::Runtime` gives 1 report, 0 after adding `def strftime` in `mygame/app/time_ext.rb`, 1 after deleting it.

## Checks

- Tests: `bundle exec rake test`, 145 runs, 379 assertions, 0 failures.
- Lint: `bundle exec rubocop`, 40 files, no offenses.
- Audit: `bundle exec bundler-audit check --update`, no vulnerabilities.
- Build: the gem contains `data/mruby_methods.yml` and no `tools/`.

## Review

Claude reviewer only, three rounds.

- Round 1: 2 Important (stale snapshot in editor servers; an unreadable definition path aborted the run) and 4 nits. All fixed, each Important with a failing regression test first.
- Round 2: 3 nits (state-attribute false reports undocumented; redefinition warnings in a test; builds sorted as text). All fixed.
- Round 3: no findings.

## Limitations

- Name-only matching: a game object's own method outside `DefinitionPaths` is reported, and calls by symbol are missed.
- DragonRuby state attributes whose names are on the list, such as `args.state.phase`, are reported although the engine answers them through `method_missing`. The doc and README give the workaround.
- The generator runs only on a maintainer machine with the engines; CI never runs it.
