---
name: shaders-glsl
description: Write shaders - GLSL/HLSL fragment and vertex shaders, Shadertoy-style effects, post-processing, Minecraft core shaders, Unity Shader Graph concepts, WebGL/Three.js. Use for visual effects on the GPU.
license: MIT
---
# Shaders

## Basics
- Fragment shader runs per pixel: inputs `uv` (0..1), time, resolution, textures; output a color. Vertex shader positions vertices.
- Normalize coordinates: `vec2 uv = (fragCoord - 0.5*iResolution.xy) / iResolution.y;` (centered, aspect-correct).
- Building blocks: `mix`, `step`, `smoothstep` (soft edges/antialias), `fract`, `mod`, `length` (circles), `dot`, `sin/cos` (waves), noise (value/perlin/simplex), SDFs for shapes.
- Colors: work in linear space for lighting, convert to sRGB at the end; palettes via `a + b*cos(6.28318*(c*t+d))`.

## Performance
- Avoid branches that diverge per pixel when possible; use `step/mix`.
- Minimize texture samples and loops; constant loop bounds.
- Precompute on CPU what's the same for all pixels (uniforms).
- Use lower precision (`mediump`) on mobile/WebGL where fine.

## Contexts
- **Three.js**: `ShaderMaterial` with `uniforms`, `vertexShader`, `fragmentShader`; update `uniforms.uTime.value` each frame.
- **Unity**: Shader Graph for most effects; HLSL in URP/HDRP custom shaders.
- **Minecraft**: core shaders in resource packs (`assets/minecraft/shaders/core`), version-specific; Iris/OptiFine shader packs are a different system.
- **Post-processing**: render scene to texture, then full-screen pass (bloom, vignette, chromatic aberration, CRT, outlines).

## Debug
Output intermediate values as colors (`fragColor = vec4(vec3(value), 1.0)`), check for NaN (pink/black pixels), test at several resolutions.
