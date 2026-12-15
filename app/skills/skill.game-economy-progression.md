---
name: game-economy-progression
description: Design game economies and progression - currencies, sinks/sources, XP curves, loot tables, rarity, pricing, monetization balance. Use when designing levels, shops, rewards or balancing numbers.
license: MIT
---
# Economy & progression design

## Currencies
- Soft currency (earned by playing) + optional premium currency. Every **source** needs a **sink** (upgrades, consumables, cosmetics, repairs, taxes on trades) or inflation kills the economy.
- Track total currency created/destroyed per day; adjust rates with config, not code changes.

## Progression curves
- XP to next level: `base * level^exp` with exp 1.5-2.2, or hand-tuned tables. Early levels fast (minutes), later ones slower.
- Time-to-reward: something new every 5-15 minutes early, every session later.
- Mix progression types: levels, unlocks, collections, mastery, cosmetics, social status.

## Loot
- Weighted tables: `{item, weight}`; probabilities shown to players where required (and good practice).
- Pity systems for rare drops (guaranteed after N tries) to avoid frustration.
- Rarity tiers with consistent colors and clearly better/different items, not just +1%.

## Pricing
Price items relative to earning rate ("costs ~30 min of play"). Spreadsheet model: income/hour per stage vs costs of next upgrades.

## Monetization (fair)
Sell convenience/cosmetics/time-savers, not unbeatable power in PvP. No pay-to-win against other players. Clear what you buy. Respect platform rules (Roblox, Minecraft EULA for servers).

## Test
Simulate (script that plays N hours with average income), then playtest; watch where players quit (analytics funnels).
