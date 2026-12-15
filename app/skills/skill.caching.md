---
name: caching
description: Add caching correctly - in-memory, Redis, HTTP cache headers, CDN, memoization, cache invalidation. Use when something is slow because it recomputes or refetches the same data.
license: MIT
---
# Caching

## Where
1. **HTTP/CDN**: static assets with hashed names -> `Cache-Control: public, max-age=31536000, immutable`. HTML -> `no-cache` (revalidate) or short max-age. APIs -> `ETag`/`Last-Modified` for conditional requests.
2. **App memory**: small, per-process, hot data (config, lookups). Use an LRU with max size + TTL (`lru-cache`, `functools.lru_cache`/`cachetools`, Caffeine for Java).
3. **Redis/Valkey**: shared between processes/servers, sessions, rate limits, expensive query results.
4. **Client**: TanStack Query/SWR caching, service worker for offline.

## Rules
- Cache only what's **expensive and reused**. Measure hit rate.
- Every entry has a **TTL**; memory caches have a **max size**.
- Keys include everything the result depends on: `user:42:inventory:v3`. Version prefix to invalidate all at once.
- Invalidation: on write, delete the affected keys (cache-aside). Prefer short TTL + delete-on-write over complex update logic.
- Stampede protection for hot keys: lock/single-flight or stale-while-revalidate.
- Never cache per-user data in shared/public caches (`Cache-Control: private`).
- Don't cache errors (or cache them for seconds only).

## Pattern (cache-aside)
```
value = cache.get(key)
if value is None:
    value = load_from_db()
    cache.set(key, value, ttl=300)
return value
```
