# Infinite Studio Loop State

- **Version**: v1.27.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 28 -> COMPLETE | Next: Sprint 29 (PENDING)
- **Status**: READY_FOR_SPRINT_29
- **Last Verified Checks (by Sprint 28 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint28_elevation_drone_jump.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.24s mem_delta_mb=0.25 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint28_elevation_drone_jump.png` (Drone view centered on rooftop Cyan Waypoint `WP ~99m ▲` + toast `Drone jumped to Cyan Waypoint!` + `[★] 49m`, 0 overlap)
- **Sprint 29 Target (`v1.28.0` — Tracker Elevation `▲`/`▼` & `Alt+Click` Card Drone Jump)**:
  1. **Tracker Elevation `▲`/`▼` Readout (`mission_system.gd`)**: Reuse `get_elevation_suffix()` inside `_refresh_tracker()` for both `• WP ~XXm ▲/▼` and `Nearest: ... (~XXm ▲/▼)` (VI/EN) so rooftop vs ground targets are immediately clear on the Mission Card.
  2. **`Alt+Left-Click` Mission Card Drone Jump (`mission_system.gd`, `main.gd`)**: Handle `Alt+Left-Click` on `mission_card` when `has_waypoint == true` (emitting signal -> `jump_drone_to_waypoint()` without conflicting with `Shift+Click` Ichiraku or normal click `Nearest`, keeping `action_lock == 0.0`).
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for tracker `▲`/`▼` VI/EN text and `Alt+Left-Click` on `mission_card` jumping Drone cleanly to `waypoint_pos`; capture & inspect `production/qa/evidence/sprint29_tracker_alt_jump.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
