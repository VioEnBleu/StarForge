---
name: rust-dev
description: Write idiomatic Rust - ownership, error handling with Result, traits, cargo workspaces, async with Tokio, clippy, performance. Use for any Rust code (including Tauri backends).
license: MIT
---
# Rust

## Basics done right
- Errors: return `Result<T, E>`; use `?`. Libraries: custom error enums with `thiserror`. Apps: `anyhow::Result` with `.context("loading config")`.
- No `unwrap()`/`expect()` in production paths except true invariants (then `expect("why this can't fail")`).
- Borrow instead of clone by default (`&str`, `&[T]`, `&T` params); clone deliberately when it simplifies ownership and isn't hot.
- Prefer iterators (`iter().map().filter().collect()`) over index loops.
- Model states with enums + `match` (exhaustive), newtypes for ids/units.
- `Option` for absence, never sentinel values.

## Structure
`src/main.rs` thin, logic in `lib.rs` + modules; workspaces for multi-crate projects; features for optional deps.

## Async
Tokio runtime (`#[tokio::main]`), don't block in async (use `spawn_blocking` for CPU/blocking IO), `tokio::select!` for timeouts/cancellation, `Arc<Mutex<_>>` sparingly (prefer channels / message passing).

## Tooling
`cargo fmt`, `cargo clippy -- -D warnings`, `cargo test`, `cargo doc`. Release builds for performance tests (`--release`). `serde` for (de)serialization, `tracing` for logs, `reqwest` for HTTP, `clap` for CLIs.

## Fighting the borrow checker
Shorten borrows (scope blocks), split structs so fields borrow separately, use indices/ids instead of references in graphs, return owned data from functions that build things.
