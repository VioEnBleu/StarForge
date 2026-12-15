---
name: cli-tools
description: Build command-line tools - argument parsing, subcommands, output formatting, progress, colors, config files, exit codes, packaging (Python, Node, Rust, Go). Use when creating a CLI or script others will run.
license: MIT
---
# CLI tools

## Design
- `tool <command> [args] [--flags]`. Verbs for subcommands (`init`, `build`, `deploy`). Short + long flags (`-v/--verbose`), `--help` everywhere, `--version`.
- Sensible defaults; required inputs as positional args, options as flags.
- Read config from (in priority): flags > env vars > config file (`~/.config/tool/config.toml`) > defaults.
- **Dangerous actions**: confirm interactively, `--yes` to skip, `--dry-run` to preview.

## Output
- Human output to stdout, errors/logs to stderr. Exit code 0 = success, non-zero = failure (2 for usage errors).
- `--json` flag for machine-readable output. No colors when not a TTY or `NO_COLOR` is set.
- Progress bars/spinners for long tasks (rich/tqdm, ora/cli-progress, indicatif).
- Clear error messages: what failed + why + how to fix.

## Libraries
- Python: Typer or Click (+ rich for output). Node: commander/yargs or citty, chalk/picocolors. Rust: clap (derive). Go: cobra or stdlib flag.

## Distribution
- Python: `pyproject.toml` `[project.scripts]` -> `uv tool install` / pipx. Node: `bin` field in package.json, `npx`. Rust/Go: single binaries per OS from CI releases.
- Windows: test in PowerShell and cmd, paths with spaces, UTF-8 output.
