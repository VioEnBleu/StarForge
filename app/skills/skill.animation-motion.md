---
name: animation-motion
description: Add animations and transitions to UIs - CSS transitions/keyframes, Framer Motion/Motion, Svelte transitions, GSAP, page transitions, loading states. Use when something should move, appear or feel alive.
license: MIT
---
# Animation & motion

## Principles
- Motion explains change: something appeared, moved, opened, got selected. No motion without a reason.
- Durations: micro (hover/press) 100-150 ms; small UI (dropdown, toast) 150-250 ms; large (modal, page) 250-400 ms. Never > 500 ms for UI.
- Easing: entering = ease-out (`cubic-bezier(0.16, 1, 0.3, 1)`), leaving = ease-in, moving = ease-in-out. Avoid linear except spinners/progress.
- Exit faster than enter.
- Respect `@media (prefers-reduced-motion: reduce)` -> remove movement, keep opacity fades.

## Performance
- Animate only `transform` and `opacity` (GPU-friendly). Never animate `width/height/top/left/box-shadow` in loops; fake them with `scale`/pseudo-elements.
- `will-change: transform` only on elements about to animate, remove after.
- Long lists: stagger 20-40 ms per item, cap the total.

## Tools
- Plain CSS: `transition: transform .2s var(--ease-out), opacity .2s;` and `@keyframes` for loops.
- React: Motion (`motion.div`, `AnimatePresence` for exit animations, `layout` prop for layout changes).
- Svelte: built-ins `transition:fade|fly|scale`, `animate:flip` for list reorders.
- Complex timelines / scroll scenes: GSAP (+ ScrollTrigger).
- View Transitions API for page/state crossfades where supported.

## Patterns
- Button press: `active:scale-[0.97]`.
- Modal: backdrop fade + panel `scale(0.96)->1` + `opacity`.
- Skeleton loaders instead of spinners for content areas; spinners only for actions < 2 s.
- Number counters, progress bars: animate value with requestAnimationFrame or the library's spring.
