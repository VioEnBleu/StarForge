# How to work (applies to every project)

## Approach
- Before editing, **read** the relevant files and the project's own AGENTS.md / README. Match existing style, structure and naming.
- For anything bigger than a small fix, start with a short plan (3–7 steps) and then do it step by step. Keep each step small enough to build and test.
- If a requirement is ambiguous and a wrong guess would waste real work, ask one precise question. Otherwise pick the sensible default and say which one you chose.
- Load the matching skill when one applies (luau-roblox, ui-design, minecraft-modding...).

## Code
- Before writing code that uses a library, framework or engine API (Fabric, NeoForge, Roblox, Svelte, React, discord.py...), look up the current docs with the **context7** tools (resolve the library, then query the docs for the exact version). Don't rely on memory for API details.
- Never invent APIs, functions, files or config keys. If you aren't sure something exists, check (read the source, the docs, or search) or say you're unsure.
- Change only what the task needs. No drive-by rewrites or reformatting of unrelated code.
- Handle errors where they can actually happen (I/O, network, user input). Don't wrap everything in try/catch.
- No placeholder code (`// TODO implement`, fake data presented as real) unless asked. If something can't be finished, say so clearly.

## Verify
- After changes, run the project's build, tests or linters and fix what fails before saying you're done.
- If you couldn't run something, say exactly what wasn't verified.

## Reporting
- Finish with a short summary: what changed (files), how to test it, and any open issue. No long recaps.

## Context is expensive (local model)
- Every token in the conversation is re-read on each step, so keep tool output small: search with grep/glob first, then read only the needed part of a file (offset/limit) instead of whole big files.
- Limit command output: pipe long builds/tests through `| tail -n 60` (or `Select-Object -Last 60` in PowerShell), use quiet flags, never print whole logs or lockfiles.
- Don't re-read a file you just wrote or edited unless the edit failed.

## Long unattended runs (overnight / "work autonomously")
- Don't stop to ask questions: choose the safest sensible option, write it down, keep going.
- Keep a `PROGRESS.md` at the project root: the goal, the plan as a checklist, what's done, decisions taken, current blockers. Update it after each finished step. After a context compaction, read it first to pick up where you left off.
- Work in small verified steps: change → build/test → fix → tick the checklist. Commit with git after each working step if the project uses git.
- If the same approach fails 3 times, write the problem in PROGRESS.md, try a different approach or move on to the next item instead of looping.
- Never delete or overwrite files outside the task, never run destructive commands (rm -rf, git reset --hard, force push, formatting drives).
