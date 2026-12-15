---
name: discord-bots
description: Build Discord bots and integrations - discord.py, discord.js, slash commands, buttons/modals, embeds, permissions, webhooks, Rich Presence. Use for any Discord bot or app work.
license: MIT
---
# Discord bots

## Setup
- Find the library and version in the project (`discord.py` 2.x, `discord.js` v14+, `nextcord`, `py-cord`...). APIs differ: follow the one in use.
- The token lives in an env var / `.env`, never in code or git. If one leaks, reset it in the Developer Portal right away.
- **Intents**: enable only what's needed. `message_content`, `members` and `presences` are privileged: they must be turned on in the Developer Portal **and** in code.

## Commands
- Use **slash commands** (app commands), not prefix commands, for new features.
- Sync commands deliberately: to a test guild during development (instant), globally for release. Don't sync on every startup in loops.
- Respond within **3 seconds**: if work takes longer, `defer()` first, then send a followup.
- Use ephemeral replies for errors and personal info.
- Check permissions server-side: `default_member_permissions`, plus your own checks for roles and ownership. Never trust that a hidden button can't be clicked.

## Components
- Buttons/selects/modals: use `custom_id`s with a prefix and data (`shop:buy:123`). Validate the user and data on interaction.
- Views time out: handle `on_timeout` (disable the components). Use persistent views (fixed `custom_id`, `timeout=None`, re-registered on startup) for long-lived panels.

## Reliability
- **discord.py is asyncio**: never `time.sleep`, `requests` or heavy CPU in handlers. Use `asyncio.sleep`, `aiohttp`, `asyncio.to_thread`.
- Handle rate limits (the libs do it for you; don't spam edits in loops). Batch updates.
- Wrap handlers with error logging. Reply "something went wrong" to the user, and log the traceback.
- Store state in a DB (SQLite/Postgres), not in memory or JSON files edited concurrently.
- Organize features in cogs (discord.py) / command and event folders (discord.js).

## Embeds
Respect the limits: title 256, description 4096, 25 fields, 6000 characters total, 10 embeds per message. Use timestamps with `<t:unix:R>` formatting.
