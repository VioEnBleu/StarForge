---
name: refactoring
description: Restructure existing code without changing behaviour - split big files/functions, remove duplication, rename, improve architecture. Use when asked to clean up, refactor, reorganize or simplify code.
license: MIT
---
# Refactoring

## The rule
Behaviour stays **exactly** the same. A refactor and a feature/bugfix never happen in the same step. If you find a bug while refactoring, note it and fix it separately.

## Before
1. Make sure there's a way to check behaviour: tests, or a manual checklist of what to try. If there are none and the change is big, write a few characterization tests first.
2. Commit or stash, so that the starting point is clean.
3. Write the target in 2-4 lines: what's wrong now and what it should look like after.

## Do it in small, safe steps
Build/test after each step. Typical moves:
- **Extract function/module**: a block with a clear job and a name. Pass in what it needs; don't reach out for globals.
- **Rename** to say what things are (`data2` -> `pendingOrders`). Update all references, and search for strings/reflection uses too.
- **Remove duplication** only when the copies really mean the same thing. Two similar-looking pieces that change for different reasons should stay separate.
- **Replace conditionals** (long if/else on type) with a table/map lookup or polymorphism.
- **Reduce nesting** with early returns / guard clauses.
- **Separate I/O from logic**: pure functions in the middle, side effects at the edges. It makes everything testable.
- **Delete dead code**: search for usages first; git keeps history.

## Stop signs
- The diff is getting huge -> split it into several refactors.
- You're changing public APIs/data formats -> that's a migration, so plan compatibility.
- Tests fail and you don't know why -> revert to the last good step.

## Report
What moved where (a short map), confirmation that behaviour is unchanged (how you checked), and any bug found but not fixed.
