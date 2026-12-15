---
name: documentation
description: Write clear docs - README, setup guides, API docs, code comments, changelogs, AGENTS.md. Use when asked to document code or a project.
license: MIT
---
# Documentation

## README (in this order)
1. **Name + one sentence** saying what it is and who it's for.
2. Screenshot/GIF if it has a UI.
3. **Quick start**: copy-pasteable steps from zero to running (prerequisites with versions, install, configure, run). Test them.
4. **Configuration**: every env var/option with its default and an example. Ship a `.env.example`.
5. **Usage**: the main commands/features with examples.
6. Project structure (short tree) if it isn't obvious.
7. Development: how to test, lint and build. Contributing notes if public.
8. License.

## Code comments
- Comment **why**, not what. The code already says what.
- Good comments: non-obvious decisions, workarounds (with a link to the issue), invariants, units ("ms"), security notes.
- Docstrings on public functions: what it does, params, return, errors raised. Follow the language's format (Google/NumPy style, JSDoc/TSDoc, Javadoc, Luau `--[=[ ]=]` or `---`).
- Delete comments that are outdated or just restate code.

## API docs
Per endpoint/function: purpose, inputs (types, required, constraints), outputs, errors, plus one realistic example request/response.

## Changelog
Keep a Changelog style: version + date, then **Added / Changed / Fixed / Removed**, written for users, not as commit noise.

## AGENTS.md (for AI agents working on the repo)
Stack and versions, how to build/test/run, folder map, code conventions, things to never do (files not to touch, commands that are dangerous), and where the important logic lives.

## Style
Short sentences, active voice, second person ("Run...", "Set..."). Use code blocks for every command and path. Tables for options. No marketing fluff.
