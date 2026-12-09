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

## Gotchas

- The plugin analyses at Ruby 3.0 level, set by the consumer's `TargetRubyVersion`. The plugin ships none. Tests pass 3.0 to the parser through `test/support/cop_runner.rb`.
- The tests never run the DragonRuby engine. Only the generator and the engine evidence do.
- `tools/` is maintainer tooling and is not in the gem. Only `data/mruby_methods.yml` ships.
- The two class-method cops share a shape and duplicate their private helpers on purpose. `DragonRuby/MrubyMethods` shares none of those helpers. Extract a mixin at the first change to a shared helper.
- The probe files under `tools/` load on mruby and CRuby: they use only what both have, no `private_class_method`, and no regexp literal or `Regexp`/`MatchData` reference outside a lambda body.
- Never name a cop helper `correctable?`: it clashes with `RuboCop::Cop::Base`.
