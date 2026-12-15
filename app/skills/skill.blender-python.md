---
name: blender-python
description: Automate Blender with Python (bpy) - scripts, add-ons, batch renders, model processing, rigs, exporting for games/VRChat/VRM. Use for any Blender scripting task.
license: MIT
---
# Blender Python (bpy)

## Rules
- Prefer the **data API** (`bpy.data`, object/mesh properties) over `bpy.ops` - ops depend on context (active object, mode, area) and fail in background mode.
- If you must use ops: set context correctly (`bpy.context.view_layer.objects.active = obj`, `obj.select_set(True)`, correct mode with `bpy.ops.object.mode_set`), or use `with bpy.context.temp_override(...)`.
- Mesh editing: `bmesh` (`bm = bmesh.new(); bm.from_mesh(me) ... bm.to_mesh(me); bm.free()`).
- Check the API for the user's Blender version (APIs change between 3.x, 4.x, 5.x).
- Units: Blender is Z-up, meters. Game engines may want Y-up and different scale - set it at export.

## Common tasks
- Batch: loop `bpy.data.objects`, filter by type/name/collection, apply modifiers (`obj.modifiers`), rename consistently.
- Rendering from CLI: `blender -b file.blend -P script.py -- args` (args after `--` in `sys.argv`), set `scene.render.filepath`, `bpy.ops.render.render(write_still=True)` or animation.
- Export: `bpy.ops.export_scene.fbx/gltf(...)` with explicit options (apply transforms, selected only, axis settings).
- Materials: node trees via `mat.node_tree.nodes/links`.

## Add-ons
`bl_info` (or extension manifest `blender_manifest.toml` for 4.2+ extensions), `register()/unregister()`, Operators (`bpy.types.Operator` with `bl_idname`, `execute`, `poll`), Panels in the sidebar, properties via `bpy.props` on scene/object.

## Safety
Work on a copy of the .blend, `bpy.ops.wm.save_as_mainfile(filepath=...)` to a new file, print progress for long loops.
