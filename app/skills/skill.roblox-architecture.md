---
name: roblox-architecture
description: Structure Roblox games - folders and services, ModuleScripts, client/server split, signals, state management, Rojo/Wally project layout. Use when starting or organizing a Roblox game codebase.
license: MIT
---
# Roblox game architecture

## Layout (Rojo)
```
src/
  server/   -> ServerScriptService   (Main.server.luau + services/)
  client/   -> StarterPlayerScripts  (Main.client.luau + controllers/)
  shared/   -> ReplicatedStorage/Shared (types, config, utils, shared modules)
```
- One bootstrap script per side that requires and starts modules in order. Everything else is ModuleScripts.
- **Services** (server) own a domain: DataService, CombatService, ShopService. **Controllers** (client) own UI/input/camera/effects.
- Shared config (items, prices, weapon stats) as frozen tables in `shared/`; server reads them as truth.

## Communication
- One `Remotes` folder created by the server; name remotes by intent (`RequestPurchase`, `PlayerStateChanged`).
- Client -> server: requests (validated server-side). Server -> client: state updates/events.
- Inside one side, modules talk via signals (a Signal module / GoodSignal) or direct calls - avoid BindableEvents spaghetti.
- Consider a networking lib (ByteNet, Zap, Red) for typed, compact remotes in bigger games.

## State
- Server keeps authoritative per-player state in a table; replicate needed parts to clients (attributes, ValueObjects, or a replication module).
- Clean up on `PlayerRemoving`; connections stored and disconnected (Trove/Janitor).

## Packages
Wally for dependencies (Trove, Signal, Promise, ProfileStore/ProfileService, Fusion/React-lua for UI). Pin versions.

## Code style
`--!strict`, types for shared data, small modules (< ~400 lines), no logic in random parts in Workspace; tag-based behaviours with CollectionService.
