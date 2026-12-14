# Godot Engine Reference
- **Engine**: Godot 4.3.stable (Mobile Forward Renderer, GDScript)
- **Key APIs**: `SkeletonModifier3D` (`_process_modification`), `AnimationNodeBlendTree` (`BlendSpace1D.sync`), `MultiMeshInstance3D`, `SurfaceTool`, `AudioStreamWAV` (`FORMAT_16_BITS`, `22050 Hz`).
- **Shader Contract**: Godot 4.3 `spatial` `vertex()` receives post-skinning `VERTEX` in mesh-local (`Skeleton3D`) space.
