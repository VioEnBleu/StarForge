---
name: tailwind-css
description: Style interfaces with Tailwind CSS (v3 and v4) - utility classes, theming, responsive and dark variants, component patterns. Use when a project uses Tailwind or asks for it.
license: MIT
---
# Tailwind CSS

## Detect the version first
- **v4**: `@import "tailwindcss";` in the main CSS, theme in CSS with `@theme { --color-brand: ...; }`, often no `tailwind.config.js`.
- **v3**: `@tailwind base; @tailwind components; @tailwind utilities;` + `tailwind.config.js` with `theme.extend`.
Never mix the two syntaxes.

## Rules
- Put design tokens in the theme (colors, fonts, radius, spacing extras), then use them: `bg-brand`, not `bg-[#7c3aed]` everywhere. Arbitrary values only for one-offs.
- Mobile-first: unprefixed = mobile, then `sm: md: lg: xl:`.
- Dark mode via the `dark:` variant; define it once (class strategy if there's a toggle).
- States: always add `hover:`, `focus-visible:ring-2 ring-offset-2`, `active:`, `disabled:opacity-50 disabled:pointer-events-none`.
- Class order (readable): layout -> box -> spacing -> typography -> color -> effects -> states. Use `prettier-plugin-tailwindcss` if present.
- Long repeated class lists -> extract a component (React/Svelte), not `@apply` everywhere. `@apply` only in small base styles.
- Conditional classes with `clsx`/`cn()` (+ `tailwind-merge` to resolve conflicts).
- Never build class names dynamically (`bg-${color}-500`): the compiler can't see them. Map to full class strings.

## Handy patterns
- Centered container: `mx-auto max-w-6xl px-4 sm:px-6`
- Card: `rounded-xl border border-zinc-200 bg-white p-6 shadow-sm dark:border-zinc-800 dark:bg-zinc-900`
- Stack: `flex flex-col gap-4`; grid: `grid gap-6 sm:grid-cols-2 lg:grid-cols-3`
- Truncate: `truncate` (one line) or `line-clamp-2`.
- Visually hidden label: `sr-only`.
