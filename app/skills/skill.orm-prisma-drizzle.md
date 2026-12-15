---
name: orm-prisma-drizzle
description: Use ORMs and query builders well - Prisma, Drizzle, SQLAlchemy, TypeORM/Exposed - schema, migrations, relations, transactions, avoiding N+1. Use when the project talks to a DB through an ORM.
license: MIT
---
# ORMs (Prisma / Drizzle / SQLAlchemy ...)

## General
- Schema in code is the source of truth; generate migrations from it and commit them. Review generated SQL for destructive changes.
- Load relations explicitly and only when needed: Prisma `include/select`, Drizzle relational queries `with`, SQLAlchemy `selectinload`/`joinedload`. Watch for N+1 in loops.
- Select only needed fields for lists (`select` in Prisma, column lists in Drizzle).
- Transactions for multi-step writes: Prisma `$transaction`, Drizzle `db.transaction(async tx => ...)`, SQLAlchemy `with session.begin():`.
- Use the ORM's escape hatch (raw SQL) for complex reports - with parameters, never string concat.
- One client/engine per process (reuse it; don't create per request). In serverless/dev hot-reload, cache it on `globalThis`.

## Prisma
`prisma migrate dev` (dev) / `prisma migrate deploy` (prod). `prisma generate` after schema changes. Use `@@index`, `@unique`, `onDelete`. Decimal for money.

## Drizzle
Schema in TS (`pgTable`, `sqliteTable`), `drizzle-kit generate` then `migrate`. Types inferred with `typeof table.$inferSelect`.

## SQLAlchemy 2.x
Typed `Mapped[...]` models, `select()` style queries, Alembic for migrations (`alembic revision --autogenerate`, review it), session per request.

## Data safety
Soft delete only if you really need restore; otherwise FK constraints + cascades chosen deliberately. Seed scripts for dev data.
