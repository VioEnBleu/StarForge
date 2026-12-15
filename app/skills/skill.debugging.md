---
name: debugging
description: Systematically find and fix bugs, crashes, wrong output, hangs or flaky behaviour in any language. Use when something doesn't work and the cause isn't obvious.
license: MIT
---
# Debugging

## Rule zero
Don't guess and patch. A fix without a known cause is a new bug waiting to happen.

## Process
1. **Reproduce.** Get the exact command, input and output. Write down: expected vs actual. If it can't be reproduced, add logging first.
2. **Read the full error.** Read the whole stack trace, not just the last line. Find the first frame that is in *our* code, then open that file at that line.
3. **Locate.** Narrow it down until you can point at one line:
   - add temporary logs/prints with values and types around the suspected spot;
   - bisect: comment out or skip half, see which half breaks (`git bisect` if it used to work);
   - minimize the input until it's the smallest case that still fails.
4. **Explain the cause** in one sentence before changing anything ("`user` is None because the cache returns before the DB load finishes"). If you can't explain it, keep locating.
5. **Fix the cause**, not the symptom. A `try/except: pass`, `if x is not None` sprinkled around, or a `sleep()` is almost never the real fix.
6. **Verify.** Run the original reproduction and confirm it's fixed. Run the tests. Add a regression test if the project has tests.
7. **Clean up** the temporary logs.

## Usual suspects
- Off-by-one, wrong index base (Lua is 1-based!), empty collection.
- None/nil/undefined that "can't happen" -> where does it come from?
- Async/timing: something used before it's ready, race between two handlers, missing `await`.
- Stale state: cache, old build output, server not restarted, wrong file edited, wrong environment/venv.
- Types/encoding: string vs number, int division, UTF-8 vs other encoding, `\r\n` vs `\n`.
- Config: wrong path, env var not set, different working directory.
- Versions: the library changed its API; check the installed version against the docs you're reading.

## Report
Cause (1 sentence) -> fix (what changed) -> how it was verified.
