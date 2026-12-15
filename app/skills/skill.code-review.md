---
name: code-review
description: Review code, a diff or a pull request for bugs, security problems, readability and maintainability. Use when asked to review, check, audit or improve existing code.
license: MIT
---
# Code review

## Order of importance
Review in this order, and don't bury a real bug under style comments:
1. **Correctness**: does it do what it claims? Edge cases: empty, null, huge, negative, unicode, concurrent calls, failure of external calls.
2. **Security**: untrusted input reaching queries, shell, file paths, HTML, eval; secrets in code; missing auth/permission checks.
3. **Data safety**: can it lose or corrupt data? Partial writes, no transaction, overwriting without backup, migrations.
4. **Error handling**: are errors caught where they can be handled, and surfaced (not swallowed)?
5. **Performance**: only real problems (N+1 queries, O(n^2) on big lists, work in hot loops, blocking I/O on main thread).
6. **Readability**: naming, function size, duplication, dead code, misleading comments.
7. **Style**: only if the project has a convention it breaks. Prefer pointing to the formatter/linter.

## How to write findings
For each finding:
- **Where** - file and line/function.
- **What** - the problem, concretely ("if `items` is empty, `items[0]` throws").
- **Why it matters** - the real consequence.
- **Fix** - a suggested change, with code when it's short.
Tag each one: **[bug]**, **[security]**, **[risk]**, **[suggestion]**, **[nit]**.

## Rules
- Verify before claiming: trace the code path. Say "possible" when you couldn't confirm.
- Don't rewrite the whole thing in your own style. Respect the existing design unless it's the problem.
- Say what's good too, in one line, if something is notably well done.
- End with a verdict: **ship**, **ship after fixes** (list them), or **needs rework** (why).
