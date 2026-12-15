---
name: obs-overlays-streaming
description: Build streaming tools - OBS browser-source overlays, alerts, timers, chat widgets, Twitch/YouTube/Streamlabs integrations, OBS WebSocket control. Use for stream overlays and streamer tools.
license: MIT
---
# Stream overlays & tools

## Browser source overlays
- A web page with **transparent background** (`html, body { background: transparent; }`), fixed canvas size matching the OBS source (e.g. 1920x1080), no scrollbars (`overflow: hidden`).
- Real-time updates via WebSocket/SSE from your server (not polling every 100 ms).
- Big readable text with outline/shadow (overlays sit on any game background); fonts loaded locally.
- Animations with CSS/Motion; avoid heavy JS - OBS's browser runs alongside the game.
- Settings via URL query params (`?theme=dark&scale=1.2`) so one page serves several layouts.

## Integrations
- **Twitch**: EventSub (WebSocket transport for local tools) for subs, bits, follows, raids, channel points; chat via IRC/EventSub. OAuth with the minimum scopes.
- **Streamlabs / StreamElements**: their socket APIs for donations/alerts (tokens in server-side config, never in the overlay URL if it's shared).
- **YouTube**: Live Chat API (polling with the provided interval).
- **OBS WebSocket** (built into OBS 28+): switch scenes, toggle sources, start/stop recording from your tools.

## Timers (subathon etc.)
Server holds the authoritative end time; overlay displays `end - now` (don't decrement locally, it drifts); events add time server-side with an audit log; admin page to adjust/pause; survive restarts by persisting state.

## Test
Test inside OBS (browser source, "Shutdown source when not visible" off for persistent ones), check CPU usage, and simulate events with a test button.
