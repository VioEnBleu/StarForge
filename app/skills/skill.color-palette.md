---
name: color-palette
description: Create color palettes and pick colors for UIs, brands and games - harmony, contrast, semantic colors, gradients. Use when choosing colors or when a UI's colors feel off.
license: MIT
---
# Color palettes

## Build it
1. Pick a **brand hue** (and mood: saturated = energetic/playful, muted = calm/premium).
2. Generate an 11-step scale for it (50-950) with even perceived lightness - use OKLCH and keep chroma lower at extremes.
3. Build a **neutral** scale tinted toward the brand hue (chroma ~0.005-0.02).
4. Semantic colors: success (green), warning (amber), danger (red), info (blue) - each with a light background and a solid variant.
5. Optional secondary accent: complementary or analogous to brand, used rarely.

## Proportions
~60-70% neutrals (backgrounds), ~20-30% surfaces/text, ~5-10% accent. If everything is colorful, nothing stands out.

## Contrast
Text 4.5:1 minimum (3:1 for large). Check accent text on accent backgrounds. Test with a colorblind simulator.

## Gradients
- Same-hue or adjacent-hue gradients look premium; avoid rainbow and the generic purple->blue.
- Interpolate in OKLCH (`linear-gradient(in oklch, ...)`) to avoid muddy middles.
- Subtle noise/grain on large gradients prevents banding.

## Games
Readable silhouettes first; reserve saturated colors for gameplay-relevant things (enemies, pickups, interactables); consistent team/rarity colors; UI colors that don't clash with the world.
