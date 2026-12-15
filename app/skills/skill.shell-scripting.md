---
name: shell-scripting
description: Write robust shell scripts and terminal commands - Bash on Linux/macOS and PowerShell on Windows - for automation, setup, builds and server admin. Use for any script or command-line task.
license: MIT
---
# Shell scripting

## Pick the right shell
- Windows -> **PowerShell** (`.ps1`, plus a `.bat` wrapper with `-ExecutionPolicy Bypass` for double-click). Linux servers -> **Bash**.
- If it's longer than ~100 lines or needs real data structures, write Python instead.

## Bash
- Start with `#!/usr/bin/env bash` and `set -euo pipefail`.
- **Quote every variable**: `"$file"`, `"${array[@]}"`. Use `[[ ... ]]` for tests and `$(...)` for command substitution.
- Use functions with `local` variables. Use a `main "$@"` pattern for longer scripts.
- Use `mktemp` for temp files, and `trap 'rm -f "$tmp"' EXIT` for cleanup.
- Check that a tool exists: `command -v jq >/dev/null || { echo "jq missing" >&2; exit 1; }`.
- Errors go to stderr (`>&2`), with a non-zero exit code.
- Lint with `shellcheck`.

## PowerShell
- `$ErrorActionPreference = "Stop"` at the top. Use `try/catch` around things that can fail.
- Use `Join-Path`, `Test-Path`, `New-Item -Force` and `$PSScriptRoot` for paths relative to the script.
- Native exes (`git`, `curl.exe`, `npm`) don't throw: check `$LASTEXITCODE` after them. In Windows PowerShell 5.1, `2>&1` on a native command with `Stop` throws on any stderr output, so set `Continue` temporarily.
- Use `curl.exe` (not the `curl` alias) or `Invoke-WebRequest -UseBasicParsing`.
- Use approved verbs for functions (`Get-`, `Set-`, `Install-`...) and `param()` blocks with types.

## Both
- Make scripts **idempotent**: safe to run twice (check before creating, skip if done, resume downloads).
- Confirm before destructive actions (`rm -rf`, `Remove-Item -Recurse`, overwriting configs). Back up configs before editing them.
- Print what you're doing in short steps, plus a clear "done" or error at the end.
- Never hardcode secrets. Read them from env vars or a file excluded from git.
