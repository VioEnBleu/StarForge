---
name: type-safety
description: Use static types effectively - TypeScript strict mode, Python type hints with mypy/pyright, Luau strict, generics, narrowing, discriminated unions, avoiding any. Use when adding types or fixing type errors.
license: MIT
---
# Type safety

## Principles
- Make illegal states unrepresentable: discriminated unions instead of many optional fields.
```ts
type Result = { ok: true; value: User } | { ok: false; error: string };
type Shape = { kind: "circle"; r: number } | { kind: "rect"; w: number; h: number };
```
- Types at boundaries come from **validation** (zod/pydantic/valibot) - parse external data, don't cast it.
- Narrow with checks (`typeof`, `in`, `instanceof`, discriminant `switch`) and exhaustive `switch` with a `never` default.

## TypeScript
- `strict: true`, `noUncheckedIndexedAccess: true` (catches undefined from arrays/records).
- No `any`; use `unknown` + narrowing. No `as` casts to silence errors (only after a real check). No `!` non-null assertions without reason.
- `satisfies` to check object literals while keeping precise types. `as const` for literal tuples/config.
- Infer from sources of truth: `z.infer<typeof schema>`, `typeof table.$inferSelect`, `ReturnType<...>`.
- Generics for reusable containers/functions; keep them simple.

## Python
- Type hints everywhere public; `pyright`/`mypy --strict` in CI. `TypedDict`/dataclasses/pydantic for structured dicts, `Literal` for fixed strings, `Protocol` for duck typing, `X | None` + explicit None checks.

## Luau
`--!strict`, `type` aliases for shared data (`export type Item = {id: string, price: number}`), typed function signatures, avoid `any`, use `typeof()` guards on remote inputs.

## Fixing type errors
Read the full error, fix the **source** of the wrong type (often a missing validation or wrong return type), not the symptom with a cast.
