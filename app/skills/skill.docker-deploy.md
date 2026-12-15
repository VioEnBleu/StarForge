---
name: docker-deploy
description: Containerize and deploy apps - Dockerfiles, docker compose, reverse proxies (Caddy/Nginx/Traefik), Linux servers, systemd, CI/CD, backups. Use for hosting, deployment or devops tasks.
license: MIT
---
# Docker and deployment

## Dockerfile
- Use an official, slim, **pinned** base image (`python:3.12-slim`, `node:22-alpine`, `eclipse-temurin:21-jre`).
- Multi-stage builds: build in one stage, copy only the artifacts into the runtime stage.
- Order for cache: copy dependency manifests -> install deps -> copy source.
- Run as a non-root user (`USER app`). Add `.dockerignore` (`.git`, `node_modules`, `.env`, build output).
- One process per container. Log to stdout/stderr. Add a `HEALTHCHECK` when the app has a health endpoint.

## docker compose
- Use named volumes for data (DBs, uploads). **Know where persistent data lives** before running `down -v` (it deletes volumes).
- Put secrets in an `.env` file (not committed) or Docker secrets, never in the compose file in git.
- Use `restart: unless-stopped`, healthchecks plus `depends_on: condition: service_healthy`.
- Expose only what's needed. Bind internal services to the compose network, not `0.0.0.0`. DBs are never public.
- Pin image tags; avoid `latest` in production.

## Reverse proxy and network
- Use Caddy (automatic HTTPS) or Nginx/Traefik in front. One subdomain per service.
- Firewall: allow 80/443 (+ SSH, ideally key-only, no root login). Everything else stays closed.
- Set proxy headers (`X-Forwarded-For/Proto`) and make the app trust them only from the proxy.

## Linux service without Docker
Use a systemd unit with `Restart=on-failure`, a dedicated user, `EnvironmentFile=`, and `WorkingDirectory=`. Read logs with `journalctl -u name -f`.

## Deploying changes
1. Build/test locally or in CI.
2. Back up data (DB dump, volumes) before migrations.
3. Deploy (`docker compose pull && docker compose up -d`), check logs and health.
4. Know the rollback: previous image tag, DB restore steps.

## Backups
Automate them (cron/systemd timer), keep copies off the machine, and **test a restore** at least once.
