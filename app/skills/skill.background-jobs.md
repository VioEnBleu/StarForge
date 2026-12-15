---
name: background-jobs
description: Run background and scheduled work - job queues (BullMQ, Celery, RQ, arq), cron jobs, retries, long tasks off the request path. Use for emails, exports, processing, scraping, periodic tasks.
license: MIT
---
# Background jobs & scheduling

## When
Anything slow (> ~1 s), unreliable (external APIs, email), or periodic must not run inside the HTTP request. Request -> enqueue job -> return 202 + job id -> client polls/subscribes for status.

## Tools
- Node: BullMQ (Redis). Python: Celery (big), RQ/arq/Dramatiq (simpler), APScheduler for in-process schedules. Java: scheduled executors / Quartz. Small single server: a DB table as a queue + worker loop is fine.
- Cron-like: system cron/systemd timers, or the queue's repeatable jobs. Store times in UTC.

## Job design
- **Idempotent**: running twice must not double-charge/double-send. Use idempotency keys or check state before acting.
- Small payloads (ids, not whole objects); the worker loads fresh data.
- Retries with exponential backoff + max attempts; dead-letter (failed) queue you can inspect and replay.
- Timeouts per job; heartbeats for long jobs; progress updates for UI.
- Concurrency limits per job type (respect external API rate limits).

## Ops
- Log job id, type, duration, result; alert on growing failed queue.
- Graceful shutdown: finish or requeue current jobs.
- Don't schedule the same periodic job on every instance (use the queue's scheduler or a lock).
