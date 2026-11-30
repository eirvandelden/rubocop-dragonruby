# Delivery account: private-class-method-cop

## Behaviour delivered

- The gem `rubocop-dragonruby` is a RuboCop plugin with the department `DragonRuby`.
- `DragonRuby/PrivateClassMethod` and `DragonRuby/PublicClassMethod` report each call and name the engine error.
- A certain call is rewritten into `class << self` with `private :a` or `public :a`. Any other call is reported and left unchanged.
- Each cop has an evidence doc under `docs/cops/dragonruby/`, and a test fails when one is missing.
- The repository has its baseline: Rake, RuboCop, lefthook, CI on Ruby 3.4 and 4.0, dependabot, agent docs.

## Evidence

- Tests: 73 runs, 176 assertions, 0 failures.
- RuboCop: 20 files, no offenses. `bundler-audit`: no vulnerabilities.
- CLI scenario on host Ruby 4.0.10: three offenses reported, two corrected with `-a`, the trailing comment kept, the receiver call left unchanged, `ruby -c` reports Syntax OK.
- Engine probe of 30 Nov 2026 (engine build `24ca6fa`): `private_class_method`, `public_class_method` and `private_constant` raise in the engine. `class << self` with `private :a` and `public :a` loads. The engine does not enforce privacy.

## Review

- Claude reviewer: four rounds. One Important finding (a comment inside the call was deleted by the rewrite) and nine nits, all closed: eight fixed, one dismissed with a reason (`setup-rv@main` mirrors the reference repository's CI). Round 4 found nothing.
- Codex review: not requested.

## Limits

- Ruby 3.4 and CI have not run locally. CI covers them after the PR opens.
- The engine is not run by the plugin tests.
- `private_constant` is also missing in the engine. It gets no cop here; the doc records it as evidence for a later plan.
