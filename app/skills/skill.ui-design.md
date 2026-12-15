---
name: ui-design
description: Design and build good-looking user interfaces - web pages, dashboards, app screens, landing pages, components (HTML/CSS/JS, React, Svelte). Use whenever the task is about how something looks or feels.
license: MIT
---

# UI design

## 1. Decide before coding
Write down, in 3–5 short lines, before any code:
- **Who** uses it and the one main thing they come to do. That action must be the most visible thing on screen.
- **A direction** that fits the subject: editorial, technical/brutalist, soft/friendly, luxury, retro, game-like... Pick one and commit. No generic "SaaS template" look.
- **Palette**: 1 neutral scale (background → text), 1 accent, plus semantic colors (success/warn/error). Define them as CSS variables.
- **Type**: at most 2 families. One with character for headings, one readable for text. Avoid defaulting to Inter/Roboto/Arial without a reason.

## 2. System
- **Spacing scale**: 4 · 8 · 12 · 16 · 24 · 32 · 48 · 64. Never use random values.
- **Type scale**: 12 · 14 · 16 · 20 · 24 · 32 · 48. Body text 16px, line-height 1.5, lines 60–75 characters max.
- **Radius**: one small (6px) and one large (12–16px), used consistently.
- **Depth**: borders or subtle shadows, not both everywhere.
- Create everything as tokens (`--space-4`, `--text-lg`, `--accent`) and reuse them.

## 3. Rules that make it look professional
- **Hierarchy through size, weight and color**, not through boxes around everything. Remove borders before adding them.
- **Alignment**: everything sits on a grid. Left-align text by default; center only short hero text.
- **Contrast**: body text at least 4.5:1 (WCAG AA). Grey-on-grey is the most common mistake.
- **States**: every interactive element has hover, focus-visible (keyboard ring), active and disabled. Lists and data views need empty, loading and error states.
- **Motion**: 150–250 ms, ease-out, only to explain change (open, move, appear). Respect `prefers-reduced-motion`.
- **Responsive**: design mobile (360px) and desktop (1280px+). Use flex/grid with `gap`, `clamp()` for type, no fixed widths on text.
- **Real content**: realistic names, numbers and text lengths, never "Lorem ipsum" or "Item 1".
- **Avoid AI-slop tells**: purple-blue gradients on everything, emoji as icons, glassmorphism with no purpose, identical card grids, everything centered.

## 4. Build
- Use semantic HTML (`button`, `nav`, `main`, `label` + `input`). Use an icon set (Lucide, Phosphor) as inline SVG, never emoji.
- Unless the project already uses a framework, write a single self-contained HTML file with `<style>` and `<script>` inside.
- Put dark mode in tokens (`prefers-color-scheme` or a toggle), not in duplicated CSS.

## 5. Check before saying it's done
Re-read your own code as a critic and fix:
- [ ] Is the main action obvious within 3 seconds?
- [ ] Do the spacing and font sizes come only from the scales?
- [ ] Does it hold at 360px wide? Do long text and empty data break the layout?
- [ ] Is contrast OK? Is focus visible? Do the buttons have states?
Then give a 2-line summary of the direction you chose and why.
