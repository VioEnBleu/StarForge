---
name: ci-github-actions
description: Set up CI/CD with GitHub Actions - build, test, lint on push/PR, caching, releases, Docker image builds, deployment, Minecraft mod/plugin jars. Use when automating builds, tests or releases.
license: MIT
---
# CI/CD with GitHub Actions

## Basic pipeline (`.github/workflows/ci.yml`)
```yaml
name: CI
on: { push: { branches: [main] }, pull_request: {} }
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4        # or setup-python / setup-java
        with: { node-version: 22, cache: npm }
      - run: npm ci
      - run: npm run lint
      - run: npm test
      - run: npm run build
```
Check the latest major versions of the actions when creating the file.

## Rules
- Same commands as local (`npm run build`, `./gradlew build`, `pytest`) - CI shouldn't have secret logic.
- Cache dependencies (`cache:` in setup actions, `gradle/actions/setup-gradle` for Gradle).
- Pin action versions (major tag or SHA for third-party ones).
- Secrets in repo/environment secrets, never echoed; `permissions:` minimal (`contents: read` by default).
- Fail fast: lint/typecheck before slow tests; matrix only when you need several versions/OSes.

## Releases
- Tag-triggered (`on: push: tags: ['v*']`): build artifacts (jar, exe, zip) and attach with a release action; generate changelog from commits/PRs.
- Minecraft: `./gradlew build` -> upload `build/libs/*.jar` (exclude `-sources`/`-dev`); optional publish to Modrinth/CurseForge/Hangar with their actions/APIs.
- Docker: build + push to GHCR with `docker/build-push-action`, tags from git tag + `latest`.

## Deploy
Deploy job after tests on main, via SSH (+ `docker compose pull && up -d`) or the host's action; use environments with protection rules for prod.
