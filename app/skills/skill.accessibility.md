---
name: accessibility
description: Make interfaces accessible - keyboard navigation, screen readers, ARIA, focus management, contrast, forms. Use when building UI components or reviewing a front-end.
license: MIT
---
# Accessibility (a11y)

## Semantics first (90% of the work)
- Clickable = `<button>` (action) or `<a href>` (navigation). Never `div onClick`.
- Headings in order (`h1` once, then `h2`...). Landmarks: `header`, `nav`, `main`, `footer`.
- Every input has a `<label for>` (or `aria-label` if visually hidden). Group radios with `fieldset`+`legend`.
- Images: meaningful `alt`; decorative -> `alt=""`. Icon-only buttons need `aria-label`.
- Lists are `ul/ol`, tables have `th` with `scope`.

## Keyboard
- Everything usable with Tab / Shift+Tab / Enter / Space / Esc / arrows.
- Visible focus: `:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }`. Never `outline: none` without a replacement.
- Modals: move focus in on open, trap Tab inside, Esc closes, return focus to the trigger on close. Use `<dialog>` or the library's dialog.
- Menus/tabs/listboxes: arrow-key navigation, `aria-expanded`, `aria-selected`, `role` as per WAI-ARIA patterns (or use a headless lib: Radix, Headless UI, Bits UI, Melt).

## ARIA rules
- No ARIA is better than wrong ARIA. Use native elements first.
- Live updates (toasts, form errors): `aria-live="polite"` region.
- Errors: `aria-invalid="true"` + `aria-describedby` pointing to the message.

## Visual
- Contrast: text 4.5:1, large text/icons 3:1. Don't convey meaning with color alone (add icon/text).
- Touch targets >= 44x44 px. Zoom to 200% must not break layout.

## Check
Tab through the whole page; run axe DevTools / Lighthouse a11y; try a screen reader (NVDA on Windows) on the main flow.
