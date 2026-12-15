---
name: web-performance
description: Make websites load and run fast - Core Web Vitals (LCP, INP, CLS), bundle size, images, fonts, caching, lazy loading. Use when a site feels slow or before shipping a front-end.
license: MIT
---
# Web performance

## Measure
Lighthouse / PageSpeed Insights (lab), Chrome DevTools Performance + Network (throttled to "Fast 4G" + 4x CPU), real-user data if available. Targets: **LCP < 2.5 s, INP < 200 ms, CLS < 0.1**.

## LCP (main content shows late)
- Preload/prioritize the hero image (`fetchpriority="high"`, no lazy on it), serve AVIF/WebP at the right size.
- SSR/SSG the above-the-fold content; avoid client-only rendering for landing pages.
- Fast server/CDN, cache headers for static assets (`Cache-Control: public, max-age=31536000, immutable` on hashed files).

## CLS (things jump)
- Width/height or `aspect-ratio` on images, videos, ads, embeds.
- Fonts: `font-display: swap` + `size-adjust`/fallback metrics, or preload the main font file. Self-host fonts, subset them, WOFF2 only.
- Reserve space for banners/toasts; don't inject content above existing content.

## INP (interactions lag)
- Break long tasks (> 50 ms): yield with `await scheduler.yield?.()` / `setTimeout`, move heavy work to a Web Worker.
- Debounce inputs, virtualize long lists, avoid re-rendering the whole tree on each keystroke.

## Bundle
- Analyze (`vite-bundle-visualizer`, `source-map-explorer`). Remove heavy deps (moment -> date-fns/Intl, lodash -> native).
- Code-split routes and rarely used components; tree-shakeable imports.
- Third-party scripts: defer/async, load after interaction when possible.
