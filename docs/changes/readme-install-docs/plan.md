# Plan: Document how to add the plugin to a project

Author: Etienne van Delden de la Haije. Status: accepted (2026-12-01). Type: chore. Delivery: autonomous. Codex review: no.

## Problem

Someone who finds the public repository cannot tell how to add `rubocop-dragonruby` to their DragonRuby project. The README shows only the `.rubocop.yml` half. It has no `Gemfile` line, and the gem is not on RubyGems.

## Proposed outcome

The README Install section lists every step in order: the `Gemfile` line with a GitHub source, `bundle install`, enabling the plugin in `.rubocop.yml`, and running RuboCop with `-a` for autocorrect.

## Affected users and systems

Developers of DragonRuby games who read the README. No code, no cop and no test changes.

## Constraints

- The gem is not published to RubyGems, so the `Gemfile` line uses `github:`.
- The README keeps one line per paragraph and list item (playbook rule 26).
- No new dependency.

## In scope

- The Install section of `README.md`.

## Out of scope

- Publishing the gem to RubyGems.
- Changing the gemspec Ruby requirement or the CI matrix.
- Any cop, test or config change.

## Acceptance criteria

- A reader copies the `Gemfile` line, runs `bundle install`, adds the plugin to `.rubocop.yml`, and `bundle exec rubocop` loads the plugin.
- The README says the gem is not on RubyGems yet.

## Decisions

- Install from GitHub, not RubyGems — the gem is unpublished.
- Deliver through the full plan, review and `deliver` flow — Etienne asked to activate `/deliver` for this change.

## Open questions

None.

## Design

### Domain terms

Not affected: documentation only.

### Diagrams

Not affected: no objects change.

### Signatures

Not affected: no code changes.

### Complexity

Not affected: no code paths.

### Invariants

Not affected: no code paths.

### Alternatives

Not affected: one README edit has no design alternatives. Pointing readers to a RubyGems install was rejected, because the gem is not published.

## Design decisions

None. The interview left nothing open.

## Integration points

None.

## Files that change

- `README.md` — the Install section lists the four steps.

## Order of work

1. Edit the Install section of `README.md` (done in commit `177f454`).
2. Run the check below.

## Risks

The `github:` source resolves to the default branch at first install, and `Gemfile.lock` then pins that revision. A later breaking change reaches a reader at a fresh resolve or an explicit `bundle update rubocop-dragonruby`. Accepted until a first release exists.

## Proof

- A reader can add the plugin from the README steps → check: in a scratch project, add the `Gemfile` line, run `bundle install`, add the `.rubocop.yml` block, run `bundle exec rubocop --show-cops DragonRuby/PrivateClassMethod,DragonRuby/PublicClassMethod`, and see both cops listed.
- The README names the install source → check: search `README.md` for "not on RubyGems"; the line is present.

---
Domain skills applied: None.

## Critique

### Round 1 (codex)

- The proof check `--show-cops DragonRuby` exits 2, because `DragonRuby` is a department, not a cop → fixed (the check names both full cop names)
- The risk text overstates the update risk, because `Gemfile.lock` pins the Git revision → fixed (the Risks section now says the lock pins the revision)
