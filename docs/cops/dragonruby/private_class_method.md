# DragonRuby/PrivateClassMethod

Reports every `private_class_method` call. DragonRuby's mRuby runtime has no `Module#private_class_method`, so the engine stops at startup while CRuby and its test suite stay green.

## Evidence

- Error text: `:private_class_method method missing on ~Class~.`
- Project: triple-triad (`eirvandelden/triple-triad`)
- Engine build: 7 Apr 2026 (git `24ca6faf`), probed on 30 Nov 2026 with `./dragonruby mygame --test <file>`
- Probe: `private_class_method :e` raises the error above. `class << self` with `private :a` loads and runs.

The same probe shows `private_constant :X` raises `:private_constant method missing on ~Class~.`. No cop covers it yet.

The engine does not enforce privacy: a public call to a method made private still succeeds. The engine accepts `private` but does not enforce privacy, so the rewrite fixes the crash only. Do not rely on it to hide a method.

## Workaround

Use `class << self` with `private`:

```ruby
class Loader
  class << self
    private :read_json
  end
end
```

## Autocorrect

`rubocop -a` rewrites a correctable call in place: `private_class_method :a, :b` becomes `class << self`, `private :a, :b`, `end` at the call's indentation. No `def` moves.

A call is correctable when it is receiverless, sits directly in a class or module body, starts its line, has no comment inside the call (a trailing comment after the call is kept), and has only symbol or plain string literal arguments. Any other call is reported and left unchanged: an explicit or safe-navigation receiver, an inline `def`, a splat, a variable, an array, no arguments, a call inside `class << self`, `Class.new do`, a method, a conditional or an explicit `begin`, a call after `;`, a heredoc or interpolated argument, a comment inside the call, and a call used as a value.

## Examples

```ruby
# bad
class Loader
  private_class_method :read_json
end

# good
class Loader
  class << self
    private :read_json
  end
end
```
