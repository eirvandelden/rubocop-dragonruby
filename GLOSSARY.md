# Glossary

- **Definition paths** — the files the `DefinitionPaths` globs of `DragonRuby/MrubyMethods` match, resolved against the directory of the consumer's `.rubocop.yml`.
- **Engine build** — one released DragonRuby engine, named by its version (`"6.53"`, `"7.25"`) and labelled with its date and git commit.
- **Method probe** — the probe under `tools/mruby_probe` that writes the method names of its core classes on the runtime that runs it.
- **Missing-method list** — the method names that the method probe's core classes have on the host CRubies (3.4 and 4.0) and not on one engine build, without `__` names.
- **Probe** — a DragonRuby game under `tools/` that records how the runtime that runs it behaves; maintainers run it on each engine build.
- **Project definition** — a method name the project defines with `def`, `def self.`, `attr_reader`, `attr_writer`, `attr_accessor`, `alias_method`, `alias` or `define_method` with a literal name.
- **Regexp construct** — a regexp literal, or a reference to the top-level `Regexp` or `MatchData` constant that is not the name of a `class` or `module` definition; the engine raises `NameError` when it runs one.
- **Regexp probe** — the probe under `tools/regexp_probe` that runs each regexp case and writes `OK` or `RAISED` for it.
