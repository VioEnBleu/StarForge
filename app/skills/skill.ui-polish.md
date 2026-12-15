---
name: ui-polish
description: Polish an existing UI to look premium - spacing, alignment, hierarchy, micro-interactions, empty states, details. Use when something works but looks amateur, generic or 'AI-made'.
license: MIT
---
# UI polish pass

Go through these in order, fixing as you go:

1. **Spacing**: everything on the 4/8 px scale; related items closer than unrelated ones; equal padding inside cards; consistent section gaps.
2. **Alignment**: one left edge per column; icons vertically centered with text; numbers right-aligned in tables.
3. **Hierarchy**: one clear focal point per screen; reduce competing bold/colored elements; secondary text = smaller + muted color, not just smaller.
4. **Typography**: max 2 families, 3-4 sizes per screen, line-height 1.4-1.6 body / 1.1-1.25 headings, letter-spacing slightly negative on big headings, tabular numbers (`font-variant-numeric: tabular-nums`) for changing digits.
5. **Color**: neutrals do most of the work; accent only for interactive/important; remove random gradients; consistent border color/opacity.
6. **Borders & shadows**: pick one depth language; subtle 1px borders + soft shadows; radius consistent and nested radius = outer radius - padding.
7. **Icons**: one set, one stroke width, sized to the text (16-20 px), no emoji as UI icons.
8. **States**: hover, focus-visible, active, disabled, loading, empty, error, success - all designed.
9. **Micro-interactions**: 150 ms transitions on interactive elements, press scale, smooth panel open/close, skeleton loaders.
10. **Copy**: short, specific, sentence case, consistent verbs ("Save", not "Save/Submit/OK" mix), helpful empty states.
11. **Edge cases**: long names, 0 items, 10k items, missing images, slow network.

Report the 5 biggest improvements made.
