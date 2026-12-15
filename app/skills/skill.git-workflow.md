---
name: git-workflow
description: Use git correctly - commits, branches, merges, rebases, resolving conflicts, undoing mistakes, .gitignore, GitHub PRs. Use for any git or version-control task.
license: MIT
---
# Git workflow

## Safety first
- Run `git status` and `git diff` before every commit, and before anything destructive.
- **Never** run `push --force` on a shared branch, `reset --hard`, `clean -fd`, or delete a branch without saying so and getting a yes. Use `--force-with-lease` when a force push is really needed.
- Before risky operations, make a backup branch: `git branch backup/<name>`.
- Never commit secrets (.env, keys, tokens, credentials.json). If one was committed: rotate the secret; removing it from history alone is not enough.

## Commits
- One logical change per commit. Stage hunks selectively when a file mixes changes.
- Message: imperative summary <= 72 chars, blank line, then *why* if not obvious.
  - `Fix crash when inventory is empty`
  - `Add DataStore retry with exponential backoff`
- Use Conventional Commits (`feat:`, `fix:`, `refactor:`...) if the repo already uses them.

## Branches
- `main` stays working. Work on `feature/...`, `fix/...`.
- Update a feature branch: `git fetch` then `git rebase origin/main` (private branch) or `git merge origin/main` (shared branch).

## Conflicts
1. `git status` to list the conflicted files.
2. For each one, understand **both** sides. Read the commits (`git log --merge -p <file>`); don't just pick one.
3. Remove all markers (`<<<<<<<`, `=======`, `>>>>>>>`), then build/test **before** `git add` and `--continue`.
4. If it's going badly: `git merge --abort` / `git rebase --abort`.

## Undo cheatsheet
- Unstage: `git restore --staged <file>`
- Discard local changes to a file: `git restore <file>` (destructive: confirm first)
- Change the last commit (not pushed): `git commit --amend`
- Undo a pushed commit safely: `git revert <sha>`
- Find "lost" commits: `git reflog`

## .gitignore essentials
Dependencies (`node_modules/`, `venv/`, `.gradle/`), build output (`build/`, `dist/`, `out/`), env/secrets (`.env*`), IDE/OS junk (`.idea/`, `.vscode/` unless shared, `.DS_Store`, `Thumbs.db`), logs.
