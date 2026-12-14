# GDD: Missions, UX & Procedural Audio (`missions-ux-audio`)

> **Status**: Approved
> **Layer**: Presentation
> **Source**: `mission_system.gd`, `rpg_hud.gd`, `sfx_manager.gd`, `pause_menu.gd`

## Overview
Provides real-time Minimap radar, 5 Scroll collectibles, 3 Landmark Patrol beacons, RPG status/skill HUD, Pause/Map-Switch menu, and zero-dependency procedural WAV SFX + BGM.

## Player Fantasy
Navigate Hanoi cleanly at a glance with clear audio/visual feedback for every pickup, hit, and level-up.

## Detailed Rules
- `MissionSystem` places 2 rooftop Scrolls + 3 street Scrolls and 3 Landmark Beacons (`55m–360m` from spawn), drawing a `210m`-radius radar with edge compass arrows.
- `RpgHud` displays `Lv/EXP`, `Score/Combo/Record`, `HP/CK` bars, 6 skill slots, top-center Boss HP bar, and collapsible `[F1]` keybind panel.
- `SfxManager` synthesizes 12 WAV SFX + 8s D-minor pentatonic lo-fi BGM (`[M]` toggles mute).
- `PauseMenu` (`Esc`) pauses tree, adjusts mouse sensitivity (`0.5x–2.0x`), spawns new enemy waves, and switches OSM cities.

## Formulas
- Radar Scale: `px_per_m = (size.x * 0.5 - 5.0) / 210.0`
- BGM Loop: 8.0s at `22050 Hz` (`AudioStreamWAV.LOOP_FORWARD`).

## Edge Cases
- `is_capture_mode` hides gameplay HUD when taking clean renders unless `HERO_SHOW_HUD=1`.
- `Esc` exits `mouse_look` before opening Pause Menu so cursor is never trapped.

## Dependencies
- Depends on: `world-city`, `player-locomotion`, `combat-enemies`.

## Tuning Knobs
- Tracker refresh `0.25s`, toast duration `2.8s`, BGM volume `-18.0 dB`.

## Acceptance Criteria
- [x] Minimap updates player/objectives/enemies live; all 12 SFX, BGM, and Pause Menu pass automated checks.
