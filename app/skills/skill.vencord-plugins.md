---
name: vencord-plugins
description: Write Vencord (Discord client mod) plugins - definePlugin, patches with find/replacement, settings, webpack finds, commands, context menus, Rich Presence. Use for Vencord/Discord client plugin development.
license: MIT
---
# Vencord plugins

## Basics
- Personal plugins go in `src/userplugins/<pluginName>/index.tsx` of your Vencord fork/clone; build with `pnpm build` (or `pnpm watch` while developing) and inject.
- Shape:
```tsx
import definePlugin, { OptionType } from "@utils/types";
import { definePluginSettings } from "@api/Settings";
const settings = definePluginSettings({
    enabled: { type: OptionType.BOOLEAN, description: "...", default: true },
});
export default definePlugin({
    name: "MyPlugin", description: "...", authors: [{ name: "Vio", id: 0n }],
    settings,
    start() { /* subscribe */ }, stop() { /* cleanup everything */ },
});
```
- Look at existing plugins in `src/plugins/` for the current APIs - they change; copy patterns from code that builds today.

## Patches
- `patches: [{ find: "unique string in the target module", replacement: { match: /regex/, replace: "$&;$self.myHook()" } }]`.
- `find` must be a stable, unique string from Discord's bundled code; `match` as narrow as possible; use `$self` to call your plugin, `\i` for minified identifiers.
- Patches break when Discord updates: keep them small, prefer APIs (flux events, context menu API, commands API) over patches when possible.

## Useful APIs
- Webpack finders: `findByPropsLazy`, `findComponentByCodeLazy`, `findStoreLazy` (lazy = safe at load time).
- Flux: `FluxDispatcher.subscribe("EVENT", handler)` / unsubscribe in `stop()`.
- Commands API (`/commands`), context menu patches, `showToast`, `Notices`.
- Rich Presence: dispatch `LOCAL_ACTIVITY_UPDATE` with an activity object (see the CustomRPC plugin for the format and asset uploading).

## Rules
Clean up in `stop()` (listeners, intervals, DOM). Never send messages/actions automatically on behalf of the user (self-bot behaviour violates Discord ToS). No token access.
