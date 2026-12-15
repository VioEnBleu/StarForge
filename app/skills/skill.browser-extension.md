---
name: browser-extension
description: Build browser extensions (Manifest V3) - Chrome/Firefox, content scripts, service workers, popup/options pages, messaging, storage, permissions. Use for any browser extension.
license: MIT
---
# Browser extensions (MV3)

## Structure
- `manifest.json` (MV3): `name`, `version`, `action` (popup), `background.service_worker`, `content_scripts`, `permissions`, `host_permissions`, `options_page`.
- Use a framework/tooling to save time: WXT or Plasmo (TS, hot reload, cross-browser builds).

## Pieces
- **Service worker** (background): event-driven, can be killed anytime - no long-lived globals; persist state in `chrome.storage`; use `chrome.alarms` instead of setInterval.
- **Content scripts**: run in pages, isolated JS world; talk to the background via `chrome.runtime.sendMessage` / ports. To touch page JS, inject a script into the main world (`world: "MAIN"`).
- **Popup / options**: normal HTML/React/Svelte pages; short-lived (popup closes on blur).
- **Storage**: `chrome.storage.local` (big), `sync` (small, synced). Async API.

## Rules
- Minimal permissions; prefer `activeTab` + optional host permissions requested at runtime.
- No remote code execution (MV3 forbids remotely hosted code); bundle everything.
- Sanitize anything inserted into pages (no innerHTML with page data); use Shadow DOM for injected UI to avoid CSS clashes.
- Firefox: `browser.*` promises (use `webextension-polyfill` or WXT), `browser_specific_settings.gecko.id`.

## Ship
Test as unpacked extension, check the extension's service worker console for errors, zip the build for the Chrome Web Store / AMO with a privacy policy if you handle data.
