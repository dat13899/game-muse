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

---

## v1.3.0 — Sprint 4 (Magnetic HP/Chakra Orbs & Remaining VI/EN Localization)
- **Magnetic HP/Chakra Orbs (`enemy_manager.gd`, `main.gd`)**: Defeated enemies (`hp <= 0`) drop a glowing, rotating emerald Chakra/HP Orb (`SphereMesh`, `MAX_ORBS = 16` cap, `35s` TTL, cleared on `respawn_wave()` and `F5` reset); within `3.5m` orbs smoothly magnetize toward Naruto and auto-collect under `1.4m`, restoring `+12 HP` & `+20 CK` (clamped), playing `"pickup"` SFX, spawning shockwave + floating text VFX, and showing a localized toast.
- **Complete VI/EN Localization (`pause_menu.gd`, `mission_system.gd`, `data/strings.csv`)**: Migrated `_on_switch_map(...)` status messages to `data/strings.csv` (`MENU_MAP_NO_PY`, `MENU_MAP_LOADING`, `MENU_MAP_ERR`) with live `set_language()` refresh, and updated `mission_system.gd` fallback intersection landmarks (`"Ngã tư %s #%d"` / `"Intersection %s #%d"`) so `set_language()` updates both tracker text and 3D `Label3D` beacons; lowered `toast_label` slightly (`y = 52..92`) to prevent overlap with the top hint bar.
- **Verification**: Expanded `tests/run_tests.gd` with orb drop/magnet/heal/cap and `pause_menu` + fallback landmark VI/EN assertions; captured `production/qa/evidence/sprint4_parry_en.png`; rebuilt `build/MillbrookHokage.pck` and verified all unit, integration (source & `--main-pack`), and soak tests pass.

---

## v1.4.0 — Sprint 5 (Combat Variety, Camera Polish & Build Hygiene)
- **Ranged Kunai Rogue Ninjas (`enemy_manager.gd`)**: Assigned `kind = "ranged"` (sky-cyan tag, slate-teal cloak) to 2 of 6 patrolling ninjas; they maintain `6m..12m` range, telegraph (`kunai_windup`), and fire glowing Kunai projectiles (`MAX_ENEMY_PROJECTILES = 24` cap, cleared on `respawn_wave()` / `F5`). Perfect Parrying an incoming Kunai negates damage, grants CK, and staggers/damages the ranged thrower via `handle_parry()`.
- **Consecutive Perfect Parry Streak (`main.gd`, `data/strings.csv`)**: Chaining Perfect Parries within `4.0s` increments `parry_streak` (`x2`, `x3`, ...), granting `+5 * min(streak, 4)` extra CK, `+100 * streak` bonus score, `"PARRY xN!"` floating text, and localized VI/EN toast (`TOAST_PARRY_STREAK`); resets on `4.0s` expiry or taking a hit.
- **Camera & Soft Lock-On Wall Polish (`main.gd`)**: Added smooth `lerp_angle` camera yaw & lock-on framing (`cam_yaw_smooth`, `cam_dist_smooth`) plus ray-sampled building collision clamping (`compute_safe_camera_dist`) and floor-height clamping to prevent wall clipping in narrow alleys.
- **Packaging Hygiene & QA (`export_presets.cfg`, `tests/run_tests.gd`, `tests/unit/combat_math_test.gd`, `tests/helpers/test_helpers.gd`)**: Excluded `production/qa/evidence/*` from `.pck` export, added fail-fast `Helpers.check`/`quit(1)` + watchdog assertions for ranged Kunai, parry streak rewards/reset, VI/EN streak strings, and camera wall clamping; captured `production/qa/evidence/sprint5_combat_streak.png`, rebuilt `build/MillbrookHokage.pck`, and verified all unit, integration (source & `--main-pack`), and soak suites pass.

---

## v1.5.0 — Sprint 6 (Live-Ops Wave Modifiers, Hokage Seal Progression & AV Telegraph)
- **Wave Modifiers (`enemy_manager.gd`, `mission_system.gd`, `main.gd`, `data/strings.csv`)**: Added per-wave modifiers (`Wave 1`: Standard Patrol / Tuần tra chuẩn; `Wave 2`: Chakra Surge / Bùng nổ Chakra — faster CK regen & `+5 CK` orb bonus; `Wave 3`: Ambush Squad / Đội phục kích — higher Ranged Ninja ratio & `+25%` score; `Wave 4+`: Hokage Trial / Thử thách Hokage — faster enemies & `1.5x` score), displayed live in the Mission Tracker and localized wave-start toast (`set_language()` updates VI/EN).
- **Mastery Progression & Records (`main.gd`, `rpg_hud.gd`)**: Persisted `"best_streak"` and `"best_combo"` in `user://hokage_records.json` (with `is_capture_mode` write guard), added **Hokage Seal** passive at `Lv.3+` (`-20%` Kunai CD `0.40s -> 0.32s`, `+0.04s` Perfect Parry window `0.26s -> 0.30s`, HUD badge + unlock toast), and displayed `Best Streak` + `Best Combo` across Title / Pause / Victory / Defeat summaries (VI/EN). Also fixed bottom-left RPG hotbar vertical anchoring (`offset_top = -156`) to prevent bottom clipping.
- **AV Telegraph & Verification (`sfx_manager.gd`, `enemy_manager.gd`, `tests/run_tests.gd`, `tests/unit/combat_math_test.gd`)**: Added rising-pitch polyphonic `play_parry_streak(streak)` audio while preserving the 12 base SFX, attached emissive `CapsuleMesh` `"Trail"` ribbons to enemy Kunai/Shuriken projectiles, expanded unit/integration tests for Wave Modifiers, `best_streak`, capture-mode save guard, Lv.3 Hokage Seal, and projectile trails; captured `production/qa/evidence/sprint6_wave_modifier.png`, rebuilt `build/MillbrookHokage.pck`, and verified all unit, integration (source & `--main-pack`), and soak suites pass.

---

## v1.6.0 — Sprint 7 (Boss Stance Break, HUD Polish & Tech Debt Cleanup)
- **Boss Stance / Guard Break (`enemy_manager.gd`, `main.gd`, `rpg_hud.gd`, `data/strings.csv`)**: Added `max_stance = 100.0` posture meter to Landmark Bosses (visible on both the top-center Boss HUD `boss_stance_bar` and 3D overhead bar). Strong skills (`Rasengan` 42, `Chidori` 48), `Attack_3` combo finisher (32), and `Perfect Parry` (38) heavily deplete Boss Stance; hitting `0` triggers `STANCE BROKEN!` (`broken_t = 2.8s`), stunning the boss in place, amplifying incoming damage by `1.5x`, bursting a gold shockwave + floating text + localized VI/EN toast (`PHÁ THẾ! x1.5 ST` / `STANCE BROKEN! x1.5 DMG`), and slowly regenerating Stance (`10.0/s`) after stun recovery with a `1.5s` re-break grace window.
- **Live Parry Streak HUD & Seal Cooldown Polish (`rpg_hud.gd`, `main.gd`)**: Added a gold `Parry Streak` pill (`Parry xN · 3.2s` / `Phản đòn xN · 3.2s`) next to Score/Combo when `parry_streak > 0` (hidden at `0`, localized via `set_language()`), updated sub-second skill cooldown formatting to two decimals so `Lv.3 Hokage Seal` Kunai displays `0.32s` (vs `0.40s`), and shifted `toast_label` below `boss_panel` whenever a Boss HUD is active so UI elements never overlap.
- **Tech Debt, Leak Audit & Verification (`sfx_manager.gd`, `pause_menu.gd`, `export_presets.cfg`, `tests/*`)**: Added `SfxManager.cleanup()` (`_exit_tree()`) and `Helpers.quit_clean()` to stop audio players and free scene roots cleanly, eliminating `ObjectDB instances leaked at exit` warnings across all headless test suites; added `res://data/strings.*.translation` fallback in `pause_menu.gd` for standalone `.pck` runs alongside `data/*.csv` in `export_presets.cfg` `include_filter` (keeping `production/qa/evidence/*` excluded); expanded `tests/unit/combat_math_test.gd` and `tests/run_tests.gd` with Stance Break, Parry Streak HUD, and `0.32s` Seal assertions; captured & verified `production/qa/evidence/sprint7_stance_break.png`, rebuilt `build/MillbrookHokage.pck`, and verified all 4 suites pass (`combat_math_test.gd`, `run_tests.gd` source & `--main-pack`, `soak_and_perf_test.gd`).

---

## v1.7.0 — Sprint 8 (Boss Phase 2 Enrage, VFX/Prop Perf & Save Integrity)
- **Boss Phase 2 Enrage (`enemy_manager.gd`, `main.gd`, `rpg_hud.gd`, `data/strings.csv`)**: When a Landmark Boss drops below `50% HP` (once per spawn), it enters **Phase 2** (`boss_phase2_entered` signal), firing a red-gold double shockwave + localized VI/EN toast (`BOSS PHA 2: CUỒNG NỘ!` / `BOSS PHASE 2: HOKAGE FURY!`) and showing `[PHA 2]` / `[PHASE 2]` with fiery border styling on both Boss HUD and 3D overhead label. Phase 2 increases chase/attack cadence, upgrades boss shuriken volleys from 3 to 5 (`[-0.44..0.44]`), and upgrades the telegraphed `aoe_windup` slam (`boss_ring` ground telegraph) to also launch a 4-way **Cross Wave** of parriable projectiles; state resets cleanly on boss death, `respawn_wave()`, and `F5`.
- **Perf & VFX Pooling (`vfx_manager.gd`, `city_builder.gd`, `tests/smoke/soak_and_perf_test.gd`)**: Added shared `TorusMesh`/`StandardMaterial3D` resources plus bounded `MeshInstance3D` & `Label3D` node pools (`MAX_POOL = 24`) and `_exit_tree()` `cleanup()` in `vfx_manager.gd` to eliminate per-hit VFX allocation churn; tightened `visibility_range_end` across small city props (`streetlamps 200..220m`, `steles 180m`, `ramen ring/stall 150..240m`, `rooftop tanks 260m`, `tree trunks 260m`, `parked/traffic cars 300..360m`, `tree crowns 620m`); updated `soak_and_perf_test.gd` to log `draw_calls` and enforce `mem_delta_mb <= 1.0`.
- **Save Integrity & QA (`main.gd`, `tests/*`)**: Added salted SHA-256 checksum (`"sig"`) and strict integer bounds clamping (`best_score`, `best_combo`, `best_streak`, `best_wave`) for `user://hokage_records.json`, with 1-time migration for legacy saves lacking `"sig"`, clean reset + warning on tampered or out-of-bounds files, and preserved `is_capture_mode` write guard; expanded unit/integration tests, captured & verified `production/qa/evidence/sprint8_boss_phase2.png`, rebuilt `build/MillbrookHokage.pck`, and verified all 4 suites pass with `0 ObjectDB instances leaked`.

---

## v1.8.0 — Sprint 9 (Input Smoke E2E, Top-3 Hall of Fame & Boss Phase 2 Audio)
- **Top-3 Hall of Fame (`main.gd`, `pause_menu.gd`, `data/strings.csv`)**: Extended `user://hokage_records.json` with a bounded `top_runs` array (max 3 entries: `score`, `wave`, `streak`, `rank`), included in the salted SHA-256 `"sig"` checksum and tamper validation; added `_record_run()` sorting by descending `score` then `wave` on Victory / Defeat / `F5` run wrap-up (respecting the `is_capture_mode` write guard) and localized VI/EN Top-3 rows in `format_records_summary()` across Title / Pause / Victory / Defeat overlays with `AUTOWRAP_WORD_SMART` layout safety.
- **Boss Phase 2 Roar SFX (`sfx_manager.gd`, `main.gd`, `tests/run_tests.gd`)**: Added procedural `"phase2_roar"` (low bass sweep + resonant gong, 13th SFX) triggered on `enemies.boss_phase2_entered` and cleaned up cleanly via `SfxManager.cleanup()` (`0 ObjectDB leaks`).
- **E2E Input Smoke & QA (`tests/unit/combat_math_test.gd`, `tests/run_tests.gd`)**: Added real `SceneTree` `InputEventKey` smoke coverage via `root.push_input()` (`KEY_F1` help panel toggle, `KEY_M` audio mute toggle, `KEY_F5` clean round/wave/orbs/projectiles/HP/CK reset), `top_runs` sort/cap/tamper-rejection tests, and captured & verified `production/qa/evidence/sprint9_hall_of_fame_en.png`.

---

## v1.9.0 — Sprint 10 (Combat Input E2E, Save Reset UX & Hiraishin Polish)
- **Tamper Notice & 2-Step Reset Hall of Fame (`main.gd`, `pause_menu.gd`, `data/strings.csv`)**: Added `save_tamper_detected` flag in `_load_records()` with localized VI/EN `SAVE_TAMPER_RESET` toast & Pause/Start menu notice (suppressed automatically during `is_capture_mode`), plus a 2-step **Reset Records / Xóa Kỷ Lục** button (`3.5s` `Confirm Reset?` / `Xác nhận Xóa?` timeout window -> `reset_records_requested` signal) clearing `best_score`, `best_combo`, `best_streak`, `best_wave`, and `top_runs`, re-signing `user://hokage_records.json` with SHA-256, and updating Pause/HUD UI immediately (with live `set_language()` sync).
- **Hiraishin Gold Flash (`main.gd`, `vfx_manager.gd`)**: Added `VfxManager.spawn_hiraishin_flash(from_pos, to_pos)` on `[Q]` Hiraishin teleport, spawning pooled gold shockwaves at both origin and destination plus `"HIRAISHIN!"` floating text (`MAX_POOL = 24`, zero leaks).
- **Combat Input E2E & Verification (`tests/unit/combat_math_test.gd`, `tests/run_tests.gd`)**: Extended `root.push_input(InputEventKey)` E2E smoke tests (unpaused, overlay closed) for `KEY_E` (Rasengan), `KEY_Q` x2 (Kunai throw -> Hiraishin teleport + Gold Flash + kunai cleanup), `KEY_4` (`Lv.2+` Chidori), and `KEY_B` rising-edge Perfect Parry (`parry_window_t > 0.0`), plus 2-step Reset Records and `SAVE_TAMPER_RESET` assertions; captured & verified `production/qa/evidence/sprint10_skills_reset.png`, rebuilt `build/MillbrookHokage.pck`, and passed all 4 suites with `0 ObjectDB leaks` and `0 file-open errors`.
