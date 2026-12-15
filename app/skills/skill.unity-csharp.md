---
name: unity-csharp
description: Write Unity C# code - MonoBehaviours, ScriptableObjects, physics, input, UI Toolkit/uGUI, performance, project structure. Use for Unity game development.
license: MIT
---
# Unity C#

## Structure
- `Assets/_Project/` with `Scripts/`, `Prefabs/`, `ScriptableObjects/`, `Scenes/`, `Art/`. Assembly definitions for big projects (faster compiles).
- Data (item stats, weapon configs, levels) in **ScriptableObjects**, not hardcoded in MonoBehaviours.
- Small components with one job; communicate via events (C# events/UnityEvents/ScriptableObject event channels) rather than `Find` everywhere.

## Rules
- `[SerializeField] private` fields instead of public fields. Validate in `OnValidate`.
- Cache components in `Awake` (`GetComponent` once), never in `Update`. No `GameObject.Find*` in loops.
- `Update` for input/visuals, `FixedUpdate` for physics (Rigidbody forces/velocity), `LateUpdate` for cameras.
- Frame-rate independent: multiply by `Time.deltaTime` (or `fixedDeltaTime` in FixedUpdate).
- Coroutines or async/await (Awaitable / UniTask) for sequences; stop them on disable.
- New Input System with action maps; support keyboard+mouse and gamepad.
- Object pooling (`UnityEngine.Pool.ObjectPool`) for bullets/effects; avoid Instantiate/Destroy in hot paths.
- Avoid allocations per frame (LINQ, string concat, boxing) in Update loops.

## Physics
Layers + collision matrix, non-alloc raycasts (`Physics.RaycastNonAlloc`), Rigidbody interpolation for smooth visuals, don't move Rigidbodies via `transform`.

## UI
UI Toolkit for menus/tools, uGUI with Canvas Scaler (Scale With Screen Size) for in-game HUDs; split static and dynamic canvases.

## Debug
Profiler (CPU + GC Alloc), Frame Debugger, `Debug.DrawRay` for gizmos.
