# Infinite Studio Loop State

- **Version**: v1.29.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 30 -> COMPLETE | Next: Sprint 31 (PENDING)
- **Status**: READY_FOR_SPRINT_31
- **Last Verified Checks (by Sprint 30 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`savepack: end`, exit 0)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint30_minimap_elev_clear.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.23s mem_delta_mb=0.25 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint30_minimap_elev_clear.png` (Cyan Waypoint `▲` triangle + `• WP ~99m ▲` + 1-line `[LMB: Ping Nearest] [Alt+Click: Drone]`, 0 overlap)
- **Sprint 31 Target (`v1.30.0` — Minimap Objective `▲`/`▼` Elevation & Card Zoom Toggle)**:
  1. **Shared Minimap `▲`/`▼` Elevation Helper (`mission_system.gd`)**: Extract `_draw_elev_triangle()` reused by Cyan Waypoint AND elevated/depressed active Scrolls & Landmark Bosses on `MinimapCanvas` (`|y - p_y| >= 3.5m`) when at tactical `210m` zoom.
  2. **Mission Card `Middle-Click` Zoom Toggle & `[RMB: Clear]` Hint (`mission_system.gd`, `data/strings.csv`)**: Handle `MOUSE_BUTTON_MIDDLE` inside `_on_mission_card_gui_input()` to toggle radar zoom (`210m <-> 420m`, `accept_event()`), and show compact `[RMB: Clear]`/`[P: Xóa]` hint cleanly when `card_hovered && has_waypoint` (keeping 1-line footer fit).
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for Scroll/Boss `▲`/`▼` radar elevation (`210m` vs `420m`) and `Middle-Click` Mission Card zoom toggle; capture & inspect `production/qa/evidence/sprint31_radar_obj_elev.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
