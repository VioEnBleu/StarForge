---
name: minecraft-fabric-mixins
description: Write Fabric mods with Mixins safely - injection points, MixinExtras, accessors, client/server split, compatibility. Use when a Fabric (or NeoForge) mod needs to change vanilla behaviour.
license: MIT
---
# Fabric mods & Mixins

## Prefer, in order
1. Fabric API events/callbacks (`ServerTickEvents`, `UseBlockCallback`, `ItemTooltipCallback`...).
2. Data-driven changes (tags, loot tables, recipes, worldgen JSON).
3. Mixins, as small and targeted as possible.

## Mixin rules
- Mixin classes live in their own package, listed in `<modid>.mixins.json` under `mixins` (common), `client` or `server`.
- Use the **least invasive** injector:
  - `@Inject(at = @At("HEAD"/"RETURN"/"TAIL"...), cancellable = true)` to add behaviour or cancel.
  - MixinExtras (bundled with Fabric Loader): `@WrapOperation` (wrap a call, compatible with other mods), `@ModifyExpressionValue`, `@ModifyReturnValue`, `@WrapWithCondition`. Prefer these over `@Redirect`/`@Overwrite`.
  - `@ModifyArg`/`@ModifyVariable` for single values.
  - **Avoid** `@Overwrite` and `@Redirect` (break other mods).
- `@Accessor`/`@Invoker` interfaces to reach private fields/methods (or access wideners for many).
- Method names/descriptors come from the project's mappings - look them up in the decompiled source (`genSources`), never guess. Use the Minecraft Development IntelliJ plugin to autocomplete targets.
- Unique names for added fields/methods (`modid$myField`) to avoid clashes; `@Unique` annotation.
- Keep mixins thin: call into your own static helper class with the logic.

## Client/server
Client-only classes (rendering, `MinecraftClient`/`Minecraft`) only in client mixins/entrypoints. Networking via Fabric's payload API (custom payload records + codecs); validate on the server.

## Debug
`-Dmixin.debug.export=true` to dump transformed classes; read crash reports for "Mixin apply failed" + the target.
