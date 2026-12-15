---
name: game-ui-hud
description: Design and build game UIs - HUDs, menus, inventories, shops, health bars, notifications, controller/mobile support - for Roblox, Unity, web games or Minecraft. Use for any in-game interface.
license: MIT
---
# Game UI & HUD

## Principles
- HUD shows only what the player needs **now**; everything else in menus. Corners for persistent info (health bottom-left, ammo bottom-right, minimap top-right, objectives top-left).
- Readability at a glance: big numbers, icons + short labels, strong contrast with an outline/shadow over unpredictable 3D backgrounds.
- Feedback for every action: hover/press states, sounds, small scale/bounce, damage flashes, number pop-ups.
- Consistency: one font family (max 2), one icon style, one accent color for interactables, rarity colors fixed (common grey, uncommon green, rare blue, epic purple, legendary orange).

## Screens
- **Inventory**: grid of slots with fixed size, item icon + count badge + rarity border, tooltip on hover/long press with name, stats, description; drag & drop + click alternative; sort/filter.
- **Shop**: currency always visible, price with icon, owned/locked states, confirmation for expensive purchases, clear "not enough coins" feedback.
- **Menus**: big primary action (Play), back/close always in the same place, Esc/B to go back.
- **Notifications**: queue them, max 3 visible, auto-dismiss 3-5 s, priority for important ones.

## Input & devices
- Support mouse, touch and gamepad: focus navigation for gamepad (selected state very visible), touch targets >= 48 px, safe areas on phones/consoles.
- Scale UI with screen size (relative units / Scale in Roblox / Canvas Scaler in Unity), test 16:9, 21:9, phone portrait/landscape.

## Animation
Bars ease toward the new value with a delayed "damage chunk" bar; panels slide/fade 150-250 ms; avoid animating everything at once.
