---
name: regex-and-parsing
description: Write and debug regular expressions and parse text formats - logs, CSV, JSON, config files, scraping output. Use when extracting or validating data from text.
license: MIT
---
# Regex and parsing

## Pick the right tool first
- Structured formats have parsers: **JSON, CSV, XML/HTML, YAML, TOML, INI, URLs, dates** -> use the language's library (`json`, `csv`, `BeautifulSoup`/`lxml`, `URL`, `datetime`/`date-fns`), **not regex**.
- Regex is for: log lines, simple tokens, validation of simple formats, search/replace in code.

## Writing regex
- Anchor when validating: `^...$` (and use the full-match function: `re.fullmatch`).
- Be specific: `\d{4}-\d{2}-\d{2}` rather than `.*`. Prefer `[^"]*` over `.*?` inside delimiters.
- Use **named groups** for anything with several parts: `(?P<level>INFO|WARN|ERROR)` (Python) / `(?<level>...)` (JS/Java/.NET).
- Escape literal special characters: `. * + ? ( ) [ ] { } | \ ^ $`. Use the raw strings `r"..."` in Python.
- Use flags deliberately: case-insensitive, multiline (`^`/`$` per line), dotall.
- Avoid catastrophic backtracking: no nested quantifiers like `(a+)+` or `(.*)*` on untrusted input.
- For complex patterns, use verbose mode (`re.X`) with comments.
- **Lua/Luau patterns are not regex**: `%d`, `%a`, `%s`, `%w`, escape with `%`, no `|` alternation, no `{n}`. Use `string.match`/`gmatch`/`gsub`.

## Always test
Give 3-5 examples that must match and 2-3 that must not, then run them in code. Explain the regex piece by piece in one short line each.

## Parsing robustly
- Handle: empty lines, extra whitespace, `\r\n`, BOM, missing fields, quotes/escapes, unexpected values.
- Decide on bad lines up front: skip and count them, or fail with the line number. Never silently produce wrong data.
- Stream big files line by line instead of loading them whole.
