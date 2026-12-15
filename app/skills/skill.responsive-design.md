---
name: responsive-design
description: Make UIs work on every screen size - mobile-first CSS, breakpoints, fluid type, responsive images, touch vs mouse. Use when a page must work on phones, tablets and desktops.
license: MIT
---
# Responsive design

## Method
1. Design and code **mobile first** (360 px wide). Then add breakpoints where the layout *breaks*, not at device names.
2. Typical breakpoints: 640, 768, 1024, 1280 px (match the project/framework).
3. Test at 360, 390, 768, 1024, 1440 and in between by dragging the window.

## Techniques
- Fluid type: `font-size: clamp(1rem, 0.9rem + 0.5vw, 1.25rem);` headings bigger range.
- Fluid layouts: grid `auto-fill/minmax`, flex-wrap, container queries for components.
- Max widths on content: text ~65ch, page container ~1200 px with side padding.
- Navigation: horizontal links on desktop -> menu button + drawer on mobile.
- Tables on mobile: horizontal scroll wrapper (`overflow-x:auto`) or stacked cards.
- Images: `max-width:100%; height:auto;`, `srcset`/`sizes` or the framework's image component, `loading="lazy"` below the fold, always set width/height (or aspect-ratio) to avoid layout shift.

## Touch vs mouse
- `@media (hover: hover)` for hover effects; never hide essential actions behind hover.
- Targets >= 44 px, spacing between tappable items.
- Inputs: right `type` (`email`, `tel`, `number`) and `inputmode` for the right keyboard; font-size >= 16 px to avoid iOS zoom.
- Safe areas on phones: `padding: env(safe-area-inset-*)`.

## Don't
Fixed pixel widths on containers, `100vh` on mobile (use `dvh`), text in images, horizontal scroll on the body.
