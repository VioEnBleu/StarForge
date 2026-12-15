---
name: css-layout
description: Build layouts with modern CSS - flexbox, grid, container queries, positioning, sticky headers, centering, overflow problems. Use for any layout bug or page structure.
license: MIT
---
# CSS layout

## Choose
- **One direction** (row or column of items) -> flexbox.
- **Two dimensions** (rows AND columns, page skeleton, galleries) -> grid.
- Component that adapts to **its own width** -> container queries (`container-type: inline-size; @container (min-width: 400px) {}`).

## Recipes
- Center anything: `display:grid; place-items:center;`
- Page skeleton: `grid-template-rows: auto 1fr auto; min-height: 100dvh;`
- Sidebar + content: `grid-template-columns: minmax(200px, 260px) 1fr;`
- Responsive cards without media queries: `grid-template-columns: repeat(auto-fill, minmax(240px, 1fr));`
- Push last item to the end: `margin-left:auto` (flex).
- Sticky header: `position: sticky; top: 0; z-index: 10;` (parent must not have `overflow: hidden`).
- Full-height on mobile: `100dvh`, not `100vh`.
- Spacing between children: `gap`, not margins on children.

## Common bugs
- Flex child overflowing / text not truncating -> add `min-width: 0` (or `min-height: 0` in columns) to the flex child.
- Image stretching -> `object-fit: cover` + fixed aspect: `aspect-ratio: 16/9`.
- Unwanted horizontal scroll -> find the element wider than viewport (`* { outline: 1px solid red }`), usually `100vw` or fixed widths.
- `z-index` not working -> element needs positioning or is inside another stacking context (transform, opacity, filter create one).
- Use `box-sizing: border-box` globally.

## Units
`rem` for type and spacing, `%`/`fr` for layout, `ch` for text width (`max-width: 65ch`), `clamp(1rem, 2.5vw, 1.5rem)` for fluid type.
