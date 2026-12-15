---
name: websockets-realtime
description: Build real-time features - WebSockets, Server-Sent Events, Socket.IO, live dashboards, chat, presence, multiplayer state sync. Use when data must update live without refresh.
license: MIT
---
# Real-time (WebSockets / SSE)

## Choose
- Server -> client only (live logs, notifications, progress, LLM streaming): **SSE** (EventSource) - simple, auto-reconnect, works over HTTP.
- Two-way, frequent (chat, multiplayer, collaborative editing, consoles): **WebSocket** (`ws`, native in Bun/Deno/FastAPI/Starlette, or Socket.IO for rooms + fallbacks).
- Occasional updates: polling every N seconds is fine and simpler.

## Protocol design
- Typed envelope: `{ "type": "chat.message", "id": "...", "data": {...} }`. Validate every incoming message (zod/pydantic).
- Version your messages; ignore unknown types instead of crashing.
- Server is the authority: clients send intents ("move left", "send message"), server validates and broadcasts results.

## Reliability
- Auth on connect (cookie or token in first message, not in the URL if avoidable). Re-check permissions for room joins.
- Heartbeat/ping every 20-30 s; drop dead connections.
- Client reconnect with exponential backoff + jitter; on reconnect, resync state (send last seen event id / fetch snapshot).
- Backpressure: don't flood slow clients; batch/throttle updates (e.g. 10-20 per second max for UI).
- Rate-limit messages per connection.

## Scaling
One process: in-memory rooms are fine. Multiple processes/servers: Redis pub/sub (or the Socket.IO Redis adapter) and sticky sessions behind the load balancer.

## Proxies
Nginx/Caddy need WebSocket upgrade headers and longer timeouts; SSE needs buffering disabled (`X-Accel-Buffering: no`).
