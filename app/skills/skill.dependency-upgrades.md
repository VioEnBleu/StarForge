---
name: dependency-upgrades
description: Upgrade dependencies and frameworks safely - major versions, Minecraft version ports, Node/Python/Java upgrades, breaking changes, lockfiles, security audits. Use when updating packages or porting to a new version.
license: MIT
---
# Dependency & version upgrades

## Before
- Clean git state, tests/build passing **before** you start. Branch for the upgrade.
- Read the changelog/migration guide for every major version you cross (not just the target). Note breaking changes that touch your code (search usages).
- Check that your other deps support the new version (peer deps, plugin compatibility).

## Do it
- One major upgrade at a time; commit after each green step.
- Use official codemods/migration tools when they exist (framework CLIs, `npx @next/codemod`, `svelte-migrate`, OpenRewrite for Java).
- Update lockfiles through the package manager, never by hand. Commit them.
- Fix deprecation warnings before the version that removes them.

## Minecraft version ports
Update the toolchain first (Loom/ModDevGradle/paperweight, mappings, loader, Java version), then fix compile errors from the top, using the new decompiled source to find renamed classes/methods. Re-check mixin targets (they fail at runtime, not compile time), data/resource pack format changes, and registry/codec changes. Test in a clean instance.

## Security
`npm audit`, `pip-audit`, `cargo audit`, Dependabot/Renovate for steady small updates - easier than rare giant jumps. Remove unused deps (`depcheck`, `knip`, `deptry`).

## After
Full build + tests + manual smoke test of main flows; watch logs for new warnings; note the upgrade in the changelog.
