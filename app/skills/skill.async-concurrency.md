---
name: async-concurrency
description: Write correct async and concurrent code - async/await, promises, threads, race conditions, locks, cancellation, timeouts, parallel work. Use for async code, background workers, or bugs that happen 'sometimes'.
license: MIT
---
# Async & concurrency

## Async/await
- Every promise/coroutine is awaited or explicitly handled (no floating promises - enable the lint rule; Python: keep task references).
- Run independent work in parallel: `Promise.all` / `Promise.allSettled`, `asyncio.gather` / `TaskGroup`, Tokio `join!`. Sequential `await` in a loop is slow when items are independent.
- Limit concurrency for external calls (p-limit, `asyncio.Semaphore`) - don't fire 1000 requests at once.
- Timeouts on every network call; support cancellation (AbortController, task cancel, CancellationToken).
- Never block the event loop (sync file/crypto/CPU loops in Node, `time.sleep`/`requests` in asyncio) - offload to workers/threads.

## Shared state & races
- Prefer no shared mutable state: message passing, queues, immutable data.
- Check-then-act is a race (`if not exists: create`) - use atomic operations (DB unique constraints, `UPDATE ... WHERE`, compare-and-swap, locks).
- Locks: smallest scope, consistent order (avoid deadlocks), never hold across slow I/O if avoidable.
- Debounce/serialize per key (e.g. one save at a time per player).

## Games / engines
Roblox: `task.spawn/defer` run on the same thread scheduler - races come from yields (`task.wait`, DataStore calls) between check and act; re-check state after any yield. Minecraft: world access on the main thread only.

## Debugging "sometimes" bugs
Log with timestamps + ids around the suspected section, add artificial delays to widen the race window, write a test that runs the operation concurrently many times.
