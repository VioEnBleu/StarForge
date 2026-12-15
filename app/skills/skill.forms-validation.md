---
name: forms-validation
description: Build forms right - validation (client + server), error messages, multi-step forms, file inputs, accessibility, UX. Use for any form, settings page or input-heavy UI.
license: MIT
---
# Forms & validation

## Validation
- One schema (zod / valibot / pydantic) as the source of truth; validate on the **server always**, on the client for UX.
- When to show errors: on blur for a field, on submit for all; re-validate on change once a field has an error.
- Messages: specific and actionable ("Password needs at least 8 characters"), placed under the field, linked with `aria-describedby`. Summary at top for long forms, focus the first invalid field.

## UX rules
- Labels always visible (placeholders are not labels). Mark optional fields instead of required ones when most are required.
- Right input types + `autocomplete` attributes (`email`, `current-password`, `new-password`, `one-time-code`, `address-line1`...).
- Submit button: disabled + spinner while submitting, prevent double submit; keep entered data on error.
- Show success clearly (toast or inline) and say what happens next.
- Long forms: group with headings, or steps with a progress indicator; save drafts.
- Destructive actions: confirm with the item name, or offer undo.

## Libraries
- React: React Hook Form + zod resolver. Svelte: SvelteKit form actions + superforms/zod. Plain: native constraint validation + custom messages.

## Files
- `accept` attribute + server-side type check by content, size limit shown to the user, preview images, progress for big uploads, drag & drop as an addition (not the only way).

## Security
Server validation, CSRF protection for cookie sessions, rate limits on auth forms, never trust hidden fields or disabled inputs.
