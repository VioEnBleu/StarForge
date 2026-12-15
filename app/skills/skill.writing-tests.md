---
name: writing-tests
description: Write automated tests - unit, integration, regression - for any language (pytest, Vitest/Jest, JUnit, TestEZ...). Use when asked to add tests, improve coverage or verify behaviour.
license: MIT
---
# Writing tests

## Use what the project uses
Find the existing test framework, folder layout and naming, and copy them. Only add a framework if there is none, and pick the standard one: pytest (Python), Vitest (JS/TS, or Jest if already present), JUnit 5 (Java), TestEZ/Jest-Lua (Roblox).

## What to test
- **Behaviour, not implementation.** Test through the public interface. A refactor shouldn't break tests.
- For each function/feature: the **normal case**, the **edges** (empty, zero, one, max, unicode, negative), and **errors** (invalid input, failing dependency).
- **Every bug fixed gets a regression test** that fails before the fix and passes after.
- Skip trivial getters/setters and framework code.

## How to write them
- Structure: **Arrange / Act / Assert**. One behaviour per test.
- Names say the behaviour: `test_withdraw_more_than_balance_raises`, `it("rejects expired tokens")`.
- Deterministic: no real time, randomness, network or shared state. Inject or freeze clocks, seed random, mock the network at the boundary.
- Mock only what you don't own or what's slow/external (HTTP, DB in unit tests, filesystem if needed). Don't mock the thing under test.
- Prefer real objects and in-memory fakes over deep mock chains.
- Use small, readable test data built with helper/factory functions.

## Integration tests
Use real DB (container or SQLite/in-memory if compatible), real HTTP layer (test client). Clean state between tests.

## Done when
- All tests run green with the project's command (`pytest`, `npm test`, `./gradlew test`).
- You have checked that a new test **can fail**: break the code briefly, or assert on the bug before fixing it.
- Report what's covered and what's deliberately not.
