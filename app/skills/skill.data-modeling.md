---
name: data-modeling
description: Model data for apps and games - entities, relations, ids, normalization, JSON vs tables, game save formats, versioning schemas. Use when designing what data to store and how.
license: MIT
---
# Data modeling

## Steps
1. List the **entities** (User, Server, Item, Order, Guild...) and their key attributes.
2. Relations: one-to-many (user -> servers), many-to-many (users <-> guilds via a join table with its own attributes like role), one-to-one (rare - often just columns).
3. Identity: surrogate ids (bigint/UUIDv7/ULID); natural keys (email, Discord id, Roblox userId) as unique columns.
4. What's queried together and how often -> indexes, maybe denormalized read models later.

## Rules
- Store facts, derive the rest (store `price` and `quantity`, compute `total` - unless you need the historical total: then store it on purpose).
- Money as integer cents/`numeric`; time as UTC timestamps; enums as constrained strings.
- History/audit: append-only events table for important changes (purchases, bans, trades) - invaluable for support and anti-cheat.
- Soft delete only where restore is needed; otherwise real deletes + FK rules.
- JSON columns for truly flexible/unstructured data (settings blobs), not to avoid designing tables.

## Game/save data (DataStores, files)
- One versioned document per player: `{ Version, Currency, Inventory = {...}, Stats = {...}, Settings = {...} }`.
- Inventory as list of `{ id, itemId, qty, meta }` (unique instance ids for non-stackable items) rather than dozens of fixed fields.
- Migrations per version, defaults for new fields, size limits in mind.

## Check
Walk through the main user stories and confirm each can be answered with simple queries; look for data that would be duplicated or impossible to update consistently.
