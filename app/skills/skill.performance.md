---
name: performance
description: Make code faster or lighter - profiling, slow loops, slow queries, memory leaks, high CPU, laggy UI or games. Use when something is slow, laggy or uses too much memory.
license: MIT
---
# Performance

## Measure first
Never optimize on a hunch. Find the actual bottleneck:
- Python: `python -m cProfile -s cumtime app.py`, `py-spy`, or `time.perf_counter()` around the suspect parts.
- JS/Node: browser DevTools Performance tab, `node --prof`, `console.time`.
- Java: a profiler (VisualVM, JFR, async-profiler, Spark for Minecraft servers).
- Roblox: MicroProfiler (Ctrl+F6), Script Performance, `debug.profilebegin/profileend`.
- Databases: `EXPLAIN ANALYZE`, slow query log.
Write down the number before and after every change.

## Usual big wins (in order)
1. **Do less work**: skip work whose result isn't used, cache results that are expensive and reused, return early.
2. **Better algorithm/data structure**: replace a list lookup in a loop (O(n^2)) with a set/dict/map (O(n)). Sort once instead of in a loop.
3. **Fewer round trips**: batch DB queries, avoid N+1, bulk API calls, one big write instead of many small ones.
4. **Move it out of the hot path**: precompute at load, run it in the background, debounce/throttle frequent events.
5. **Avoid needless allocation** in hot loops: reuse buffers/tables/objects, no string concat in loops (join/builder).
6. **Concurrency** for I/O-bound work (async, thread pools). For CPU-bound work, use processes/workers. Measure, since it adds complexity.

## Memory leaks
- Things that grow forever: caches without limits, lists of history, event listeners/connections never removed, timers never cleared, objects kept by closures.
- Compare heap snapshots before/after repeating an action. What keeps growing is the leak.

## Games and UI
- Keep frame work small: nothing heavy per frame, pool objects instead of create/destroy, fewer draw calls/instances, don't update UI that didn't change.
- Web: avoid layout thrashing (reading and writing layout in loops), virtualize long lists, lazy-load images, split big bundles.

## Report
Bottleneck found (with the measurement) -> change -> new measurement. Mention any trade-off (memory vs speed, complexity).
