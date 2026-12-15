---
name: java-dev
description: Write modern Java (17-21+) - plugins, servers, desktop or general apps - with Gradle or Maven. Use for Java code outside Minecraft-specific mod APIs (see minecraft-modding for those).
license: MIT
---
# Java

## Build
- Use the build tool in the repo (Gradle wrapper `./gradlew` / `gradlew.bat`, or Maven `./mvnw`). Never call a global gradle/mvn when a wrapper exists.
- Respect the Java version in the toolchain config. Add dependencies with explicit versions, and avoid adding a library for one small function.

## Modern Java style
- Use `record` for immutable data, `var` for obvious local types, switch expressions and pattern matching (`if (obj instanceof Player p)`), text blocks for multi-line strings.
- `final` fields by default, small classes, immutable collections (`List.of`, `Map.of`, `.toList()`).
- Use `Optional` as a return type for "maybe absent", never for fields or params. Don't return null from collections; return them empty.
- Streams for clear transformations, plain loops when they're clearer or hot.

## Errors
- Catch specific exceptions. Never write empty catch blocks. Wrap with context: `throw new IllegalStateException("Failed to load config " + path, e)`.
- Use try-with-resources for anything `AutoCloseable` (files, streams, DB connections).
- Validate arguments early (`Objects.requireNonNull`, explicit checks).

## Concurrency
- Use `ExecutorService`/virtual threads (Java 21) or `CompletableFuture` instead of raw `Thread`s. Always shut down executors.
- Shared mutable state needs `ConcurrentHashMap`, atomics or locks. Prefer not sharing at all.
- **Game servers** (Paper/Bukkit, Minecraft): only touch the game world on the main thread. Do I/O and DB work async, then go back to the main thread with the scheduler.

## Logging and config
Use the project logger (SLF4J / plugin logger), never `System.out` in plugins/servers. Put config in files (YAML/JSON/TOML) with defaults and validation, and reload them safely.

## Check
`./gradlew build` (compiles + tests). Read the first compile error first. Run the app or plugin and check the logs.
