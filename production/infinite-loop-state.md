# Infinite Studio Loop State

- **Version**: v1.21.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 22 -> COMPLETE | Next: Sprint 23 (PENDING)
- **Status**: READY_FOR_SPRINT_23
- **Last Verified Checks (by Sprint 22 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`2,772,656` bytes, exit 0)
  - Vulkan Capture `_quit_capture()`: exit 0, `0 ObjectDB leaks` (`sprint22_boss_ping_legend.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.23s mem_delta_mb=0.26 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint22_boss_ping_legend.png` (Phase 2 double ripple clipped inside Minimap + 2-line Boss legend `◎ Boss` cleanly separated from Boss HUD)
- **Sprint 23 Target (`v1.22.0` — Unified Radar Ripples, `_play_fanfare()` Refactor & VI Legend Visual QA)**:
  1. **`_play_fanfare()` Helper (`main.gd`)**: Consolidate repeated `sfx.trigger_bgm_duck(...) + sfx.play(...)` sequences (Level Up, All Missions Complete, Wave Victory) into a clean `_play_fanfare()` helper (`ponytail` DRY refactor).
  2. **Unified Radar Event Ripples (`mission_system.gd`, `main.gd`)**: Reuse `MinimapCanvas.trigger_radar_ping()` when a Cyan Waypoint is placed (`1.1s` cyan ripple matching 3D shockwave) and when a new wave/Boss spawns (`1.2s` crimson ripple at alive Boss positions).
  3. **VI Legend Visual Audit & E2E Tests (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for Waypoint cyan radar ripple, Wave Boss spawn ripple, and `_play_fanfare()` audio ducking; capture & verify Vietnamese `production/qa/evidence/sprint23_vi_ripples.png` (`HERO_LANG=vi`, checking `◎ Thủ Lĩnh` legend spacing & dual ripples), rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
