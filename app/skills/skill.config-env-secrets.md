---
name: config-env-secrets
description: Manage configuration, environment variables and secrets - .env files, validation at startup, per-environment config, secret storage, leaked key response. Use when setting up a project or touching API keys/tokens.
license: MIT
---
# Config, env vars & secrets

## Rules
- Config that changes per environment (URLs, ports, keys, feature flags) -> env vars. Constants that never change -> code.
- Commit `.env.example` with every variable and a dummy value + comment. **Never** commit `.env` (add to `.gitignore` first thing).
- Parse and validate **all** env at startup in one module (zod / pydantic-settings / typed config class); crash with a clear message if something's missing. The rest of the code imports this config object, never reads `process.env`/`os.environ` directly.
- Different files/values for dev/test/prod; never point dev at prod databases.

## Secrets
- Least privilege: separate keys per service/environment, read-only where possible.
- Production: env vars from the host/orchestrator, Docker secrets, or a vault/secret manager - not baked into images or front-end bundles.
- Front-end bundles are public: anything prefixed `VITE_`, `NEXT_PUBLIC_`, `PUBLIC_` is visible to everyone.
- Don't log config objects containing secrets; mask them.
- Game clients/mods/plugins shipped to users can't hold secrets - anything in them is extractable.

## If a secret leaks
1. **Revoke/rotate it immediately** (Discord bot token reset, API key regenerate, DB password change).
2. Check usage logs for abuse.
3. Remove from code and history (git filter-repo/BFG) - but rotation is what actually fixes it.
4. Add secret scanning (gitleaks, GitHub push protection).
