# Glossary

- **Declared level** — the highest level among a pull request's own new fragments; `patch` when it adds none.
- **Definition paths** — the files the `DefinitionPaths` globs of `DragonRuby/MrubyMethods` match, resolved against the directory of the consumer's `.rubocop.yml`.
- **Engine build** — one released DragonRuby engine, named by its version (`"6.53"`, `"7.25"`) and labelled with its date and git commit.
- **Floor** — the highest level among the findings of a diff.
- **Fragment** — one pull request's changelog entry, `changelog.d/<branch-slug>.md`: a level, optional overrides and the sections Added, Changed, Fixed and Upgrading.
- **Level** — `patch`, `minor` or `major`, in that order.
- **Major tag** — the bare major number (`0`, `1`), moved to the newest release of that major.
- **Method probe** — the probe under `tools/mruby_probe` that writes the method names of its core classes on the runtime that runs it.
- **Missing-method list** — the method names that the method probe's core classes have on the host CRubies (3.4 and 4.0) and not on one engine build, without `__` names.
- **Next placeholder** — the literal `"<<next>>"` in `config/default.yml`, replaced at release by the release's `major.minor`.
- **Override** — a rule id and a reason in a fragment's front matter; it silences that rule.
- **Probe** — a DragonRuby game under `tools/` that records how the runtime that runs it behaves; maintainers run it on each engine build.
- **Project definition** — a method name the project defines with `def`, `def self.`, `attr_reader`, `attr_writer`, `attr_accessor`, `alias_method`, `alias` or `define_method` with a literal name.
- **Regexp construct** — a regexp literal, or a reference to the top-level `Regexp` or `MatchData` constant that is not the name of a `class` or `module` definition; the engine raises `NameError` when it runs one.
- **Regexp probe** — the probe under `tools/regexp_probe` that runs each regexp case and writes `OK` or `RAISED` for it.
- **Retro version** — a tag given by hand to a merge that happened before releases existed.
- **Surface rule** — a rule id, a glob, a parser and a level for each of added, removed and changed facts of one file; the rule id is the word an override uses.
