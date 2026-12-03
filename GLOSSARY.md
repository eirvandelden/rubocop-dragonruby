# Glossary

- **Definition paths** — the files the `DefinitionPaths` globs of `DragonRuby/MrubyMethods` match, resolved against the directory of the consumer's `.rubocop.yml`.
- **Engine build** — one released DragonRuby engine, named by its version (`"6.53"`, `"7.25"`) and labelled with its date and git commit.
- **Missing-method list** — the method names that the probe's core classes have on the host CRubies (3.4 and 4.0) and not on one engine build, without `__` names.
- **Probe** — the DragonRuby game under `tools/mruby_probe` that writes the method names of its core classes on the runtime that runs it.
- **Project definition** — a method name the project defines with `def`, `def self.`, `attr_reader`, `attr_writer`, `attr_accessor`, `alias_method`, `alias` or `define_method` with a literal name.
