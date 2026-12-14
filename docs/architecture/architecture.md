# Architecture Blueprint: Millbrook Hokage 3D

- **Scene Root**: `main.tscn` (`main.gd`) orchestrates `CityBuilder`, `HeroController`, `MissionSystem`, `EnemyManager`, `VfxManager`, `SfxManager`, `RpgHud`, and `PauseMenu`.
- **Rendering**: Godot 4.3 Mobile Forward, 2-step cel shader + synced outline shader, dynamic directional shadow switching (`2_SPLITS` ground / `ORTHOGONAL` aerial).
- **Input & Camera**: Mouse+WASD with optional `V`/Middle-Click captured mouse-look, lateral auto-follow, and `8.5m–24m` Soft Lock-On.
- **State & Save**: Wave/EXP/Score state in `main.gd`, persisted to `user://hokage_records.json`.
