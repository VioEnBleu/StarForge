---
name: legacy-code
description: Work safely in old, messy or unfamiliar codebases - understanding code you didn't write, adding features without breaking things, gradual modernization. Use when taking over a project or fixing code with no tests or docs.
license: MIT
---
# Working with legacy / unfamiliar code

## Understand first
1. Run it. Find how to build/start it; write the steps down (they become the README).
2. Map it: entry points, main modules, data storage, external services. Sketch the flow of one main feature end to end.
3. Read the git history of the area you'll touch (`git log -p --follow file`) to learn why it is the way it is.
4. Search before assuming: where is this function called, what writes this field?

## Change safely
- Characterization tests: capture current behaviour (even weird) before changing it.
- Smallest possible change for the task; resist rewriting the world.
- Seams: introduce a function/interface at the boundary you need, put new code behind it.
- Strangler pattern for modernization: new code path for new features, migrate old parts one by one, delete old code when unused.
- Keep behaviour changes and refactors in separate commits.

## Red flags to handle carefully
Global state, copy-pasted logic (fix all copies), magic numbers, silent catches, hidden side effects in getters, code that depends on timing.

## Leave it better
Add the missing README/run instructions, a test for what you touched, and remove dead code you proved unused. Note known issues you found but didn't fix.
