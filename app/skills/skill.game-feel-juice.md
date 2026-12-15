---
name: game-feel-juice
description: Make games feel good - game juice, screen shake, hit-stop, particles, sound feedback, easing, camera, responsiveness. Use when gameplay works but feels flat or unresponsive.
license: MIT
---
# Game feel & juice

## Responsiveness first
- Input -> visible reaction in the same frame (animation start, sound, UI change), even if the server confirms later (predict + reconcile).
- Coyote time and input buffering for platforming/actions (~0.1 s).
- Short anticipation, fast action, longer recovery for attacks.

## Feedback layers for an impact (stack 3-5)
1. Hit-stop: freeze attacker/target 30-80 ms.
2. Screen shake: small, short, decaying (trauma^2 model), directional if possible; option to disable.
3. Flash: target flashes white/red 1-2 frames.
4. Particles: sparks/dust in hit direction; damage numbers popping with scale overshoot.
5. Sound: layered (impact + material + pitch variation +-5-10%).
6. Knockback with easing; camera FOV kick for big hits.

## Movement & camera
Acceleration/deceleration curves (not instant max speed), slight camera lag/lead, landing squash, footstep sounds/dust, FOV increase when sprinting.

## UI & rewards
Coins fly to the counter, counters tick up, level-up = burst + sound + short slow-mo; rarity reveals with build-up.

## Tuning
Expose values (shake strength, hit-stop time) in a config; tweak while playing. Too much juice = noise: big effects for big moments only. Always offer reduced shake/flash options (accessibility, photosensitivity).
