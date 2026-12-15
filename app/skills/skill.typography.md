---
name: typography
description: Choose and set typography for UIs and sites - font pairing, type scales, line height, readability, web font loading. Use when picking fonts or when text looks off.
license: MIT
---
# Typography

## Choosing fonts
- One family can do everything (variable fonts with many weights). Pairing: one display/heading font with character + one neutral text font.
- Good free options: Geist, Inter (very common - pick it deliberately), Manrope, Plus Jakarta Sans, DM Sans, Outfit, Space Grotesk (techy), Sora, Satoshi/General Sans (Fontshare), Fraunces/Instrument Serif (editorial), JetBrains Mono/Geist Mono (code).
- Match the mood: games/sci-fi -> geometric or condensed display; tools/dashboards -> neutral sans + mono for data; portfolio -> one expressive heading font.

## Scale & settings
- Base 16 px (UI) / 17-18 px (reading). Ratio 1.2-1.25: 12, 14, 16, 20, 24, 30, 36, 48, 60.
- Line-height: body 1.5-1.6, UI labels 1.3-1.4, headings 1.05-1.2.
- Measure: 55-75 characters per line.
- Weights: 400 body, 500-600 UI labels/buttons, 600-800 headings. Avoid 300 on small text.
- Headings: slight negative tracking (-0.01 to -0.03em); small caps/labels: positive tracking + uppercase sparingly.
- `font-variant-numeric: tabular-nums` for stats, timers, tables.

## Loading
Self-host WOFF2, subset to needed characters, preload the 1-2 critical files, `font-display: swap`, fallback stack with similar metrics.
