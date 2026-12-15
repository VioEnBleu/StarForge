---
name: react-patterns
description: Write good React (18/19) components - state placement, hooks, effects, data fetching, forms, performance, folder structure. Use for any React or Next.js front-end work.
license: MIT
---
# React patterns

## State
- Keep state as **low** as possible and **minimal**: derive everything else during render (`const total = items.reduce(...)`), don't copy props into state.
- Lift state up only to the nearest common parent. For app-wide state: context for rarely-changing values (theme, user), a store (Zustand/Jotai/Redux Toolkit) for frequently-changing shared state.
- Server data is not app state: use TanStack Query / SWR / framework loaders (caching, refetch, loading/error states).

## Effects
- `useEffect` is for syncing with **external** systems (subscriptions, DOM APIs, timers). Not for deriving data or reacting to events - do that in the event handler.
- Always clean up (unsubscribe, clearInterval, abort fetch with AbortController).
- Correct dependency arrays; don't silence the lint rule.

## Components
- Small, one job, props typed with TS. Composition (`children`, slots) over boolean prop explosions.
- Lists: stable `key` from data id, never the index if items reorder.
- Controlled inputs for forms with validation; React Hook Form + zod for anything non-trivial.
- Error boundaries around risky subtrees; Suspense for lazy/async parts.

## Performance (only after measuring with the Profiler)
- Avoid creating new objects/functions passed to memoized children; `useMemo`/`useCallback`/`memo` where it measurably helps (React Compiler may do this automatically if enabled).
- Virtualize long lists (TanStack Virtual). Code-split routes with `lazy()`.

## Next.js (App Router)
Server Components by default; `"use client"` only for interactivity. Fetch on the server, mutate with Server Actions, validate input server-side. Keep secrets server-only.
