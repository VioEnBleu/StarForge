---
name: minecraft-modding
description: Build or fix Minecraft Java mods and plugins (Fabric, NeoForge, Forge, Paper/Spigot) - blocks, items, entities, events, commands, networking, mixins, Gradle builds.
license: MIT
---

# Minecraft modding

## First, pin the facts (read the project, don't assume)
Read `gradle.properties`, `build.gradle(.kts)` and `fabric.mod.json` / `neoforge.mods.toml` / `plugin.yml` and note:
- the **Minecraft version**, the **loader** and its version, the **mappings** (Mojang official / Yarn / Parchment) and the **Java version**.

Then write them in one line at the top of your plan. APIs change a lot between versions: code for 1.20 often doesn't compile on 1.21.

## Never guess names
- Method and class names depend on the mappings and the version. If you aren't sure, **look them up** instead of inventing:
  - run `./gradlew genSources` (Fabric) or open the decompiled Minecraft sources in the project, and search them (`grep -r "class ItemStack" ...`);
  - or check the loader's docs/wiki for that version.
- Copy the patterns already used in the project (registration helpers, networking style).

## Loader basics
- **Fabric**: register in `ModInitializer#onInitialize`, client-only code in `ClientModInitializer` with the `client` entrypoint, events from Fabric API, mixins only when no event/API exists.
- **NeoForge**: use `DeferredRegister` for everything, mod event bus vs game event bus, `@EventBusSubscriber`, and data generation for models/recipes/tags/lang.
- **Paper/Spigot**: no Minecraft internals. Use the Bukkit/Paper API, run on the main thread (`BukkitScheduler`), and don't block it with I/O.

## Side safety
- Never reference client classes (`MinecraftClient`/`Minecraft`, rendering, screens) from common or server code: dedicated servers crash.
- The server owns the logic. Validate everything that arrives in network packets.

## Assets
- Resource paths are lowercase with no spaces: `assets/<modid>/models/item/...`, `textures/...`, `lang/en_us.json`. Prefer datagen when the loader has it.
- Every new block/item needs: registration, model JSON, texture, lang entry, and a loot table (blocks) and recipe if needed.

## Loop until it works
1. Make a small change.
2. Run `./gradlew build` (or `gradlew.bat build` on Windows) and **read the errors**. Fix the first error first.
3. For behaviour, `./gradlew runClient` / `runServer` and check the log in `run/logs/latest.log`.
4. Finish with: what changed, which files, and how to test in game.
