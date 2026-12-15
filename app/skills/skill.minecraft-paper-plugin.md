---
name: minecraft-paper-plugin
description: Build Paper/Spigot/Bukkit server plugins - commands, events, schedulers, configs, Adventure text, persistence, permissions, Folia. Use for any Minecraft server plugin (not client mods).
license: MIT
---
# Paper plugins

## Setup
- Gradle (Kotlin DSL) + `paperweight-userdev` if you need NMS, otherwise just the `paper-api` dependency matching the server version. Java version per MC version (21 for recent).
- `plugin.yml` (or `paper-plugin.yml` for Paper-only features): name, version, main, api-version, commands/permissions.
- `run-paper` Gradle plugin for a test server: `./gradlew runServer`.

## Core rules
- **Main thread only** for world/entity/inventory access. I/O (DB, HTTP, files) async via `Bukkit.getScheduler().runTaskAsynchronously(...)`, then back with `runTask(...)`. On **Folia**, use region/entity schedulers instead.
- Text: Adventure `Component` + MiniMessage (`<gradient:#ff00ff:#00ffff>Title</gradient>`), never legacy `§` codes in new code.
- Commands: Paper's Brigadier command API (or a framework like Cloud/CommandAPI) with tab completion and permission checks.
- Events: `@EventHandler(priority = ..., ignoreCancelled = true)`, keep handlers fast, filter early.
- Config: `saveDefaultConfig()`, typed wrapper class, reload command that re-reads safely; messages in a separate configurable file.
- Data: PersistentDataContainer for small per-item/entity/chunk data; SQLite/MySQL via HikariCP for player data (async!), cache online players, save on quit + periodically.
- Permissions: `plugin.feature.action` naming, defaults in plugin.yml, LuckPerms-friendly.

## Performance
No heavy work every tick; spread work over ticks; avoid `getNearbyEntities` with big radii in loops; profile with **spark** (`/spark profiler`).

## Compatibility
Soft-depend on Vault/PlaceholderAPI/LuckPerms when integrating; check `isEnabled` before using. Shade + relocate libraries to avoid conflicts.
