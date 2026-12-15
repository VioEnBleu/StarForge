---
name: node-backend
description: Build Node.js/Bun backends - Express, Fastify, Hono, project structure, validation, error handling, logging, graceful shutdown. Use for any JavaScript/TypeScript server.
license: MIT
---
# Node / Bun backends

## Framework
Use what the project has. New project: **Fastify** (fast, schemas, plugins) or **Hono** (tiny, runs on Node/Bun/edge). Express only if the team knows it.

## Structure
```
src/
  server.ts        # build app, register plugins/routes
  config.ts        # env parsed with zod, fail fast on missing vars
  routes/<resource>.ts
  services/        # business logic, no HTTP stuff
  db/              # client, schema, migrations
  lib/             # logger, errors, utils
```

## Rules
- TypeScript strict, ESM. Validate body/query/params on every route (zod / TypeBox / Fastify JSON schema).
- Central error handler: map known errors to status codes, log unknown ones with request id, return generic 500 message.
- Structured logging (pino) with request ids; never `console.log` in prod paths.
- Async everywhere; no sync fs/crypto in handlers. Always `await` or handle promises (no floating promises - enable the lint rule).
- Secrets from env; `.env.example` committed.
- Security: `helmet`-equivalent headers, CORS allow-list, body size limits, rate limiting on auth.
- Graceful shutdown on SIGINT/SIGTERM: stop accepting, finish in-flight, close DB/Redis.

## Dev loop
`tsx watch src/server.ts` (or `bun --watch`), `vitest` for tests (+ `supertest`/`app.inject()`), build with `tsc` or tsup.
