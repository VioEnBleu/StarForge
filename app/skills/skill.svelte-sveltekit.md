---
name: svelte-sveltekit
description: Build apps with Svelte 5 and SvelteKit - runes, components, load functions, form actions, stores, routing, SSR. Use for any Svelte or SvelteKit project.
license: MIT
---
# Svelte 5 / SvelteKit

## Svelte 5 runes (not the old syntax)
- State: `let count = $state(0);` objects/arrays are deeply reactive.
- Derived: `let double = $derived(count * 2);` (or `$derived.by(() => ...)` for blocks). Never use `$effect` to compute values.
- Effects: `$effect(() => { ...; return () => cleanup })` only for side effects (DOM, timers, external libs).
- Props: `let { title, items = [], onselect } = $props();` Two-way: `$bindable()`.
- Events: `onclick={handler}` (not `on:click`). Component events = callback props.
- Slots -> snippets: `{#snippet row(item)}...{/snippet}` and `{@render row(item)}`; `children` prop for default content.
- Shared reactive state: `.svelte.js/.svelte.ts` modules exporting `$state` objects (or classes with `$state` fields).

## SvelteKit
- Routing by folders: `+page.svelte`, `+layout.svelte`, `+page.server.ts`, `+server.ts` (API endpoints).
- Data: `load` in `+page.server.ts` (secrets, DB) or `+page.ts` (public/universal). Return plain serializable data.
- Mutations: **form actions** in `+page.server.ts` with `use:enhance` for progressive enhancement. Validate with zod; `fail(400, { errors })`.
- Auth/session in `hooks.server.ts` (`event.locals.user`), check it in load/actions.
- Env: `$env/static/private` (server only) vs `$env/static/public`.
- Errors: `error(404, 'Not found')`, `+error.svelte`.

## Style
Scoped `<style>` per component; global tokens in `app.css`. Keep components small; move logic to `.ts` modules.

## Check
`npm run check` (svelte-check types) and `npm run build`.
