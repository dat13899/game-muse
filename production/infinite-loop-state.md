# Infinite Studio Loop State

- **Version**: v1.30.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 31 -> COMPLETE | Next: Sprint 32 (PENDING)
- **Status**: READY_FOR_SPRINT_32
- **Last Verified Checks (by Sprint 31 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint31_radar_obj_elev.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.23s mem_delta_mb=0.25 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint31_radar_obj_elev.png` (Minimap `210m` Scroll/Boss/WP `▲` triangles + clean `mission_card` hover footer, 0 overlap)
- **Sprint 32 Target (`v1.31.0` — Minimap `MMB` Zoom Toggle & Landmark `▲`/`▼` Elevation)**:
  1. **Landmark `▲`/`▼` Radar Elevation (`mission_system.gd`)**: Reuse `get_marker_elev_badge()` & `_draw_elev_triangle()` for active unpatrolled Landmarks at `210m` tactical zoom (`|y - p_y| >= 3.5m`, hidden at `420m` or once patrolled).
  2. **Minimap `Middle-Click` Zoom Toggle (`mission_system.gd`, `data/strings.csv`)**: Handle `MOUSE_BUTTON_MIDDLE` directly inside `MinimapCanvas._gui_input()` to toggle radar zoom (`210m <-> 420m` via `toggle_minimap_zoom()`, `accept_event()`, leaving `MOUSE_BUTTON_RIGHT` for Waypoint Ping/Clear), and update the hover micro-hint concisely to `[RMB] WP · [MMB] Zoom` (VI/EN).
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for Landmark `▲`/`▼` at `210m` vs `420m`, `MinimapCanvas` `MOUSE_BUTTON_MIDDLE` zoom toggle without altering `waypoint_pos`, and hover micro-hint VI/EN fit; capture & verify `production/qa/evidence/sprint32_minimap_mmb_lm.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
