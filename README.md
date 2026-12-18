# rubocop-dragonruby

A RuboCop plugin that finds Ruby which DragonRuby's runtime does not support, before the game crashes at startup.

DragonRuby runs its own mRuby-based runtime, never the host CRuby. Code that passes CRuby tests and RuboCop can still crash the engine. Only constructs that crash or misbehave in the engine belong here; there are no style cops.

## Install

The gem is not on RubyGems yet. Install it from GitHub and pin a release tag. Each merge to `main` cuts a release; take the newest `X.Y.Z` from the GitHub Releases page, and read [CHANGELOG.md](CHANGELOG.md) before you update.

1. Add the gem to the development group of your `Gemfile`:

   ```ruby
   group :development do
     gem "rubocop-dragonruby", github: "eirvandelden/rubocop-dragonruby", tag: "0.4.0", require: false
   end
   ```

2. Run `bundle install`.
3. Enable the plugin in `.rubocop.yml`:

   ```yaml
   plugins:
     - rubocop-dragonruby

   AllCops:
     TargetRubyVersion: 3.0
   ```

4. Run `bundle exec rubocop`. Add `-a` to apply the safe autocorrects.

Set `TargetRubyVersion: 3.0`, the Ruby language level DragonRuby documents. The plugin ships no `TargetRubyVersion` and runs on host Ruby 3.4 or later whatever the engine runs.

## Cops

Every cop has a doc that names its engine evidence.

- [DragonRuby/PrivateClassMethod](docs/cops/dragonruby/private_class_method.md): `private_class_method` is missing in the engine. Autocorrects to `class << self` with `private`.
- [DragonRuby/PublicClassMethod](docs/cops/dragonruby/public_class_method.md): `public_class_method` is missing in the engine. Autocorrects to `class << self` with `public`.
- [DragonRuby/MrubyMethods](docs/cops/dragonruby/mruby_methods.md): reports a call to a core method that CRuby has and the engine's mRuby lacks, such as `Time#strftime` or `String#scan`. Report only. Pending: enable it with `NewCops: enable` or `DragonRuby/MrubyMethods: Enabled: true`.
- [DragonRuby/NoRegexp](docs/cops/dragonruby/no_regexp.md): the engine has no `Regexp` and no `MatchData`; reports each regexp literal and each reference to either constant. Report only. Pending: enable it with `NewCops: enable` or `DragonRuby/NoRegexp: Enabled: true`.

`DragonRuby/MrubyMethods` skips a call whose receiver or first argument is a regexp literal, because `DragonRuby/NoRegexp` reports the literal. With only `DragonRuby/MrubyMethods` enabled, `"a".scan(/a/)` gets no report. `DragonRuby/NoRegexp` inspects every file: exclude CRuby-only files such as tests.

The engine does not enforce privacy. The rewrite fixes the crash only.

### DragonRuby/MrubyMethods options

```yaml
DragonRuby/MrubyMethods:
  Enabled: true
  EngineVersion: "7.25"
  DefinitionPaths:
    - mygame/app/**/*.rb
    - mygame/lib/**/*.rb
```

- `EngineVersion`: the DragonRuby build your game runs on, `"6.53"` or `"7.25"` (default). Quote it. An unknown value stops RuboCop with an error that names the shipped builds.
- `DefinitionPaths`: globs, relative to the directory of `.rubocop.yml`. A method name that these files or the linted file define is never reported.

The cop matches method names only, never receivers. It can report a method of your own object that sits outside `DefinitionPaths`, and a state attribute such as `args.state.phase`, which the engine answers through `method_missing`. Rename such an attribute, or disable the cop for that line. The cop misses calls by symbol such as `send(:strftime)`. The doc lists the limits.

The method lists come from a probe game run on each engine build, minus the names CRuby 3.4 and 4.0 have. They are in `data/mruby_methods.yml`.

## Credit

`DragonRuby/MrubyMethods` and `DragonRuby/NoRegexp` port [MatheusRich's gist](https://gist.github.com/MatheusRich/8a128f44f8c35e31307131e3ea965660) (the probe game, the method list, the regexp handler and the cops), with the author's permission.

## Development

See `AGENTS.md`. Run `bundle exec rake` for the tests and RuboCop.
