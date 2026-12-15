---
name: roblox-ui
description: Build Roblox UIs in code or Studio - ScreenGui structure, Scale/Offset, layouts, constraints, TweenService, mobile/console support, Fusion/React-lua. Use for any Roblox interface.
license: MIT
---
# Roblox UI

## Structure
- `ScreenGui` per major screen (HUD, Inventory, Shop), `ResetOnSpawn = false`, `ZIndexBehavior = Sibling`. `IgnoreGuiInset` decided deliberately.
- Build/organize with a controller per screen (open/close/update), not scripts inside each button.
- Declarative UI for complex apps: Fusion or React-lua (with state) - or templates cloned from ReplicatedStorage.

## Sizing
- `Size`/`Position` in **Scale** for responsiveness, `AnchorPoint = (0.5,0.5)` to center.
- `UIAspectRatioConstraint` to keep shapes, `UISizeConstraint` for min/max pixels, `UIScale` driven by viewport size for global scaling.
- `UIListLayout`/`UIGridLayout`/`UIPadding` for arrangement; `AutomaticSize` for content-driven frames; `UIFlexItem` for flex behaviour.
- Text: fixed `TextSize` + `UITextSizeConstraint`, `TextScaled` only for big titles; `RichText` for colored parts; `FontFace` with weights.

## Style
`UICorner`, `UIStroke` (Border or Contextual), `UIGradient`; consistent palette and corner radius module; 9-slice images (`ScaleType = Slice`) for scalable panels.

## Interaction
- Use `Activated` (works for mouse, touch, gamepad), not `MouseButton1Click`.
- Hover/press feedback with TweenService (0.1-0.2 s, Quad Out) on Size/BackgroundColor3/UIScale.
- Gamepad: `Selectable`, `NextSelection*`, `GuiService.SelectedObject` when opening menus.
- Mobile: thumb-reachable buttons, >= 44 px, avoid top corners (Roblox UI) and the jump button area.

## Performance
Don't update UI every frame unless animating; update on state change. Disable invisible ScreenGuis (`Enabled = false`) instead of hiding children one by one.
