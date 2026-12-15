---
name: fullstack-architecture
description: Design full-stack apps end to end - choosing stack, frontend/backend split, API contracts, auth, data flow, deployment for small teams and solo devs. Use when starting or restructuring a web app or SaaS.
license: MIT
---
# Full-stack architecture (solo / small team)

## Default stack choices (boring, productive)
- **Meta-framework** when UI + API live together: SvelteKit or Next.js (server routes, SSR, form actions). One repo, one deploy.
- **Separate API** when multiple clients (web + bot + game + mobile): FastAPI or Fastify/Hono + a SPA/SSR front.
- DB: PostgreSQL (or SQLite for single-server apps - it's enough for a lot). ORM: Drizzle/Prisma (TS), SQLAlchemy (Py).
- Cache/queue when needed: Redis/Valkey. Files: S3-compatible (MinIO self-hosted, R2).
- Auth: library-based sessions (+ Discord OAuth if your users live on Discord).

## Boundaries
- Typed API contract shared by front and back: same zod schemas in a shared package, OpenAPI generated types, or tRPC/oRPC in TS-only stacks.
- Business logic in services, not in route handlers or UI components.
- Front-end never talks to the DB or holds secrets.

## Data flow
Read: server loads data -> render (SSR) -> client cache for interactions. Write: form/mutation -> validate on server -> DB transaction -> return new state -> invalidate client cache.

## Ops from day one
Env-based config, migrations, structured logs, error tracking, health endpoint, automated backups, one-command dev start (`docker compose up` for DB/Redis), CI that builds and tests.

## Grow later
Monolith first. Split out a service only when there's a real reason (different scaling, different language, team boundary). Add queues when requests get slow, caching when reads get hot.
