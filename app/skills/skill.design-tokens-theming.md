---
name: design-tokens-theming
description: Create a design system foundation - color palettes, CSS variables, dark/light themes, spacing/type scales, brand theming. Use when starting a UI, adding dark mode or making styles consistent.
license: MIT
---
# Design tokens & theming

## Layers
1. **Primitive tokens**: raw values. `--gray-50..950`, `--violet-500`, `--space-1..12`, `--radius-sm/md/lg`, `--font-sans/mono`.
2. **Semantic tokens**: meaning, used by components. `--bg`, `--bg-elevated`, `--fg`, `--fg-muted`, `--border`, `--accent`, `--accent-fg`, `--danger`, `--success`, `--warning`, `--focus-ring`.
Components use **only semantic tokens** -> themes swap semantic values only.

## Building a palette
- Neutral scale of 11 steps (50->950), slightly tinted toward the brand hue (not pure gray).
- Accent scale from one brand color; use ~500/600 for solid buttons, 50/100 for subtle backgrounds.
- Prefer OKLCH for consistent lightness steps: `oklch(62% 0.19 290)`.
- Check contrast of `--fg` on `--bg`, `--accent-fg` on `--accent` (>= 4.5:1).

## Dark mode
- Don't just invert. Dark bg ~ `oklch(16-20% ...)` not pure black; elevated surfaces get *lighter*, not shadowed.
- Desaturate accents slightly in dark; reduce pure-white text to ~92% lightness.
```css
:root { --bg: oklch(99% 0.005 290); --fg: oklch(20% 0.02 290); }
[data-theme="dark"] { --bg: oklch(18% 0.02 290); --fg: oklch(93% 0.01 290); }
@media (prefers-color-scheme: dark) { :root:not([data-theme="light"]) { /* dark values */ } }
```
- Persist the user's choice (localStorage) and set it before paint (inline script in `<head>`) to avoid a flash.

## Scales
Spacing 4px base; type scale ~1.2-1.25 ratio; radius 2-3 values; shadows 3 levels. Document tokens in one file and never hardcode values in components.
