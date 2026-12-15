---
name: rate-limiting
description: Protect APIs and bots with rate limiting and abuse prevention - token bucket, per-user/IP limits, login throttling, Discord/game command cooldowns. Use for public endpoints, auth, bots and expensive actions.
license: MIT
---
# Rate limiting & abuse prevention

## Algorithms
- **Token bucket** (bursts allowed, smooth average) - default choice.
- Fixed window (simple, bursty at edges), sliding window (accurate, more state).

## Keys
Per user id when authenticated, per IP otherwise (careful behind proxies: trust `X-Forwarded-For` only from your proxy), per API key, per route group. Stricter keys for expensive/sensitive routes.

## Typical limits (adjust)
- Login/password reset: 5/min per IP + per account, exponential backoff.
- Public API: 60-600/min per key. Expensive endpoints (LLM, exports): a few per minute.
- Bot commands / game remotes: cooldown per user per command (e.g. 2-5 s), global cap per guild/server.

## Implementation
- Single process: in-memory map with cleanup. Multiple: Redis (`INCR` + `EXPIRE`, or a Lua token bucket) or the framework plugin (`@fastify/rate-limit`, `slowapi`, `express-rate-limit` with Redis store).
- Respond `429 Too Many Requests` with `Retry-After`; bots/games: friendly "slow down" message.
- Edge protection (Cloudflare/Caddy/Nginx `limit_req`) for floods before they reach the app.

## Abuse signals
Many failed logins, many accounts per IP, identical payloads, impossible game actions (too fast/far) -> log, flag, throttle harder, then block.
