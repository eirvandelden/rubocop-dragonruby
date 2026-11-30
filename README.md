# rubocop-dragonruby

A RuboCop plugin that finds Ruby which DragonRuby's runtime does not support, before the game crashes at startup.

DragonRuby runs its own mRuby-based runtime, never the host CRuby. Code that passes CRuby tests and RuboCop can still crash the engine. Only constructs that crash or misbehave in the engine belong here; there are no style cops.

## Install

Add the gem to the development group of your `Gemfile`, then enable the plugin in `.rubocop.yml`:

```yaml
plugins:
  - rubocop-dragonruby

AllCops:
  TargetRubyVersion: 3.0
```

Set `TargetRubyVersion: 3.0`, the Ruby language level DragonRuby documents. The plugin ships no `TargetRubyVersion` and runs on host Ruby 3.4 or later whatever the engine runs.

## Cops

Every cop has a doc that names its engine evidence.

- [DragonRuby/PrivateClassMethod](docs/cops/dragonruby/private_class_method.md): `private_class_method` is missing in the engine. Autocorrects to `class << self` with `private`.
- [DragonRuby/PublicClassMethod](docs/cops/dragonruby/public_class_method.md): `public_class_method` is missing in the engine. Autocorrects to `class << self` with `public`.

The engine does not enforce privacy. The rewrite fixes the crash only.

## Development

See `AGENTS.md`. Run `bundle exec rake` for the tests and RuboCop.
