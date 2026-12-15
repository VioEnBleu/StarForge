---
name: project-planning
description: Plan a new project or big feature - clarify requirements, pick a stack, design the architecture, split it into steps. Use at the start of anything large, before writing code.
license: MIT
---
# Project planning

## 1. Clarify (5 minutes that save days)
Write down:
- **Goal**: one sentence. Who uses it, and for what.
- **Must-have** features for v1 (keep it short) vs **later**.
- **Constraints**: platform, language/stack already decided, hosting, budget, deadline, performance needs, who maintains it.
- **Unknowns**: things to ask about or prototype first.
If something important is unclear and would change the design, ask, in one message with all questions.

## 2. Design
- **Stack**: prefer what the user already knows and hosts, and boring, proven tools. Justify any new dependency.
- **Architecture sketch**: main components, what each owns, how they talk (function calls, HTTP, events, DB), where data lives.
- **Data model**: the main entities and their relations.
- **Risky parts**: identify them (new tech, performance, security, external APIs) and plan to tackle them early.

## 3. Folder structure
Propose the tree before creating files. Group by feature/domain when the project is big, by layer when it's small. Config, secrets (`.env.example`), README and scripts at the root.

## 4. Steps
Split into milestones that each produce something **runnable and testable**:
1. Skeleton that builds and runs (hello world + config + CI/lint).
2. Core data + the one main feature end-to-end (thin but complete).
3. Remaining v1 features, one by one.
4. Polish: errors, edge cases, UI, docs.
5. Deploy/release.
Each step: what to build, which files, how to verify.

## 5. Keep a living plan
Create `PLAN.md` (or a section in AGENTS.md) with the decisions made, the steps with checkboxes, and open questions. Update it as you go, so a new session can pick up where the last stopped.
