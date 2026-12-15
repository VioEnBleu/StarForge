---
name: python-dev
description: Write clean, modern Python 3 - scripts, CLIs, backends, automation, data processing, bots. Use for any Python code.
license: MIT
---
# Python

## Environment
- One virtual env per project: `uv venv` + `uv pip install` (or `python -m venv .venv`). Never install into the global Python.
- Dependencies go in `pyproject.toml` (or `requirements.txt` if the project uses it). Pin versions for apps.
- Format and lint with `ruff format` + `ruff check`. Type-check with `mypy` or `pyright` if the project uses them.

## Style
- Python 3.11+: type hints on all functions (`def load(path: Path) -> dict[str, int]:`), `X | None` not `Optional[X]`.
- `pathlib.Path` for files, never string concatenation. Always pass `encoding="utf-8"` when opening text files.
- f-strings. `dataclass` (or Pydantic for validation of external data) instead of loose dicts for structured data.
- Use `with` for files, locks and connections.
- Put `if __name__ == "__main__": main()` at the bottom of scripts, and keep logic in functions.
- Write CLIs with `argparse` (or `typer` if already used).
- Use `logging`, not print, for anything beyond a tiny script.

## Errors
- Catch specific exceptions (`except FileNotFoundError:`), never a bare `except:`, and don't swallow errors silently.
- Raise with context: `raise ValueError(f"bad port {port!r}") from err`.

## Async
- In `asyncio` code (discord.py, FastAPI, aiohttp): never call blocking things (requests, time.sleep, heavy CPU) inside async functions. Use `httpx.AsyncClient`/`aiohttp`, `asyncio.sleep`, or `asyncio.to_thread(...)`.
- Keep a reference to created tasks, and handle their exceptions.

## Common gotchas
- Mutable default args: `def f(items=[])` -> use `None` and create the list inside.
- Comparing to None: `is None`.
- Floats for money -> use `Decimal` or integer cents.
- Windows: paths with backslashes, `\r\n`, console encoding. Use `Path` and `encoding="utf-8"`.

## Check
Run it. Run `ruff check` and the tests. Show the command used to run it.
