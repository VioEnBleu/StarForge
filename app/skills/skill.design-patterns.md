---
name: design-patterns
description: Apply useful design patterns pragmatically - strategy, observer/events, factory, adapter, command, repository, dependency injection, plugins. Use when structuring code for flexibility or replacing big if/else chains.
license: MIT
---
# Design patterns (pragmatic)

Use a pattern when it removes real pain, not to look professional.

- **Strategy** - interchangeable behaviours: map of handlers instead of a big `switch` (`const handlers = { pdf: exportPdf, csv: exportCsv }`). Perfect for item effects, payment providers, export formats.
- **Observer / events** - decouple "something happened" from "who cares": event emitters, signals, Flux, Bukkit events. Unsubscribe to avoid leaks.
- **Command** - actions as objects with `execute()`/`undo()`: undo/redo, input rebinding, replay, queued jobs.
- **Factory** - centralize creation when it involves config/validation (`createWeapon(config)`).
- **Adapter** - wrap a third-party API behind your own interface, so swapping providers (LLM backends, storage, payment) touches one file.
- **Repository** - data access behind functions (`users.findById`) so business logic doesn't know SQL/ORM/DataStore details; easy to fake in tests.
- **Dependency injection** - pass dependencies in (constructor/params) instead of importing globals; simple manual DI is enough.
- **Plugin/registry** - features register themselves (`registry.register("command", handler)`) - commands, modules, mod content.
- **Object pool** - reuse expensive objects (bullets, particles, connections).
- **State machine** - see the state-machines skill.

## Smells that call for one
Long if/else on a type string -> strategy/registry. Copy-pasted provider-specific code -> adapter. Hard to test because of globals -> DI/repository. Modules calling each other in circles -> events.
