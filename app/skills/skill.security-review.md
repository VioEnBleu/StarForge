---
name: security-review
description: Find and fix security problems - injection, XSS, auth/permission bugs, secrets, unsafe file handling, dependency risks. Use when asked about security or when touching auth, user input, uploads, payments or secrets.
license: MIT
---
# Security review

## Where to look (in this order)
1. **Every entry point** for untrusted data: HTTP params/bodies/headers, WebSocket messages, file uploads, Discord/Roblox remote calls, env/config from users, files read from disk, data from other services.
2. **Every sink** where data can do damage: SQL, shell commands, file paths, HTML output, `eval`/`exec`/`loadstring`, deserialization (pickle, Java serialization, YAML load), redirects, outbound requests (SSRF), template rendering.
Trace data from entry to sink. Any path without validation/escaping is a finding.

## Checklist
- **Injection**: parameterized SQL; no shell with string concat (use argument arrays); no `eval` on input.
- **XSS**: output is escaped by the framework; no `innerHTML`/`dangerouslySetInnerHTML`/`{@html}` with user data unless sanitized (DOMPurify).
- **AuthN**: passwords hashed with argon2id/bcrypt (never plain, MD5 or SHA); sessions/JWT with expiry; rate limit on login; no secrets in URLs.
- **AuthZ**: every action checks that *this* user may do it on *this* object (IDOR). Admin routes protected server-side, not just hidden in the UI.
- **Client trust**: game clients, browsers and bots can send anything. The server validates and owns state (prices, damage, currency, cooldowns).
- **Paths**: user input in file paths -> resolve and verify it stays inside the allowed folder (path traversal `../`).
- **Uploads**: check type by content, size limits, random server-side names, never execute or serve from a code path.
- **Secrets**: none in code or git; env vars / secret store; least privilege for API keys and DB users; rotate on leak.
- **Transport and headers**: HTTPS; cookies `HttpOnly`, `Secure`, `SameSite`; CORS not `*` with credentials; CSP if possible.
- **Dependencies**: `npm audit`, `pip-audit`, Dependabot. Remove unused packages.
- **Errors/logs**: no stack traces to users; don't log passwords, tokens or personal data.

## Report
For each finding: severity (critical/high/medium/low), where, how an attacker would exploit it (1-2 lines), and the fix with code. Fix critical/high ones first.
