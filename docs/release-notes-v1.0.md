# Release Notes & Changelog — v1.0.0

## Millbrook Hokage 3D (`Godot 4.3 Mobile`)
- **World**: Real OpenStreetMap ~2 km² 3D city (`city_builder.gd`, `tools/fetch_osm_map.py`) with 4×4 chunks, rooftop parkour, water-running, 32 moving traffic cars, and Ichiraku Ramen healing hub.
- **Character**: 25-bone Adult Hokage Naruto (`models/hero.glb`) with 28 Richard Williams-keyed animations and seamless 1-piece flexible cloth cloak (`toon_chibi.gdshader` + `chibi_outline.gdshader`).
- **Combat & Progression**: Mouse+WASD Soft Lock-On, 3-hit Taijutsu Combo, Rasengan, Kunai + Hiraishin teleport, Kage Bunshin AI clones, Chidori (`Lv.2+`), Landmark Bosses, EXP/Level-Up, Combo Rank `S/A/B/C`, and `user://hokage_records.json` persistence.
- **UI & Audio**: Title / Pause / Victory / Defeat menus, 320×320 Minimap radar, RPG HUD, 12 procedural SFX + 8s pentatonic BGM loop, `export_presets.cfg`.

## Launch Guide
- Run `run_game.bat` (or open in Godot 4.3 and press `F5`).
- Switch cities anytime via `switch_map.bat` or in-game `Esc` Pause Menu.

---

## v1.1.0 — Sprint 2 (VI/EN Runtime Localization Propagation)
- **Language Propagation**: Added `language_changed(code)` signal in `pause_menu.gd` wired through `main.gd` to `rpg_hud.set_language(code)` and `missions.set_language(code)`.
- **HUD & Mission Tracker EN/VI**: Updated `[F1]` controls overlay, top hint bar, score/best line, skill hotbar labels/status (`Attack`, `Clones`, `Dash`, `Ready`, `Low CK`), and mission tracker (`HOKAGE MISSIONS`, `Hokage Scrolls`, `Landmark Patrol`, `Rogue Ninjas`, `Nearest`) plus expanded `data/strings.csv` and `pause_menu.gd` settings/quit labels.
- **Verification**: Added VI/EN propagation assertions in `tests/run_tests.gd`, rebuilt `build/MillbrookHokage.pck`, verified `--main-pack` test pass, and inspected `production/qa/evidence/ui_en_hud.png`.

---

## v1.2.0 — Sprint 3 (Language Persistence, 3D/Toast Localization & Perfect Parry)
- **VI/EN Persistence & 3D/Toast Localization**: Persisted `"lang"` (`"vi"` / `"en"`) in `user://hokage_records.json` (`_save_records()` / `_load_records()`), synced `pause_menu`, `rpg_hud`, `missions`, `city_builder`, and `enemy_manager` on startup and `language_changed`, added `set_language(code)` on `city_builder.gd` (`ramen_label`) and `enemy_manager.gd` (3D enemy/boss `tag` + `get_active_boss_info` prefix), and localized gameplay toasts and menu summaries in `main.gd`.
- **Perfect Parry**: Tracked `0.26s` `parry_window_t` on `is_blocking` rising edge (`B`/`Ctrl`); blocking inside the window negates 100% damage, restores `+15 CK`, triggers gold shockwave + `"PARRY! +15 CK"` floating text + `"pickup"` SFX, and staggers nearby enemies within `3.2m`.
- **Verification**: Added language persistence, 3D label localization, and Perfect Parry assertions in `tests/run_tests.gd`; passed unit, integration, soak, and `--main-pack` tests against rebuilt `build/MillbrookHokage.pck`.
