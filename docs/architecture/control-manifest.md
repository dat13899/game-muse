# Control Manifest (Must-Do / Never-Do Rules)
- **Must-Do**: Keep `city_builder.gd` chunked (`CHUNKS=4`) and `MultiMesh` batched for >= 60 FPS.
- **Must-Do**: Keep `arm_push_r` synced between `toon_chibi.gdshader` and `chibi_outline.gdshader` on cloak materials.
- **Must-Do**: Validate `city.is_blocked` and `city.find_clear_ground` before spawning or teleporting (`Hiraishin`).
- **Never-Do**: Never block `Esc` inside captured mouse-look; always release `Input.MOUSE_MODE_VISIBLE` first.
- **Never-Do**: Never use `get_tree()` on `SceneTree` scripts or untyped Variant `:=` inference in GDScript.
