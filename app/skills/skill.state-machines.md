---
name: state-machines
description: Model behaviour with state machines - game states, AI/NPC behaviour, UI flows, connection states, order/payment flows. Use when logic has many flags and 'if' combinations or modes.
license: MIT
---
# State machines

## When
Many booleans that interact (`isLoading && !isError && hasData`), modes (menu/playing/paused/game over), entity behaviour (idle/chase/attack/flee), protocols (connecting/connected/reconnecting), workflows (draft/paid/shipped/refunded).

## How
1. List the **states** (exactly one active at a time).
2. List **events** that can happen.
3. Table of **transitions**: state + event -> next state (+ actions). Anything not in the table is ignored or an error.
4. Entry/exit actions per state (start timer on enter, cleanup on exit).

```ts
type State = "idle" | "loading" | "success" | "error";
const transitions: Record<State, Partial<Record<Event, State>>> = {
  idle:    { FETCH: "loading" },
  loading: { RESOLVE: "success", REJECT: "error" },
  error:   { RETRY: "loading" },
  success: { FETCH: "loading" },
};
```
- Data that belongs to a state lives with it (discriminated union: `{status:"error", message}`).
- Game AI: one state object per behaviour with `enter/update/exit`; transitions decided by conditions in `update`. Hierarchical states or behaviour trees when it grows.
- Libraries when complex: XState (JS), `transitions` (Python), or a tiny hand-written table.

## Benefits
Impossible combinations can't happen, every transition is explicit and testable, easy to draw/debug (log `from -> to (event)`).
