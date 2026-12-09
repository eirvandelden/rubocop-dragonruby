# DragonRuby/NoRegexp

Reports each regexp literal and each reference to the top-level `Regexp` or `MatchData` constant. DragonRuby's mRuby runtime has no `Regexp` and no `MatchData`, so the engine raises `NameError` when it runs such code. At a file's top level or in a class body the file fails to load. The game's CRuby tests and RuboCop stay green. The cop is `Enabled: pending`: turn it on with `NewCops: enable` or `DragonRuby/NoRegexp: Enabled: true`.

## Evidence

- Error text: `uninitialized constant Regexp`, `uninitialized constant MatchData` (the same text on both builds; inside a module the engine prefixes the lexical scope, for example `uninitialized constant RegexpCases::Regexp`)
- Project: the regexp probe in this repository (`tools/regexp_probe`); triple-triad (`eirvandelden/triple-triad`) is the first user and has no regexp in `mygame/`
- Engine build: 6.53 (7 Apr 2026, git `24ca6faf`) and 7.25 (25 Oct 2026, git `3b429fe1`)

The regexp probe ran once on each build on 9 Dec 2026 with `./dragonruby <repo>/tools/regexp_probe` from the engine's folder. On both builds every one of its 16 regexp cases raised `NameError` and every one of its 7 control cases, the workaround methods with a string pattern, returned its CRuby value:

| Construct | Result on 6.53 and 7.25 |
| --- | --- |
| `/a/`, `%r{a}`, `/#{x}/` | `NameError: uninitialized constant Regexp` |
| `Regexp`, `::Regexp`, `Regexp.new("a")`, `Regexp::IGNORECASE` | `NameError: uninitialized constant Regexp` |
| `defined?(Regexp)` | `NameError: uninitialized constant Regexp` (CRuby answers `nil`) |
| `MatchData` | `NameError: uninitialized constant MatchData` |
| `"a" =~ /a/`, `gsub`, `sub`, `split`, `index`, `[]` and `case … when` with a literal | `NameError: uninitialized constant Regexp` (the literal fails first) |
| `"a".gsub("a", "bb")`, `"a".sub("a", "bb")` (controls) | `"bb"` |
| `"abc".include?("b")`, `start_with?("a")`, `end_with?("c")` (controls) | `true` |
| `"abc".index("b")`, `"a,b".split(",")` (controls) | `1`, `["a", "b"]` |

The probe does not cover four facts, which a scratch run on 8 Dec 2026 recorded on both builds:

- `x = /a/` at a file's top level, not rescued: `* ERROR: Exception while requiring tests/unrescued_literal.rb.`, then `uninitialized constant Regexp`, backtrace `tests/unrescued_literal.rb:1`.
- A literal inside a method that is never called: the file loads.
- `Object.const_defined?(:Regexp)` is `false`.
- `$~` and `$1` are `nil` without an error, so the cop ignores them.

Maintainers reproduce the probe run, and recheck a new engine build, with the command in `AGENTS.md`.

## Workaround

Use String methods with a string pattern: `include?`, `start_with?`, `end_with?`, `index`, `split`, `sub` and `gsub`. The regexp probe runs each of them with a string pattern on both builds.

```ruby
name.start_with?("DR")
name.split(",")
```

## Autocorrect

None: report only. A string pattern differs from a regexp in escapes and replacement backreferences, so no rewrite is certain.

## Examples

```ruby
# bad
name.match?(/\A\d+\z/)
Regexp.new(pattern)
class Pattern < Regexp; end

# good
name.start_with?("DR")
name.split(",")
```

## Limitations

- The cop inspects every file. A CRuby-only file such as a test under `tests/` can use a regexp: exclude it in `.rubocop.yml`.
- `DragonRuby/MrubyMethods` skips a call whose receiver or first argument is a regexp literal, because this cop reports the literal. The skip assumes this cop is on: with only `DragonRuby/MrubyMethods` enabled, `"a".scan(/a/)` gets no report.
- A regexp held in a variable, a parenthesised literal `(/a/).match(s)` and a literal as second argument are still reported by `DragonRuby/MrubyMethods` by name.
- A game that brings its own `Regexp`, for example through a C extension, should disable the cop.
- A later engine build may add `Regexp`. Rerun the regexp probe on a new build.

## Credit

Ported from MatheusRich's gist https://gist.github.com/MatheusRich/8a128f44f8c35e31307131e3ea965660 (its `on_regexp` handler), with the author's permission.
