---
name: luau-roblox
description: Write, fix or review Roblox Luau code (server scripts, LocalScripts, ModuleScripts, Roblox UI, DataStores, remotes). Use for any Roblox or .luau/.lua file meant for Roblox Studio or Rojo.
license: MIT
---

# Luau for Roblox

## Before writing code
1. Find out where the code runs: **server** (Script in ServerScriptService), **client** (LocalScript / client folder) or **shared** (ModuleScript in ReplicatedStorage). If you can't tell, ask.
2. Read the files around it first: existing modules, naming style, how remotes and data are already handled. Match them.
3. Never invent an API. If you aren't sure that a class, property, method or event exists, say so and look it up (create.roblox.com/docs/reference/engine) rather than guess.

## Modern Luau (always)
- `--!strict` at the top of new files. Type function parameters and returns, and add `export type` for shared data shapes.
- Use `task.wait`, `task.spawn`, `task.defer` and `task.delay`. **Never** use `wait`, `spawn` or `delay` (deprecated).
- Get services with `game:GetService("Players")`, never `game.Players`.
- `Instance.new("Part")`: set the properties first and `Parent` **last**. Never use the second argument of `Instance.new`.
- Use `local` everywhere. No globals, no `_G` and no `shared` for state; use ModuleScripts.
- Use string interpolation `` `{name} has {n} coins` `` rather than `..` chains. Prefer `table.clear`, `table.freeze` and `table.find`.
- For array loops, use `for i, v in arr do` (generalized iteration). No `pairs`/`ipairs` is needed in new code.

## Client / server rules (security)
- **Never trust the client.** Every RemoteEvent or RemoteFunction handler on the server must validate: types (`typeof(x) == "number"`), ranges, ownership, cooldowns and distance checks.
- The server owns all game state: money, inventory, damage, cooldowns. The client only asks; the server decides.
- Don't use `RemoteFunction:InvokeClient` (a client can hang the server). Use RemoteEvents both ways instead.
- Put remotes in one folder in ReplicatedStorage, created by the server.

## Data
- DataStore calls can fail: always wrap them in `pcall` and retry with backoff. Use `UpdateAsync` for anything that can race, not `SetAsync`.
- Save on `Players.PlayerRemoving` **and** in `game:BindToClose`. Keep a session cache in a module and never read the DataStore on every change.

## Performance and cleanup
- Store every `:Connect()` that isn't attached to an instance's lifetime, and `:Disconnect()` it when finished (or use a Trove/Maid pattern if the project has one).
- Do no work in `RunService.Heartbeat` or `RenderStepped` that could be event-driven. Never create Instances every frame.
- Cache `FindFirstChild` results and avoid `WaitForChild` on the server for things the server created itself.
- Use `CollectionService` tags for behaviour that applies to many parts, instead of one script per part.

## Roblox UI
- Lay out with **Scale** for size/position and `UIAspectRatioConstraint` for shapes. Use Offset only for small fixed paddings.
- Use `UIListLayout`/`UIGridLayout` + `UIPadding` rather than positioning children by hand. Use `UICorner` and `UIStroke` for style.
- Avoid `TextScaled = true` on body text (sizes become inconsistent). Use a fixed `TextSize` with `UITextSizeConstraint`, or use it only for big titles.
- Animate with `TweenService` (0.15–0.3 s, `Quad`/`Quint` Out). Every button needs hover and press feedback.
- Test on phone-sized screens: `ScreenGui.IgnoreGuiInset` and safe areas matter.

## Finish every change by
1. Running the checks if they're available: `luau-lsp analyze` (with Roblox definitions), `selene .`, `stylua --check .`. Fix what they report.
2. Saying in two or three lines what changed, where it runs (server/client) and anything to test in Studio.
