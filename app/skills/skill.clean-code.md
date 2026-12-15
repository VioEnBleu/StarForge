---
name: clean-code
description: Write clean, readable code in any language - naming, function size, structure, comments, simplicity. Use when writing new code or when code is hard to read.
license: MIT
---
# Clean code

## Naming
- Names say **what it is / what it does**: `activePlayers`, `calculateShippingCost()`, `isExpired`. Booleans as questions (`is/has/can/should`).
- No abbreviations except universal ones (`id`, `url`, `db`). No `data`, `info`, `temp`, `obj`, `thing`, `doStuff`.
- Units in names when ambiguous: `timeoutMs`, `sizeBytes`, `angleDeg`.
- Same concept = same word everywhere (don't mix fetch/get/load for the same operation).

## Functions
- Do one thing; name describes it fully. Long function -> extract named steps.
- Few parameters (<= 3-4); more -> an options object/struct.
- Guard clauses / early returns instead of deep nesting.
- No hidden side effects (a `getX` that also saves is a lie).
- Pure functions where possible: easier to test and reason about.

## Structure
- Group by feature/domain, not by type, in larger projects.
- Keep files focused (split around ~300-500 lines when they hold several concerns).
- Constants and config named and in one place; no magic numbers (`MAX_RETRIES = 3`).
- Delete dead code and commented-out code (git remembers).

## Simplicity
- The simplest solution that handles the real requirements. No speculative abstraction ("we might need plugins later").
- Duplicate twice, abstract on the third time - and only if the copies really mean the same thing.
- Comments explain **why**; if you need a comment to explain **what**, rename/extract instead.

## Consistency
Follow the project's formatter/linter and existing patterns even if you'd do it differently.
