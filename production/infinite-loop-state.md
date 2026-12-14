# Infinite Studio Loop State

- **Version**: v1.20.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 21 -> COMPLETE | Next: Sprint 22 (PENDING)
- **Status**: READY_FOR_SPRINT_22
- **Last Verified Checks (by Sprint 21 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`2,772,352` bytes, `PACK_EXIT:0`)
  - Vulkan Capture `_quit_capture()`: `CAP_EXIT:0`, `0 ObjectDB leaks` (`sprint21_boss_ring_duck.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, `UNIT_EXIT:0`, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.23s mem_delta_mb=0.26 draw_calls=0`, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint21_boss_ring_duck.png` (Boss Phase 2 double gold-orange Minimap halo vs red Rogue Ninjas + clean non-overlapping HUD)
- **Sprint 22 Target (`v1.21.0` — Minimap Boss Legend + Radar Ripple, Fanfare Ducking & `main.gd` Capture Cleanup)**:
  1. **Minimap Boss Legend & Phase 2 Radar Ripple (`mission_system.gd`, `data/strings.csv`, `main.gd`)**: Add compact `[◎] Boss` / `◎ Thủ Lĩnh` indicator cleanly to `HUD_MINIMAP_LEGEND` (keeping single-line width without overflow) and trigger a 1.6s expanding gold-crimson radar ripple on `MinimapCanvas` at Boss position when `boss_phase2_entered` fires (cleared cleanly on `KEY_F5`).
  2. **Fanfare BGM Ducking & `main.gd` Capture Hygiene (`sfx_manager.gd`, `main.gd`)**: Reuse `trigger_bgm_duck()` for subtle `-3.0 dB` (`0.9s`) ducking on Level-Up & Wave Victory fanfare chimes; inspect and remove the duplicate `elif pose_env == "sprint20_boss_nearest_bgm":` branch in `main.gd` (`ponytail` cleanup).
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for Phase 2 radar ripple (`boss_phase2_entered` & `F5` clear), Boss Minimap legend VI/EN, and Level-Up/Victory ducking; capture & verify `production/qa/evidence/sprint22_boss_ping_legend.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
