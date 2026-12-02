# Plan: DragonRuby/MrubyMethods cop

Author: Etienne van Delden. Status: accepted (2026-12-02). Type: feature. Delivery: autonomous. Codex review: no.

## Problem

A DragonRuby game can call a core method that CRuby has and the engine's mRuby runtime lacks, for example `Time#strftime` or `String#scan`. The game's tests run on CRuby and pass, and RuboCop stays green. The engine then stops the game when it reaches the call. Today nothing reports such a call before the engine runs it, and the set of missing methods differs per engine build (6.53 against 7.25).

## Proposed outcome

RuboCop reports each call whose method name the game's engine build lacks, unless the project defines that name itself. The game picks its engine build with one option. The gem ships a missing-method list per engine build as static data, labelled with the engine date, git commit and the CRuby versions it was computed against. Maintainers regenerate a list with a probe game and a generator script that live in the gem repository and do not ship.

## Affected users and systems

- DragonRuby game developers who use the plugin; first user `eirvandelden/triple-triad` (engine 6.53, host Ruby 3.4.13).
- The gem: a new cop, a data file, config, docs, the docs contract and the test runner.
- Gem maintainers: the probe and generator under `tools/`.
- Two local engines, run only by the generator and for engine evidence, never by the tests: 6.53 at `~/Developer/triple-triad/dragonruby` (7 Apr 2026, git `24ca6faf`) and 7.25 at `~/Downloads/dragonruby-gtk-macos(1)/dragonruby-macos/dragonruby` (25 Oct 2026, git `3b429fe1`).

## Source and credit

Port of MatheusRich's gist https://gist.github.com/MatheusRich/8a128f44f8c35e31307131e3ea965660 (README.md, mruby_methods.rb, mruby_methods.sh, mruby_probe_main.rb, mruby_methods.txt; recorded on DragonRuby 7.25). The gist has no licence file. Etienne has the author's permission to port it. Credit goes in the README, in `docs/cops/dragonruby/mruby_methods.md`, and as the trailer `Co-Authored-By: MatheusRich <MatheusRich@users.noreply.github.com>` on every commit of the port.

## Constraints

- Every cop has engine evidence in `docs/cops/dragonruby/<cop>.md`; the docs contract test fails without it.
- Only engine crashes or misbehaviour; no style cops.
- The plugin analyses at the consumer's `TargetRubyVersion` (3.0 for DragonRuby) and ships none. The gem runs on host Ruby 3.4 and 4.0 (CI matrix).
- The tests never run the DragonRuby engine.
- Ruby style: `#:` rbs-inline signatures on public methods, short methods, classes under ~100 lines, at most 4 parameters, no service objects, no `send` shortcuts, no helper named `correctable?`.
- No new gem dependency. No linter disable comments and no linter config edits.
- Approved permissions (playbook rules 8, 9, 11, 12, 13): none needed. The change runs the two local engines as programs only; they write probe output and logs inside their own folders and the probe folder.

## In scope

- Cop `DragonRuby/MrubyMethods`: reports a send or safe-navigation send whose method name is on the configured build's missing-method list, unless the project defines the name or a dedicated cop owns it. Report only.
- Options `EngineVersion` (default `"7.25"`) and `DefinitionPaths` (default `mygame/app/**/*.rb`, `mygame/lib/**/*.rb`); `Enabled: pending`.
- Static data `data/mruby_methods.yml` with builds `"6.53"` and `"7.25"`, shipped in the gem.
- Cache invalidation through `external_dependency_checksum`.
- Maintainer tooling under `tools/`: probe game, CRuby name script, generator, and their tests.
- Engine evidence for both builds in the cop doc; README, AGENTS.md and a new GLOSSARY.md.
- Per-cop docs contract table; `CopRunner` support for cop options and pending cops.

## Out of scope

- The Regexp cop (change 2, its own plan and evidence).
- Autocorrect.
- Receiver-aware matching or type inference; calls by symbol (`send(:strftime)`, `method(:x)`, `&:strftime`) are not reported.
- Extending the probe's core class list beyond the gist's 23 classes.
- RuboCop's project index (`UseProjectIndex`, rubydex).
- A cop for `private_constant` (it is on the lists, so MrubyMethods reports it).
- A gem version bump or release; publishing to RubyGems.
- Changes to triple-triad.
- Running the generator in CI.

## Acceptance criteria

- On the default build, `Time.now.strftime("%Y")` in a game file gets one offense on `strftime` that says DragonRuby 7.25's runtime has no `strftime`.
- `"a".scan(/a/)` and `obj&.scan(x)` each get one offense on `scan`.
- `[1, 2].map { _1 }` gets no offense: the engine has `map`.
- With `EngineVersion: "6.53"`, a name missing only in 6.53 is reported and a name missing only in 7.25 is not; with the default `"7.25"` it is the other way round. (The exact names come from the generated data; if the two lists are equal, the plan's test uses a stubbed second build instead and the doc says the lists are equal.)
- With `EngineVersion: "9.9"`, `rubocop` stops before inspecting with `Error:` and a message naming the shipped builds 6.53 and 7.25, exit status 2.
- A game with `def strftime(format)` in `mygame/app/time_ext.rb` gets no offense for `Time.now.strftime("%Y")` in `mygame/app/main.rb`.
- `def scan`, `def self.scan`, `attr_reader :scan`, `attr_accessor :scan`, `alias_method :scan, :x`, `alias scan x` and `define_method(:scan)` in the linted file each suppress the `scan` report in that file. `attr_writer :scan` defines only `scan=`: it suppresses a report on `scan=` and leaves `obj.scan(x)` reported.
- A `def scan` in a file outside `DefinitionPaths` suppresses nothing in other files.
- Editing a `DefinitionPaths` file changes the cop's cache checksum, so `rubocop` with its result cache reports the change on the next run.
- `private_class_method :a` in a class body gets only the `DragonRuby/PrivateClassMethod` offense, not a second one from MrubyMethods; the same for `public_class_method`.
- `rubocop -a` changes nothing that MrubyMethods reported.
- The cop is off when `NewCops` is absent or `disable`, and on with `NewCops: enable` or `DragonRuby/MrubyMethods: Enabled: true`.
- `data/mruby_methods.yml` holds builds 6.53 and 7.25, each with an engine label, its CRuby versions (3.4.11 and 4.0.10), and a sorted, unique list with no `__` name; the built gem contains the file.
- `tools/generate_mruby_methods --build 7.25 --engine "$HOME/Downloads/dragonruby-gtk-macos(1)/dragonruby-macos/dragonruby" --ruby ~/.local/share/rv/rubies/ruby-3.4.11/bin/ruby --ruby ~/.local/share/rv/rubies/ruby-4.0.10/bin/ruby` rewrites the 7.25 entry and keeps the 6.53 entry.
- `docs/cops/dragonruby/mruby_methods.md` records, per build, the probe run (date, git, name count) and the exact engine error text of `Time#strftime`, `String#scan` and `Kernel#public_send`, states the name-only limitation and credits MatheusRich; the docs contract test passes.

## Decisions

- Port the gist in two independent changes; this plan is change 1 only: probe, generator script, static method list and the DragonRuby/MrubyMethods cop — the Regexp cop flags every regexp literal and needs its own engine evidence.
- Credit MatheusRich in the README, in the cop's doc page, and with the co-author trailer on every commit — author's permission; no licence file.
- Compute the missing-method list once at generation time and ship it as static data labelled with the engine build — lint-time reflection on the host Ruby makes results host-dependent.
- Project-defined methods suppress a report; the globs are a cop option — the gist hardcodes {app,game}/**/*.rb.
- Report only, no autocorrect — no certain replacement exists.
- Filter `__`-prefixed names out of the shipped list — engine internals, not calls a game writes.
- Document the name-only limitation — the cop cannot tell receivers apart, so it has false positives and misses.
- Probe and generator ship as maintainer tooling in the gem repo, not runtime code — only the list is runtime data.
- Generate the 7.25 list on the engine at `~/Downloads/dragonruby-gtk-macos(1)/dragonruby-macos` (DragonRuby 7.25, 25 Oct 2026, git `3b429fe1`) — the latest version Etienne has access to.
- Subtract the engine list from the union of CRuby 3.4 and 4.0 — a game on either supported Ruby gets every name its tests can call.
- Ship the list as `data/mruby_methods.yml`; put the probe and generator under `tools/`, outside the gem; name the glob option `DefinitionPaths`, default `mygame/app/**/*.rb` and `mygame/lib/**/*.rb` — runtime data and maintainer tooling stay apart, and the gem ships only what the cop reads.
- Ship the cop as `Enabled: pending` — follow RuboCop practice for new cops.
- Support several engine builds in this change: one list per build (6.53 from triple-triad's engine, 7.25 from the Downloads engine) — Etienne has both engines and wants a game checked against the build it runs, newer or older; one data format from day one.
- The cop picks the build from an `EngineVersion` option, default the latest shipped build ("7.25") — explicit and deterministic, and RuboCop's cache sees the option.
- Engine evidence: each build's probe run (date, git, name count) plus the exact error text of `Time#strftime`, `String#scan` and `Kernel#public_send` on each build, run with `./dragonruby mygame --test` — verified error text per build; the doc says the other names rest on the probe list.
- Collect project definitions with RuboCop's AST, not the gist regex: def, def self., attr_reader/writer/accessor, alias_method, alias and define_method with a literal name, from DefinitionPaths files and from the linted file itself — no misses from comments, strings or odd spacing.
- Docs contract: move the error-text pattern and the privacy rule into a per-cop table in `test/support/docs_contract.rb` — stricter per cop; each new cop adds its row.
- Design: the Blend — the cop plus `EngineBuild`, `DefinedNames` and `DefinitionFiles` in the gem; lean tooling with a pure `MissingMethodList`, a `DataFile` writer and a thin generator tested against a fake engine — every object unit-tested and the cop class stays small.
- MrubyMethods skips `private_class_method` and `public_class_method` — one report per call, from the cop that can autocorrect it; the data file stays a faithful engine record.
- Review the diff with the Claude reviewer only, no Codex review — fewer tokens; Codex still critiques the plan.
- Glossary terms agreed: Engine build, Missing-method list, Probe, Project definition (with Definition paths) — written to a new `GLOSSARY.md` at acceptance.
- The riskiest part is false reports on game code: run the cop on triple-triad with `EngineVersion: "6.53"` and record every report as delivery evidence — real-game noise is known before the PR.

## Open questions

None.

## Design

### Domain terms

Existing (AGENTS.md): **Engine evidence**, **Correctable call**.

New, to agree and write to `GLOSSARY.md`:

- **Engine build** — one released DragonRuby engine, named by its version (`"6.53"`, `"7.25"`) and labelled with its date and git commit.
- **Missing-method list** — the method names that the probe's core classes have on the host CRubies (3.4 and 4.0) and not on one engine build, without `__` names.
- **Probe** — the DragonRuby game under `tools/mruby_probe` that writes the method names of its core classes on the runtime that runs it.
- **Project definition** — a method name the project defines with `def`, `def self.`, `attr_reader`, `attr_writer`, `attr_accessor`, `alias_method`, `alias` or `define_method` with a literal name.
- **Definition paths** — the files the `DefinitionPaths` globs match, resolved against the directory of the consumer's `.rubocop.yml`.

### Diagrams

Before:

```mermaid
classDiagram
  RuboCop_Cop_Base <|-- PrivateClassMethod
  RuboCop_Cop_Base <|-- PublicClassMethod
  LintRoller_Plugin <|-- Plugin
  Plugin ..> CONFIG_DEFAULT : rules()
  DocsContract ..> docs_cops_dragonruby : problems(cop_name, dir)
  DocsContractTest ..> DocsContract
```

After, the gem at lint time:

```mermaid
classDiagram
  RuboCop_Cop_Base <|-- PrivateClassMethod
  RuboCop_Cop_Base <|-- PublicClassMethod
  RuboCop_Cop_Base <|-- MrubyMethods
  MrubyMethods --> EngineBuild : missing?(name), to_s
  MrubyMethods --> DefinitionFiles : include?(name), checksum
  MrubyMethods ..> DefinedNames : of(linted ast)
  DefinitionFiles ..> DefinedNames : of(each file ast)
  EngineBuild ..> data_mruby_methods_yml : reads once per process
  DocsContract ..> RULES : per-cop error text and privacy
  class MrubyMethods { validate_config() on_new_investigation() on_send(node) external_dependency_checksum() }
  class EngineBuild { fetch(version)$ missing?(name) to_s() }
  class DefinedNames { of(node)$ }
  class DefinitionFiles { for(config, patterns)$ include?(name) checksum() current?() }
```

After, the maintainer tooling (not shipped):

```mermaid
classDiagram
  generate_mruby_methods ..> probe_game : runs engine on tools/mruby_probe
  generate_mruby_methods ..> cruby_names_rb : runs each --ruby
  generate_mruby_methods ..> MissingMethodList : entry(label)
  generate_mruby_methods ..> DataFile : store(build, entry)
  probe_game ..> core_names_rb : require
  cruby_names_rb ..> core_names_rb : require_relative
  DataFile ..> data_mruby_methods_yml : writes one build
```

One linted file:

```mermaid
sequenceDiagram
  participant T as RuboCop Team
  participant C as MrubyMethods
  participant B as EngineBuild
  participant F as DefinitionFiles
  T->>C: validate_config (once per team)
  C->>B: fetch(EngineVersion), raises ValidationError if unknown
  T->>C: external_dependency_checksum (once per team)
  C->>F: checksum (glob, digest each file)
  T->>C: on_new_investigation (fresh cop per file)
  C->>C: DefinedNames.of(processed_source.ast)
  T->>C: on_send(node) per send and csend
  C->>B: missing?(name)
  C->>F: include?(name) (parse unseen content once per process)
  C->>T: add_offense(selector) unless defined or owned by another cop
```

Data file shape:

```yaml
"6.53":
  engine: "7 Apr 2026, git 24ca6faf"
  cruby: ["3.4.11", "4.0.10"]
  missing: [ sorted, unique, no "__" names ]
"7.25":
  engine: "25 Oct 2026, git 3b429fe1"
  cruby: ["3.4.11", "4.0.10"]
  missing: [ ... ]
```

### Signatures

`RuboCop::Cop::DragonRuby::MrubyMethods < Base` (`lib/rubocop/cop/dragonruby/mruby_methods.rb`) — reports a call to a method the configured engine build lacks and the project does not define.

```ruby
MSG = "DragonRuby %<build>s's runtime has no `%<name>s`. Define it in the game or write it another way." #: String
OWNED_BY_OTHER_COPS = %i[private_class_method public_class_method].freeze #: Array[Symbol]

# Stops the run before inspection when EngineVersion names no shipped build.
#: () -> void
def validate_config

#: () -> void
def on_new_investigation

#: (RuboCop::AST::SendNode) -> void
def on_send(node)
alias on_csend on_send

# Digest of the definition files, so RuboCop's result cache follows them.
#: () -> String
def external_dependency_checksum
```

No `RESTRICT_ON_SEND` (the list depends on the config) and no `AutoCorrector`. Private helpers: `engine_build` (`EngineBuild.fetch(cop_config["EngineVersion"].to_s)`), `definition_files` (`DefinitionFiles.for(config, cop_config["DefinitionPaths"])`), `defined_in_project?(name)`.

`RuboCop::DragonRuby::EngineBuild` (`lib/rubocop/dragonruby/engine_build.rb`) — knows which method names one engine build lacks.

```ruby
# Raises RuboCop::ValidationError: 'Unknown DragonRuby EngineVersion "9.9". Shipped builds: 6.53, 7.25.'
#: (String, ?path: Pathname) -> EngineBuild
def self.fetch(version, path: MRUBY_METHODS)

#: (String, Hash[String, untyped]) -> void
def initialize(version, entry)

#: (Symbol) -> bool
def missing?(name)

#: () -> String
def to_s   # "7.25"
```

The YAML loads once per process into a private class-level memo keyed by path.

`RuboCop::DragonRuby::DefinedNames` (`lib/rubocop/dragonruby/defined_names.rb`) — lists the method names one syntax tree defines.

```ruby
# attr_writer and attr_accessor add "name="; alias and alias_method take the new name;
# define_method counts only with a symbol or string literal. A nil tree defines nothing.
#: (RuboCop::AST::Node?) -> Set[Symbol]
def self.of(node)

# One definition node; `new` is private, so only `of` builds it.
#: (RuboCop::AST::Node) -> void
def initialize(node)

#: () -> Array[Symbol]
def names
```

`RuboCop::DragonRuby::DefinitionFiles` (`lib/rubocop/dragonruby/definition_files.rb`) — knows the method names the definition paths define.

```ruby
# One snapshot per RuboCop::Config object and patterns, reused while it is current.
#: (RuboCop::Config, Array[String]) -> DefinitionFiles
def self.for(config, patterns)

#: (Array[String], base_dir: String, ruby_version: Float, ?parser_engine: Symbol) -> void
def initialize(patterns, base_dir:, ruby_version:, parser_engine: :default)

#: (Symbol) -> bool
def include?(name)

# SHA256 over the sorted "path:content digest" lines.
#: () -> String
def checksum

# True while the globs match the same files and each keeps its size and modification time.
#: () -> bool
def current?
```

Private: `stamp` (each matching regular file with its size and modification time, taken at creation), `paths` (from the stamp), `sources` and `names`, memoised on the instance. Only regular files count: a directory or a broken symlink that matches a glob is skipped, and a file that cannot be read defines nothing. `for` keeps snapshots in a private class-level `ObjectSpace::WeakKeyMap` keyed by the `RuboCop::Config` object (Ruby 3.3+; the gem needs 3.4), with the patterns as a second key, and reuses a snapshot only while `current?` holds. RuboCop keeps one config object per team (`Runner#mobilize_team`), so one run reads and parses each definition file once; each linted file with a hit costs one glob and D stat calls. An editor server (`rubocop --lsp`) keeps one Config for its life and still sees each saved change, because the stamp changes. A file system with one-second timestamps can miss a same-size edit within that second. Names live in the snapshot; there is no process-wide parse memo. A file with a syntax error defines nothing.

`RuboCop::DragonRuby` (existing, `lib/rubocop/dragonruby.rb`) gets `MRUBY_METHODS = PROJECT_ROOT.join("data", "mruby_methods.yml").freeze #: Pathname`.

Tooling (`tools/`, not shipped):

- `tools/mruby_probe/app/core_names.rb` — `CoreNames::CLASSES` (the gist's 23 class names) and `CoreNames.list #: () -> Array[String]` (sorted, unique names over `instance_methods`, `private_instance_methods`, `methods`, `private_methods`, `singleton_methods`, as the gist). Must run on mRuby and CRuby.
- `tools/mruby_probe/app/main.rb` — `tick(args)`: `require "app/core_names.rb"`, `args.gtk.write_file("methods.txt", CoreNames.list.join("\n"))`, `args.gtk.request_quit`. No logic.
- `tools/mruby_probe/cruby_names.rb` — prints `RUBY_VERSION`, then `CoreNames.list`, one per line.
- `CoreNames` also has `self.defined_names(name) #: (String) -> Array[Symbol]` and `self.names_of(core) #: (Module) -> Array[Symbol]`. They stay public: the probe runs on mRuby, which has no `private_class_method`.
- `MrubyMethodsTools::Generator` (`tools/lib/generator.rb`) — runs the probe on an engine and on host CRubies, and stores the entry. Its `new` and `run` are the script's interface; it raises `Generator::Error` (missing list, failed host Ruby, missing or malformed `VERSION.txt`), which the script prints through `abort`.

  ```ruby
  #: (build: String, engine: String, rubies: Array[String], probe: String, data: String) -> void
  def initialize(build:, engine:, rubies:, probe:, data:)

  #: () -> void
  def run
  ```
- `MrubyMethodsTools::MissingMethodList` (`tools/lib/missing_method_list.rb`) — computes one build's missing-method list.

  ```ruby
  #: (engine: Array[String], cruby: Hash[String, Array[String]]) -> void
  def initialize(engine:, cruby:)

  # {"engine" => label, "cruby" => sorted versions, "missing" => sorted union(cruby) - engine - /\A__/}
  #: (String) -> Hash[String, untyped]
  def entry(engine_label)
  ```

- `MrubyMethodsTools::DataFile` (`tools/lib/data_file.rb`) — stores one build entry in the shipped YAML.

  ```ruby
  #: (String | Pathname) -> void
  def initialize(path)

  # Replaces one build, keeps the others, writes builds in sorted order.
  #: (String, Hash[String, untyped]) -> void
  def store(build, entry)
  ```

- `tools/generate_mruby_methods` — executable Ruby script, OptionParser, about 20 lines of wiring. Options: `--build`, `--engine PATH`, `--ruby PATH` (repeated), `--probe DIR` (default `tools/mruby_probe`), `--data PATH` (default `data/mruby_methods.yml`). It removes `<probe>/methods.txt` first, as the gist's `mruby_methods.sh` does, so a stale list from an earlier run can never be read. It then runs the engine as the gist does (working directory the engine's folder, probe directory as argument), reads `<probe>/methods.txt`, removes `methods.txt`, `logs` and `errors` from the probe folder, reads the label from `VERSION.txt` beside the engine, runs `<ruby> --disable-gems cruby_names.rb` per `--ruby` with `RUBYOPT`, `RUBYLIB` and `BUNDLE_*` unset, and stores the entry. It exits non-zero with a message when the engine writes no `methods.txt`.

Test support:

- `DocsContract` (`test/support/docs_contract.rb`): `RULES = { cop_name => { error_text: Regexp, privacy: bool } }`. `problems(cop_name, docs_dir)` adds "no contract rule" for a cop without a row and "missing privacy statement" when the row asks for it. The MrubyMethods row's pattern is written from the recorded engine error text, never invented.
- `CopRunner` (`test/support/cop_runner.rb`): `run(cop_classes, source, cop_config: {})`; the config sets `NewCops: enable` and merges per-cop overrides; only the empty-override config is memoised.

Not checked: rubocop-dragonruby declined Steep and rbs_rails.

### Complexity

- Per process: one YAML load (2 builds × about 165 names).
- Per team (one per config per run, one per worker with `--parallel`): one `validate_config`; one `DefinitionFiles` snapshot: one glob, D stat calls, D file reads and digests (shared by the checksum and by every per-file cop), and at most D parses.
- Per linted file: one `DefinedNames.of` walk, O(nodes); one Set lookup per send node. Only the first hit in a file asks `DefinitionFiles.for`, which costs one glob and D stat calls and reuses the current snapshot.
- Generator: one engine run plus one run per `--ruby`, then O(N log N) set work. Maintainers only.
- No database.

### Invariants

- An offense names a method on the configured build's missing-method list. Enforced by the `on_send` guard.
- A name defined in the linted file or in a definition-paths file is never reported. Enforced by `defined_in_project?`.
- `private_class_method` and `public_class_method` are never reported by MrubyMethods. Enforced by `OWNED_BY_OTHER_COPS`.
- An unknown `EngineVersion` stops the run before inspection with a message naming the shipped builds. Enforced by `EngineBuild.fetch`, called from `validate_config`.
- The cop never changes source. Enforced by having no `AutoCorrector`.
- The checksum changes when a definition-paths file changes or is added. Enforced by `DefinitionFiles#checksum`.
- A definition file with a syntax error raises nothing and defines nothing. Enforced by the parse guard in `DefinitionFiles`.
- Every shipped list is sorted, unique and holds no `__` name. Enforced by `MissingMethodList#entry`.
- What `DataFile#store` writes, `EngineBuild.fetch` reads. Pinned by a round-trip test.
- Host CRuby names never include methods added by gems, `RUBYOPT` or `RUBYLIB`. Enforced by the generator's `--disable-gems` and cleared environment.
- Every DragonRuby cop has a contract row and a doc that meets it. Enforced by `DocsContract.problems`.

### Alternatives

- **Fewest public methods** (cop + `MissingMethods.for` + `ProjectDefinitions.for`, validation in a private `initialize` override): rejected. Its process-wide memo goes stale in `rubocop --server` and editor servers, and overriding `initialize` hides validation where RuboCop's own `validate_config` hook exists.
- **Least new code** (everything in the cop, generator as untested top-level methods): rejected. The cop sits at the class-length limit, its rules are testable only through the cop, and the generator has no tests, against the playbook.
- **Full testability split** (adds `EngineProbe`, `HostRubyProbe` classes): rejected. More tooling code than the cop for the same coverage; the generator test against a fake engine covers the subprocess wiring.
- **Chosen: the Blend.** Small cop, three deep gem objects each unit-tested, content-keyed cache, lean tested tooling.

## Design decisions

- `validate_config` is RuboCop's own hook: `Team#initialize` calls it on each cop once per team (rubocop 1.93 `cop/team.rb`), and a `RuboCop::ValidationError` there prints `Error:` and exits 2. An error in `on_send` would only warn per file.
- RuboCop builds a fresh cop per linted file (`Base#ready`), so the definition snapshot lives at class level, keyed by the team's config object, and is checked against file stamps before reuse.
- No `RESTRICT_ON_SEND`: the name set depends on `EngineVersion`. Cost: one Set lookup per send node.
- The message names the build only by version; the doc carries the date and git commit.
- The probe writes `methods.txt` with `args.gtk.write_file`, as the gist does with `$gtk`, avoiding a global variable.
- The host CRuby runs with `--disable-gems`, so `Kernel#gem` and friends stay off the list; the gist's list included them because it ran with RubyGems.
- `EngineVersion` is read with `to_s`, so an unquoted `7.25` still works; the README tells users to quote it.
- `.gitignore` gains `tools/mruby_probe/methods.txt`, `tools/mruby_probe/logs/` and `tools/mruby_probe/errors/`.
- No mixin with the two class-method cops: this cop shares none of their helpers. AGENTS.md's gotcha is updated to say so.

## Integration points

- RuboCop 1.93 cop API: `validate_config`, `on_new_investigation`, `on_send`/`on_csend`, `external_dependency_checksum`, `config.base_dir_for_path_parameters`, `config.target_ruby_version`, `config.parser_engine`, `RuboCop::ProcessedSource`, `RuboCop::ValidationError`.
- lint_roller plugin config: `config/default.yml`.
- DragonRuby engines 6.53 and 7.25 (generator and evidence only).
- rv-installed Rubies 3.4.11 and 4.0.10 (generator only).

## Files that change

New:
- `lib/rubocop/cop/dragonruby/mruby_methods.rb` — the cop.
- `lib/rubocop/dragonruby/engine_build.rb`, `lib/rubocop/dragonruby/defined_names.rb`, `lib/rubocop/dragonruby/definition_files.rb` — the gem objects.
- `data/mruby_methods.yml` — generated lists for 6.53 and 7.25.
- `docs/cops/dragonruby/mruby_methods.md` — Evidence, Workaround, Autocorrect ("None: report only"), Examples, Limitations, Credit.
- `tools/mruby_probe/app/main.rb`, `tools/mruby_probe/app/core_names.rb`, `tools/mruby_probe/cruby_names.rb`, `tools/lib/missing_method_list.rb`, `tools/lib/data_file.rb`, `tools/lib/generator.rb`, `tools/generate_mruby_methods` — tooling. (Built: the generator logic lives in `MrubyMethodsTools::Generator`, so the script stays thin wiring. `DataFile` writes the YAML by hand with indented sequences, because the repository's YAML linter rejects Psych's layout.)
- `GLOSSARY.md` — the agreed terms (written at plan acceptance, own commit).
- Tests: `test/rubocop/cop/dragonruby/mruby_methods_test.rb`, `test/rubocop/dragonruby/engine_build_test.rb`, `test/rubocop/dragonruby/defined_names_test.rb`, `test/rubocop/dragonruby/definition_files_test.rb`, `test/tools/missing_method_list_test.rb`, `test/tools/data_file_test.rb`, `test/tools/core_names_test.rb`, `test/tools/generate_mruby_methods_test.rb`, `test/gemspec_test.rb`.

Changed:
- `lib/rubocop/dragonruby.rb` — `MRUBY_METHODS`.
- `lib/rubocop-dragonruby.rb` — require the three gem objects.
- `lib/rubocop/cop/dragonruby_cops.rb` — require the cop.
- `config/default.yml` — the cop entry: Description, `Enabled: pending`, `VersionAdded: "0.1"`, `Reference`, `EngineVersion: "7.25"`, `DefinitionPaths`.
- `rubocop-dragonruby.gemspec` — `"data/**/*.yml"` in `files`.
- `test/support/docs_contract.rb` and `test/docs_contract_test.rb` — per-cop table; the privacy test becomes a contract rule.
- `test/support/cop_runner.rb` — `cop_config:` and `NewCops: enable`.
- `test/integration/cli_test.rb` — project YAML and extra files per test; MrubyMethods tests.
- `test/rubocop/dragonruby/plugin_test.rb` — the rules name the new cop.
- `README.md` — cop entry, options, the name-only limitation, credit.
- `AGENTS.md` — domain terms pointer, generator command, `tools/` not shipped, the updated mixin gotcha.
- `.gitignore` — probe output.

## Order of work

1. Write the CLI acceptance test: a project with `DragonRuby/MrubyMethods: Enabled: true` and `Time.now.strftime("%Y")` in `mygame/app/main.rb` reports `DragonRuby/MrubyMethods` with "7.25". Run it, watch it fail.
2. Port the probe (`core_names.rb`, `main.rb`, `cruby_names.rb`) with `core_names_test.rb`.
3. `MissingMethodList` and `DataFile`, test first.
4. The generator script with its fake-engine test.
5. Run the generator on both local engines with Ruby 3.4.11 and 4.0.10; commit `data/mruby_methods.yml`.
6. `EngineBuild`, `DefinedNames`, `DefinitionFiles`, each test first; `MRUBY_METHODS`.
7. `CopRunner` options; the cop with its unit tests; config entry; requires; gemspec.
8. Record engine evidence on both engines (`./dragonruby mygame --test` with the three sample calls); write the doc; add the contract row from the recorded text; rework the docs contract.
9. Remaining CLI tests (6.53 option, unknown build, definition paths, cache, overlap, no autocorrect).
10. README, AGENTS.md, `.gitignore`.
11. Run the cop on triple-triad without changing it: `bundle exec rubocop --only DragonRuby/MrubyMethods` from a temporary config outside the triple-triad repo that enables the cop with `EngineVersion: "6.53"` and points at `~/Developer/triple-triad/mygame`. Classify every report as a real engine crash or a false report; record the list with `delivery-evidence` and summarise it in the PR body.
12. `bundle exec rake` (tests and RuboCop), `bundle exec bundler-audit check --update`, `gem build` and list the gem's files; record delivery evidence.

Every commit carries `Co-Authored-By: MatheusRich <MatheusRich@users.noreply.github.com>`.

## Risks

- The engine start-up in the generator copies the gist's script; if an engine needs the probe inside its own folder, the generator fails only on a maintainer machine. Mitigation: step 5 runs it on both real engines before the data is committed.
- `require "app/core_names.rb"` in the probe assumes DragonRuby resolves paths from the game folder; step 5 proves it.
- Name-only matching gives false positives (a game object with its own `scan` outside definition paths) and misses (calls by symbol). Documented; the cop ships pending.
- Cop tests read real names from the data file, so regenerating data can change which names a test uses. Tests pick names that are on both lists or assert against the loaded entry.
- RuboCop internals (`Base#ready`, `Runner#mobilize_team`) may change; then caches cost speed, never correctness, because the memo is keyed by content.
- The probe defines a top-level `tick`; it must pass the repository's RuboCop config without disable comments or config edits.

## Proof

- `Time.now.strftime` reported on the default build with "7.25" → `test/integration/cli_test.rb` `test_mruby_methods_reports_a_missing_method_when_enabled`
- `scan` and `&.scan` reported on the selector → `test/rubocop/cop/dragonruby/mruby_methods_test.rb` `test_reports_a_send_on_the_selector`, `test_reports_a_safe_navigation_send`
- `map` not reported → `mruby_methods_test.rb` `test_reports_nothing_for_a_name_the_engine_has`
- `EngineVersion` selects the build → `mruby_methods_test.rb` `test_engine_version_selects_the_build`; `cli_test.rb` `test_mruby_methods_uses_engine_version_6_53`
- Unknown build stops the run → `engine_build_test.rb` `test_fetch_of_unknown_version_raises_validation_error_naming_shipped_builds`; `cli_test.rb` `test_unknown_engine_version_stops_with_a_clear_error`
- Definition in `mygame/app` suppresses → `cli_test.rb` `test_mruby_methods_honours_definitions_under_mygame_app`
- Each definer form in the linted file suppresses → `defined_names_test.rb` `test_def_and_defs`, `test_attr_reader_writer_and_accessor_names`, `test_alias_and_alias_method_take_the_new_name`, `test_define_method_with_a_literal_name`; `mruby_methods_test.rb` `test_a_definition_in_the_linted_file_suppresses_the_offense`
- A file outside definition paths suppresses nothing → `definition_files_test.rb` `test_files_outside_the_patterns_are_ignored`
- Cache follows definition files → `definition_files_test.rb` `test_checksum_changes_when_a_file_changes_or_is_added`; `cli_test.rb` `test_result_cache_follows_a_new_definition`
- No double report → `mruby_methods_test.rb` `test_skips_names_owned_by_other_cops`; `cli_test.rb` `test_private_class_method_reported_once`
- No autocorrect → `mruby_methods_test.rb` `test_does_not_autocorrect`
- Pending by default and on with `NewCops: enable` → `cli_test.rb` `test_mruby_methods_is_off_without_new_cops`, `test_mruby_methods_is_off_with_new_cops_disable`, `test_mruby_methods_runs_with_new_cops_enable` (none of them sets `Enabled` or `--only` for this cop)
- Data file shape and shipping → `engine_build_test.rb` `test_shipped_data_has_builds_6_53_and_7_25_with_labels_and_cruby_versions`, `test_shipped_lists_are_sorted_unique_and_hold_no_double_underscore_names`; `test/gemspec_test.rb` `test_gem_ships_the_data_file`
- Generator rewrites one build and keeps the other → `generate_mruby_methods_test.rb` `test_writes_the_build_entry_from_a_fake_engine_and_the_host_ruby`; real run → check: step 5 on both engines, recorded with `delivery-evidence`
- Doc with evidence, limitation and credit → `docs_contract_test.rb` `test_every_cop_has_an_evidence_doc_with_error_text_project_build_and_workaround`; engine error text → check: `./dragonruby mygame --test <file>` on 6.53 and 7.25, recorded with `delivery-evidence`
- False reports on a real game are known → check: step 11 on triple-triad with `EngineVersion: "6.53"`, every report classified and recorded with `delivery-evidence`
- Invariant: a snapshot is never stale, enforced by `DefinitionFiles#current?` and `.for` → `definition_files_test.rb` `test_a_changed_file_is_parsed_again`, `test_current_until_a_matching_file_changes`, `test_for_reads_again_when_a_file_changes_under_the_same_config`, `test_for_reads_again_when_a_file_is_added_or_removed_under_the_same_config`
- Invariant: a matching path that is not a readable regular file defines nothing and raises nothing → `definition_files_test.rb` `test_a_broken_symlink_defines_nothing_and_raises_nothing`, `test_a_directory_matching_the_pattern_defines_nothing_and_raises_nothing`, `test_an_unreadable_file_defines_nothing_and_raises_nothing`
- Invariant: a missing or malformed engine `VERSION.txt` ends the generator with a message, not a backtrace → `generate_mruby_methods_test.rb` `test_exits_with_a_message_when_the_engine_has_no_version_file`, `test_exits_with_a_message_when_the_version_file_lacks_date_or_git`
- Invariant: one snapshot per config, enforced by `DefinitionFiles.for` → `definition_files_test.rb` `test_for_returns_one_snapshot_per_config`, `test_for_reads_again_for_a_new_config`
- Invariant: `attr_writer` defines only the writer → `defined_names_test.rb` `test_attr_writer_defines_only_the_writer`
- Invariant: the generator never reads a stale list → `generate_mruby_methods_test.rb` `test_fails_on_a_stale_list_when_the_engine_writes_nothing`
- Invariant: syntax error defines nothing, enforced by `DefinitionFiles` → `definition_files_test.rb` `test_a_file_with_a_syntax_error_defines_nothing`
- Invariant: store and fetch round-trip → `data_file_test.rb` `test_stored_entry_reads_back_through_engine_build`
- Invariant: host names ignore `RUBYOPT` → `generate_mruby_methods_test.rb` `test_host_names_ignore_a_rubyopt_require`

Added while building: `test/support/docs_contract.rb` rules tests `test_every_cop_has_a_contract_row`, `test_contract_fails_for_a_cop_without_a_contract_row`, `test_contract_fails_for_a_privacy_cop_without_the_statement`; `generate_mruby_methods_test.rb` `test_removes_the_probe_output`; `mruby_methods_test.rb` `test_a_definition_in_a_definition_file_suppresses_the_offense`, `test_validate_config_raises_for_an_unknown_engine_version`; `gemspec_test.rb` `test_gem_does_not_ship_the_maintainer_tooling`. The two builds' lists are equal (163 names each), so `test_engine_version_selects_the_build` uses stubbed builds and the doc says the lists are equal.

Per changed file, the unit tests expected:
- `lib/rubocop/cop/dragonruby/mruby_methods.rb`: `reports a send on the selector`, `reports a safe-navigation send`, `reports nothing for a name the engine has`, `message names the build and the method`, `engine version selects the build`, `a definition in the linted file suppresses`, `skips names owned by other cops`, `does not autocorrect`, `external dependency checksum follows definition files`.
- `lib/rubocop/dragonruby/engine_build.rb`: `fetch returns a build that lacks a listed name`, `missing? is false for an unlisted name`, `to_s is the version`, `unknown version raises naming shipped builds`, shipped data tests.
- `lib/rubocop/dragonruby/defined_names.rb`: def/defs, attr forms, attr_writer defines only the writer, alias forms, define_method literal, define_method variable ignored, nil tree.
- `lib/rubocop/dragonruby/definition_files.rb`: include? for a matching file, `for` returns one snapshot per config, `for` reads again for a new config, relative patterns resolve against base_dir, outside files ignored, syntax error defines nothing, checksum changes, changed file parsed again, no matching files.
- `tools/lib/missing_method_list.rb`: union minus engine, drops `__` names, sorted unique, records label and sorted CRuby versions.
- `tools/lib/data_file.rb`: creates the file, replaces one build and keeps others, round-trip through `EngineBuild`.
- `tools/mruby_probe/app/core_names.rb`: list is sorted unique strings under CRuby.
- `tools/generate_mruby_methods`: writes an entry from a fake engine, exits non-zero when the engine writes no list, fails on a stale list when the engine writes nothing, ignores `RUBYOPT`.
- `test/support/docs_contract.rb`: fails for a cop without a contract row, fails for a privacy cop without the statement.

Test setup: cop tests run through `CopRunner` with `cop_config:`; definition-file and generator tests use `Dir.mktmpdir`; the fake engine is a shell script in a tmpdir that writes `methods.txt` into the probe directory it receives; the host Ruby in tests is `RbConfig.ruby`. No test runs DragonRuby.

---
Domain skills applied: software-design, glossary, diagrams, ruby-style, object-oriented-design.

## Critique

### Round 1 (Codex gpt-6.1-sol)

- The `attr_writer :scan` acceptance criterion says it suppresses `scan`, but it defines only `scan=` → fixed (criterion now says `attr_writer :scan` suppresses only `scan=`; new test `test_attr_writer_defines_only_the_writer`)
- A fresh cop per file builds a new `DefinitionFiles`, so every file with a hit would read and digest all definition files again → fixed (`DefinitionFiles.for` keeps one snapshot per `RuboCop::Config` object in a `WeakKeyMap`, shared by the checksum and all per-file cops; complexity and tests updated)
- The generator removes `methods.txt` only after reading it, so a stale list from an interrupted run could be read for another build → fixed (the generator removes it before starting the engine, as the gist does; new test `test_fails_on_a_stale_list_when_the_engine_writes_nothing`)
- The pending proof covers only the off case and the test setup bypasses registry selection → fixed (three CLI tests for `NewCops` absent, `disable` and `enable`, none of which enables or selects the cop)
