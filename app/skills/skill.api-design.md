---
name: api-design
description: Design and implement HTTP/REST or WebSocket APIs - routes, request validation, errors, auth, pagination, versioning. Use when building or changing a backend API.
license: MIT
---
# API design

## Resources and routes
- Use nouns and plural names: `GET /users`, `GET /users/{id}`, `POST /users`, `PATCH /users/{id}`, `DELETE /users/{id}`. Nest one level at most (`/users/{id}/orders`).
- Use the methods for their meaning: GET reads only (safe, cacheable), POST creates or triggers actions, PUT replaces, PATCH updates partially, DELETE removes. PUT and DELETE should be idempotent.
- JSON keys in one case everywhere (camelCase or snake_case - follow the project). Dates in ISO 8601 UTC.

## Status codes
`200` ok, `201` created (+ the resource), `204` no content, `400` invalid input, `401` not authenticated, `403` not allowed, `404` not found, `409` conflict, `422` validation failed (if the project uses it), `429` rate limited, `500` server bug.

## Errors - one shape everywhere
```json
{ "error": { "code": "INSUFFICIENT_FUNDS", "message": "Balance is 20, need 50", "details": {} } }
```
Never leak stack traces, SQL or internal paths to clients. Log them server-side with a request id.

## Validation and security
- Validate **every** input (body, query, params, headers) against a schema. Reject unknown fields for writes.
- Check authentication, then **authorization per resource** ("does this user own order 42?"). Missing ownership checks (IDOR) are the #1 API bug.
- Rate-limit auth and expensive endpoints. Put size limits on bodies and uploads.
- Use parameterized queries only. Never build SQL, shell commands or file paths from input.

## Lists
Paginate from day one: `?limit=50&cursor=...` (cursor) or `?page=&pageSize=`, with a max limit. Return `nextCursor`. Offer filtering/sorting with allow-listed fields only.

## Evolution
Additive changes are free (new fields, endpoints). For breaking changes, use a new version (`/v2/...`) or a deprecation period. Document every endpoint (OpenAPI if the framework generates it).

## WebSockets / realtime
Use typed message envelopes `{ "type": "...", "data": {...} }`. Authenticate on connect, validate every message, plan for reconnects and missed messages.
