# ADR-0003: GPU Cloth Push-Out & Procedural Audio

## Status
Accepted

## ADR Dependencies
Depends On: `ADR-0001`, `ADR-0002`

## Engine Compatibility
Godot 4.3.stable (`SkeletonModifier3D`, `AudioStreamWAV`)

## GDD Requirements Addressed
`player-locomotion`, `missions-ux-audio`: seamless 1-piece Hokage cloak without arm clipping; zero-dependency SFX & BGM.

## Decision
Pass live `Skeleton3D` arm/chest coordinates from `CloakClothModifier` to `toon_chibi.gdshader` and `chibi_outline.gdshader` (`push_arm_cap`, `arm_push_r = 0.078`), and synthesize 12 WAV SFX + 8s BGM loop once on startup in `sfx_manager.gd`.

## Performance Implications
O(1) shader uniform upload per frame; ~8 ms one-time startup audio synthesis.
