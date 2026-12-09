# DragonRuby/MrubyMethods

Reports a call whose method name the configured DragonRuby engine build lacks, unless the project defines that name itself. DragonRuby runs the game on its own mRuby runtime. A core method that CRuby has and mRuby lacks passes the game's CRuby tests and RuboCop, then stops the engine when the call runs. The cop is `Enabled: pending`: turn it on with `NewCops: enable` or `DragonRuby/MrubyMethods: Enabled: true`.

## Evidence

- Error text: `:strftime method missing on ~Time~.`, `:scan method missing on ~String~.`, `:public_send method missing on ~String~.` (the same text on both builds)
- Project: triple-triad (`eirvandelden/triple-triad`)
- Engine build: 6.53 (7 Apr 2026, git `24ca6faf`) and 7.25 (25 Oct 2026, git `3b429fe1`)

Each sample call ran on each build on 2 Dec 2026 as a test file with `./dragonruby <game> --test <file>`: `Time.now.strftime("%Y")`, `"a".scan("a")` and `"a".public_send(:upcase)`. Every run failed with the error text above. The other names on the lists rest on the probe, not on a run of their own.

| Engine build | Probe run | Names the probe's classes have | Missing-method list |
| --- | --- | --- | --- |
| 6.53 | 2 Dec 2026, git `24ca6faf` | 978 | 163 names |
| 7.25 | 2 Dec 2026, git `3b429fe1` | 985 | 163 names |

The missing-method list of a build is the union of the names that the probe's 23 core classes have on CRuby 3.4.11 and 4.0.10, minus the names the engine has, without `__` names. The two lists are equal today: no name is missing on only one build. `EngineVersion` still selects the build, so a later engine that differs works without a code change.

The data is in `data/mruby_methods.yml`. Maintainers regenerate one build with `tools/generate_mruby_methods`; see `AGENTS.md`.

## Workaround

Write the call another way, or define the method in the game:

```ruby
class Time
  def strftime(format)
    # your own implementation
  end
end
```

A name the project defines is never reported. The cop sees a definition in the linted file and in the files of `DefinitionPaths` (default `mygame/app/**/*.rb` and `mygame/lib/**/*.rb`, relative to the directory of `.rubocop.yml`): `def`, `def self.`, `attr_reader`, `attr_writer` (only the `name=` writer), `attr_accessor`, `alias_method`, `alias` and `define_method` with a literal name.

## Autocorrect

None: report only. No replacement is certain.

`private_class_method` and `public_class_method` are on the lists, and this cop skips them: `DragonRuby/PrivateClassMethod` and `DragonRuby/PublicClassMethod` own them and rewrite them.

A call whose receiver or first argument is a regexp literal, such as `"a".scan(/a/)` or `s =~ /a/`, is skipped too: the engine fails on the literal first, and `DragonRuby/NoRegexp` reports it. The skip assumes `DragonRuby/NoRegexp` is on. With only this cop enabled, `"a".scan(/a/)` gets no report. A regexp in a variable, a parenthesised literal and a literal as second argument are still reported by name.

## Options

- `EngineVersion` (default `"7.25"`): the engine build. Quote it. An unknown value stops RuboCop before it inspects any file and names the shipped builds, 6.53 and 7.25.
- `DefinitionPaths`: globs of the files whose definitions suppress a report.

## Examples

```ruby
# bad
Time.now.strftime("%Y")
"a".scan("a")

# good
[1, 2].map { |number| number + 1 }
```

## Limitations

The cop matches the method name only, never the receiver. It has two kinds of mistake:

- A false report: a game object with its own `scan` outside the definition paths is reported.
- A false report: a DragonRuby state attribute whose name is on the list, such as `args.state.phase ||= :title`. The engine answers it through the state object's `method_missing`, so the call works, but `phase` is on the list (CRuby's `Numeric#phase`). `match`, `display`, `encoding`, `magnitude` and `test` are on the list too. The game has no class in which to define such a name. Rename the attribute to a name that is not on the list, or disable the cop for that line with `# rubocop:disable DragonRuby/MrubyMethods`.
- A miss: a call by symbol (`send(:strftime)`, `method(:scan)`, `&:strftime`) is not reported.

## Credit

Ported from MatheusRich's gist https://gist.github.com/MatheusRich/8a128f44f8c35e31307131e3ea965660, with the author's permission.
