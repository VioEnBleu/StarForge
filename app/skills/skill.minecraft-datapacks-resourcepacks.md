---
name: minecraft-datapacks-resourcepacks
description: Create Minecraft datapacks and resource packs - functions, advancements, predicates, loot tables, custom item models, textures, fonts, sounds, pack formats. Use for vanilla-compatible content without mods.
license: MIT
---
# Datapacks & resource packs

## Pack format
- `pack.mcmeta` with the right `pack_format` for the target version (it changes almost every release - check the wiki table) and description.
- Datapack: `data/<namespace>/...`; resource pack: `assets/<namespace>/...`. Use your own namespace, lowercase, no spaces.
- Folder names changed over versions (e.g. singular `function/`, `loot_table/` in recent versions) - match the target version.

## Datapacks
- Functions (`.mcfunction`): `load` and `tick` via `#minecraft:load`/`#minecraft:tick` tags. Keep tick functions cheap: use `execute if` early-outs, schedules, and advancements/predicates as triggers instead of polling everything every tick.
- Scoreboards for state, storage (`data modify storage`) for complex data, macros (`$`) for dynamic commands in recent versions.
- Custom items via item components (`custom_data`, `item_model`, `custom_name`...) in recent versions.
- Validate JSON with tools like misode's generators (loot tables, predicates, worldgen).

## Resource packs
- Item models/textures under `assets/<ns>/models` + `textures`, item model definitions in `assets/<ns>/items/` (recent versions) - older versions used `custom_model_data` overrides.
- Textures PNG, power-of-two sizes, animated via `.mcmeta`.
- Custom fonts/glyphs (`font/default.json` with bitmap providers) for UI icons in chat/titles.
- Sounds in `sounds.json` + `.ogg` files.

## Test
`/reload` (datapacks), F3+T (resource packs), check the log for parsing errors. Version-gate with overlays if supporting several versions.
