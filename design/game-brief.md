# Millbrook Hokage 3D — Game Brief

> **Engine**: Godot 4.3 (Mobile, GDScript)
> **Status**: Playable Prototype / Production (`rigor: minimal`)
> **Goal**: Portfolio

## Pitch
3D cel-shaded Adult Hokage Naruto action-parkour game set on real OpenStreetMap ~2 km² city blocks (default: Văn Miếu – Quốc Tử Giám, Hà Nội, switchable via `switch_map.bat` or Pause Menu).

## Core Loop
1. Explore real 3D streets, courtyards, lakes, and rooftops (`WASD`, `Space` double-jump, auto wall-climb & step-up `<= 1.35m`).
2. Collect 5 Hokage Scrolls (`+15 HP`, `+25 CK`, `+30 EXP`) and patrol 3 Landmark Beacons (`+20 HP`, `+30 CK`, `+40 EXP`) tracked on live 320×320 Minimap.
3. Fight patrolling Ninja Lưu Vong squads + Boss (`6` per wave) using Soft Lock-On Taijutsu combo (`Click`/`J`), `Rasengan` (`E`/`1`, `30 CK`), `Kunai` (`Q`/`2`, `8 CK`), and `Kage Bunshin` AI clones (`R`/`3`, `35 CK`).
4. Level up (`100 EXP` base, `×1.35` per level) to gain `+15 Max HP/CK`, `+12%` damage/level, faster Rasengan cooldown, and 3 clones at `Lv.3+`. Heal anytime at Ichiraku Ramen.

## Built Features
- [x] **Real OSM 3D City & Traffic** (`city_builder.gd`, `tools/fetch_osm_map.py`): 4×4 chunked buildings/roofs, water walking, 32 moving `MultiMesh` cars, Ichiraku Ramen heal stall, baked minimap.
- [x] **Hokage Character & Cloth Rig** (`hero_controller.gd`, `toon_chibi.gdshader`, `chibi_outline.gdshader`): 25-bone `models/hero.glb`, 28 animations, seamless 1-piece cloak with GPU capsule push-out.
- [x] **Action-RPG Controls & Soft Lock-On** (`main.gd`): Mouse + WASD, `V`/Middle-Click mouse-look toggle, auto-climb/step-up, `Shift`/`F` dash i-frames, `C` slide, `Ctrl`/`B` block (`-75%` dmg).
- [x] **Combat, Enemies & Boss** (`enemy_manager.gd`, `vfx_manager.gd`): 5 Rogue Ninjas (`90 HP`) + 1 Boss (`170 HP`, red-ring AOE slam `24` dmg + 3-shuriken fan `11` dmg), floating damage/EXP, hitstop & camera shake, endless `respawn_wave()`.
- [x] **Missions, RPG HUD, Audio & Pause Menu** (`mission_system.gd`, `rpg_hud.gd`, `sfx_manager.gd`, `pause_menu.gd`): Minimap radar, Boss HP bar, 12 procedural SFX + 8s pentatonic BGM loop, `Esc` Pause/Map switcher, `export_presets.cfg`.

## Features (Next Expansion)
- [x] **Boss theo địa danh**: Thủ Lĩnh riêng cho từng khu vực/địa danh với chiêu đặc trưng.
- [x] **Jutsu mới (`Hiraishin` & `Chidori`)**: Dịch chuyển tức thời tới Kunai đang bay hoặc lướt sét mở khóa theo Level.
- [x] **Bảng điểm & Combo Rank (`S/A/B/C`)**: Tính điểm chuỗi đánh, thời gian dọn đợt và lưu kỷ lục local.

## Tuning Constants (Observed)
- Run `9.6 m/s`, Sprint `13.2 m/s`, Dash `19.5 m/s` (`0.50s` CD), Rasengan Dash `19.0 m/s` (`58` base dmg, `3.2m` AoE, `3.5s` base CD).
- Melee Combo: `22 / 22 / 34` base dmg (`2.85m` reach), Kunai: `24` dmg (`28 m/s`), Clones: `12` dmg (`14s` life).
- Target FPS: `60 FPS` (observed `59.4 FPS` VSync on Intel UHD 630).

## Next Build Order
1. `/test-setup`: Move ad-hoc verification into persistent `tests/` suite.
2. Export Windows build via `export_presets.cfg` (`MillbrookHokage.exe`) and playtest full wave + map switch.
