---
name: error-handling-logging
description: Design error handling and logging - exceptions vs result types, user-facing errors, structured logs, log levels, crash reporting. Use when code fails silently, crashes badly, or logs are useless.
license: MIT
---
# Error handling & logging

## Errors
- Fail **loudly and early** on programmer errors (bad state, impossible cases): assert/throw.
- Handle **expected** failures where you can do something useful (retry, fallback, user message). Otherwise let them propagate to one top-level handler.
- Never swallow: no empty catch, no `except: pass`. If ignoring on purpose, comment why and log at debug.
- Add context when re-throwing (`cause`/`from err`): what were we doing, with which id.
- Domain errors as types (`NotFoundError`, `PermissionError`, `ValidationError`) mapped once to HTTP codes/user messages.
- User-facing messages: what happened + what to do, no stack traces or internal details. Include a reference id that matches the logs.
- Cleanup always runs: finally / with / try-with-resources / defer.

## Logging
- Structured (JSON or key=value) with: timestamp, level, message, request/job id, user id, relevant ids. Libraries: pino, structlog/loguru, SLF4J+Logback, Roblox: your own logger module with levels.
- Levels: `debug` (dev detail), `info` (business events: started, user created), `warn` (unexpected but handled), `error` (failed operation, needs attention). Don't log everything at info.
- Log once, where handled - not at every layer.
- Never log passwords, tokens, full card data, private messages.
- Rotate log files; centralize if several services (Loki, Better Stack, ELK).

## Crash reporting
Sentry (or GlitchTip self-hosted) for apps/bots/sites; unhandled rejection/exception handlers that log and exit cleanly (let the supervisor restart).
