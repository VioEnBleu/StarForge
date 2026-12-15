---
name: typescript-web
description: Write modern JavaScript/TypeScript for web front-ends and Node back-ends - React, Svelte/SvelteKit, Vite, Express/Fastify/Hono, npm packages. Use for any JS/TS project.
license: MIT
---
# TypeScript / web

## Project basics
- Detect the package manager from the lockfile (`pnpm-lock.yaml`, `package-lock.json`, `bun.lock`, `yarn.lock`) and use only that one.
- Run scripts from `package.json` (`npm run dev/build/lint/test`). Don't invent commands.
- Use TypeScript `strict: true`. No `any` - use `unknown` and narrow it. No `@ts-ignore` without a comment explaining why.

## Code style
- ES modules, `const` by default, `async/await` (no `.then` chains), optional chaining `?.` and `??`.
- Validate external data (API bodies, env vars, JSON files) at the boundary with **zod** (or the lib already used), and infer types from the schema.
- Use named exports for modules. Keep components and functions small.
- Never build HTML from strings with user input (XSS). Use the framework's escaping, and sanitize if raw HTML is truly needed.

## Front-end
- **React**: function components + hooks. The state lives as low as possible. Derive values instead of syncing them with `useEffect`. Every list item needs a stable `key`. Fetch data with the project's library (TanStack Query, SWR, loaders).
- **Svelte 5 / SvelteKit**: runes (`$state`, `$derived`, `$effect`, `$props`). Load data in `+page.server.ts`/`+page.ts` load functions, and use form actions for mutations.
- Accessibility: real `<button>`/`<a>`, labels on inputs, alt text, keyboard focus.
- For styling, follow the project (Tailwind, CSS modules...). For visual design, load the **ui-design** skill.

## Back-end (Node)
- Validate every request body/query/params. Return consistent JSON errors with proper status codes.
- Never trust the client. Check auth and permissions on every route that needs them.
- Secrets live in env vars (`.env` not committed), validated at startup.
- Use async everywhere. Never use sync fs or crypto calls in request handlers.

## Check
`npm run build` (type errors), `npm run lint`, and the tests. Then start the dev server and check that the page/route actually works.
