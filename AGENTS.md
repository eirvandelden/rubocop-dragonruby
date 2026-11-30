# rubocop-dragonruby

## What this is

A RuboCop plugin gem for developers of DragonRuby games. DragonRuby runs its own mRuby runtime, never host CRuby, so code that passes CRuby tests and RuboCop can still crash the engine at startup. The cops find such constructs statically and rewrite them when the replacement is certain. First user: `eirvandelden/triple-triad`.

## Domain

- **Engine evidence**: a recorded fact that the engine fails on a construct: exact error text, project, engine build and workaround. Every cop has it in `docs/cops/dragonruby/<cop>.md`; a test fails without it.
- **Correctable call**: a receiverless `private_class_method` or `public_class_method` call directly in a class or module body, on its own line, with no comment inside the call, and with only symbol or plain string literal arguments. Only a correctable call is rewritten into a `class << self` block. Any other call is reported and left alone.
- The engine does not enforce privacy. The rewrite fixes the crash only, and the message and docs say so.
- Only crashes or misbehaviour in the engine belong here. No style cops.

## Commands

- `bi`: install gems.
- `bundle exec rake test`: the tests. `bundle exec rake`: tests and RuboCop.
- `bundle exec rake rbs:inline`: generate the ignored `sig/` from the `#:` comments. Nothing checks it; Steep is declined.
- `bundle exec bundler-audit check --update`: audit gems.

## Gotchas

- The plugin analyses at Ruby 3.0 level, set by the consumer's `TargetRubyVersion`. The plugin ships none. Tests pass 3.0 to the parser through `test/support/cop_runner.rb`.
- The tests never run the DragonRuby engine.
- Both cops share a shape and duplicate their private helpers on purpose. Extract a mixin at the third cop or at the first change to a helper.
- Never name a cop helper `correctable?`: it clashes with `RuboCop::Cop::Base`.
