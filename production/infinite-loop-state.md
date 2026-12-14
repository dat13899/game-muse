# Infinite Studio Loop State

- **Version**: v1.28.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 29 -> COMPLETE | Next: Sprint 30 (PENDING)
- **Status**: READY_FOR_SPRINT_30
- **Last Verified Checks (by Sprint 29 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint29_tracker_alt_jump.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.24s mem_delta_mb=0.25 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint29_tracker_alt_jump.png` (`Nearest: ... (~99m ▲)`, `• WP ~99m ▲`, single-line `[LMB: Ping Nearest] [Alt+Click: Drone]`, Drone centered at rooftop Waypoint, 0 overlap)
- **Sprint 30 Target (`v1.29.0` — Minimap Waypoint Elevation `▲`/`▼` & `Right-Click` Card Clear WP)**:
  1. **Minimap Waypoint `▲`/`▼` Indicator (`mission_system.gd`)**: Reuse `get_elevation_suffix(waypoint_pos.y, player_y)` inside `MinimapCanvas._draw()` to render a crisp compact `▲` or `▼` beside the Cyan Waypoint diamond whenever elevation differs by `>= 3.5m` (clamped neatly inside bezel).
  2. **`Right-Click` Mission Card Clear Waypoint (`mission_system.gd`, `data/strings.csv`)**: Handle `MOUSE_BUTTON_RIGHT` inside `_on_mission_card_gui_input()` when `has_waypoint == true` to clear the active Waypoint (`clear_waypoint()`, `TOAST_WAYPOINT_CLEARED`, `waypoint_changed(false, Vector3.ZERO)`, `accept_event()` so `rmb_held` camera look is never triggered).
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for Minimap `▲`/`▼` Waypoint state and `Right-Click` on `mission_card` clearing Waypoint with `rmb_held == false`; capture & inspect `production/qa/evidence/sprint30_minimap_elev_clear.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
