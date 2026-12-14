# GDD: Player Locomotion & Cloth Rig (`player-locomotion`)

> **Status**: Approved
> **Layer**: Core
> **Source**: `hero_controller.gd`, `main.gd`, `toon_chibi.gdshader`, `chibi_outline.gdshader`

## Overview
Controls Adult Hokage Naruto (`models/hero.glb`, 25 bones, 28 animations) with Mouse+WASD action movement, automatic ninja parkour, and a 1-piece flexible Hokage cloak that avoids arm clipping.

## Player Fantasy
Move effortlessly across streets, rooftops, and water like the Seventh Hokage with flowing cloth physics.

## Detailed Rules
- Default `WASD` runs at `9.6 m/s`; `Shift` sprints (`13.2 m/s`) and triggers `Dash` (`19.5 m/s`, `0.24s` duration, `0.50s` CD, i-frames).
- `Space` jumps (`7.8 m/s`) and double-jumps (`8.2 m/s`); pushing into tall walls while jumping or sprinting climbs at `6.2 m/s` and vaults onto roofs.
- `C` slides (`15.5 m/s` decay); `Ctrl`/`B` blocks (`-75%` incoming damage).
- `CloakClothModifier` updates shader uniforms (`u_chest_c`, `u_sh_l/el_l/wr_l`, `u_sh_r/el_r/wr_r`) every frame for GPU capsule push-out (`arm_push_r = 0.078`) synced with `chibi_outline.gdshader`.

## Formulas
- Gravity: `char_vy -= 21.0 * dt`
- Water Chakra Drain: `-4.0 CK/s` when moving on water; Chakra Regen: `+14.0 CK/s` idle, `+6.5 CK/s` moving.

## Edge Cases
- `smoothstep(0.18, 0.26, UV.y)` keeps the high collar rigid while flexing shoulders/sleeves without triangle inversion.
- `V`/Middle-Click mouse-look auto-releases on `Esc` or `F1`.

## Dependencies
- Depends on: `world-city`.
- Required by: `combat-enemies`, `missions-ux-audio`.

## Tuning Knobs
- `arm_push_r = 0.078` (cloak), `0.058` (lining), `outline_width = 0.014`.

## Acceptance Criteria
- [x] Smooth `BlendSpace1D` (`sync = true`) transitions across Idle, Walk, Run, WaterRun, Climb, Jump, Slide.
- [x] 1-piece cloak wraps continuously with zero arm clipping across combat and parkour poses.
