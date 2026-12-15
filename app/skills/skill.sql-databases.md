---
name: sql-databases
description: Design schemas and write SQL or ORM code - PostgreSQL, MySQL/MariaDB, SQLite - including migrations, indexes, query performance and transactions. Use for any database work.
license: MIT
---
# SQL and databases

## Schema
- Every table has a primary key (`bigint` identity or UUID). Use singular or plural names consistently, snake_case.
- Use the right types: `timestamptz` for times (store UTC), `numeric`/integer cents for money, `boolean`, `text`; JSON only for truly unstructured data.
- Add `NOT NULL` by default, foreign keys with a chosen `ON DELETE`, `UNIQUE` constraints for real-world uniqueness (email, username), and `CHECK` for simple rules.
- Add `created_at` / `updated_at` where it's useful.
- Normalize first; denormalize later only for a measured reason.

## Migrations
- Every schema change goes in a migration file (the project's tool: Prisma, Drizzle, Alembic, Flyway, knex...). Never edit the prod schema by hand.
- Migrations should be safe on live data: add a nullable column -> backfill -> then add the NOT NULL constraint. For big tables, create indexes concurrently (Postgres).
- Never edit a migration that has already run somewhere; write a new one.

## Queries
- Use **parameterized queries only** (`$1`, `?`, named params). No string-built SQL with input, ever.
- Select only the needed columns. Avoid `SELECT *` in app code.
- Avoid N+1: one query with JOIN / `IN (...)` or the ORM's eager loading, not a query per row in a loop.
- Use transactions for multi-step writes that must succeed together. Keep them short.
- For counters and balances, do it atomically: `UPDATE ... SET coins = coins - 50 WHERE id = $1 AND coins >= 50`, then check the affected rows.

## Indexes
- Index foreign keys and the columns used in WHERE / JOIN / ORDER BY of frequent queries. Composite index column order follows the filters (equality first, then range/sort).
- Check slow queries with `EXPLAIN ANALYZE` (Postgres) / `EXPLAIN` before and after. Don't add indexes blindly: each one slows down writes.

## Safety
- Run destructive statements (`DELETE`, `UPDATE` without a narrow WHERE, `DROP`, `TRUNCATE`) only after showing them and getting a confirmation. Run a `SELECT` with the same WHERE first to check what it hits.
- Back up before migrations on real data.
