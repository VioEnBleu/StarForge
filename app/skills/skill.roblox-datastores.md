---
name: roblox-datastores
description: Save Roblox player data reliably - DataStoreService, ProfileStore/ProfileService, session locking, retries, migrations, data loss prevention. Use for any Roblox saving/loading.
license: MIT
---
# Roblox DataStores

## Use a proven library
**ProfileStore** (successor of ProfileService) handles session locking, auto-save, retries and BindToClose. Use it unless there's a strong reason not to.

## If writing it yourself
- One key per player (`"Player_" .. userId`), one table with a `Version` field.
- Load on join with `pcall` + retries/backoff; if loading fails, **don't** let the player play with empty data that later overwrites the real save - kick or retry.
- **Session lock**: store `ActiveSession = {jobId, time}`; refuse/steal-after-timeout when another server holds it, to prevent dupes.
- Save with `UpdateAsync` (not SetAsync), on leave, every 2-5 minutes, and in `game:BindToClose` (with a wait so saves finish, max ~30 s total).
- Respect budgets (`GetRequestBudgetForRequestType`); queue saves.
- Never save Instances - only plain data (numbers, strings, booleans, tables). Keep under the size limit; compress big arrays.

## Schema & migrations
Default template table; on load, reconcile missing fields from the template; `Version` + migration functions (`v1 -> v2`) applied in order.

## Anti-dupe / economy
- Trades and purchases: change both inventories in one server-side operation, save immediately, log it.
- Developer products: `ProcessReceipt` must be idempotent (store processed purchase ids in the profile) and return `PurchaseGranted` only after the data is saved.

## Ordered stats
OrderedDataStore for leaderboards only (numbers), updated periodically - not every change. MemoryStoreService for cross-server short-lived data (matchmaking, queues).
