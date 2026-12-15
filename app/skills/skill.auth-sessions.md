---
name: auth-sessions
description: Implement authentication and authorization - sessions vs JWT, password hashing, OAuth/Discord login, roles/permissions, password reset, 2FA. Use for any login or user-account feature.
license: MIT
---
# Auth & sessions

## Pick a strategy
- **Web app with your own backend** -> server sessions in an HttpOnly cookie (session id -> DB/Redis). Simplest and safest.
- **Separate API used by apps/bots** -> short-lived access token (JWT 5-15 min) + rotating refresh token stored server-side.
- **"Login with Discord/GitHub/Google"** -> OAuth2 Authorization Code flow with PKCE + `state` param. Use a library (Auth.js, Lucia-style guides, Better Auth, Authlib, passport) rather than hand-rolling.

## Passwords
- Hash with **argon2id** (or bcrypt cost >= 12). Never MD5/SHA, never reversible encryption.
- Min length 8-12, check against breached lists if possible, no silly composition rules.
- Rate-limit + lockout/backoff on login; same error for "unknown user" and "wrong password".

## Cookies
`HttpOnly; Secure; SameSite=Lax` (Strict for admin panels), `Path=/`, sensible `Max-Age`. CSRF token or SameSite + Origin check for state-changing requests.

## Authorization
- Check on the **server** for every request: authenticated? -> allowed for this action? -> owns this resource?
- Roles (user/admin/owner) + permission checks in one helper (`can(user, 'server:stop', server)`), not scattered ifs.

## Flows
- Password reset: random single-use token (hashed in DB), 15-60 min expiry, invalidate sessions after reset.
- Email verification similar. 2FA: TOTP with backup codes.
- Logout: delete the session server-side. "Log out everywhere" = delete all sessions of the user.

## Never
Store tokens in localStorage when a cookie works, log passwords/tokens, put secrets in JWTs (they're readable), trust user id from the client.
