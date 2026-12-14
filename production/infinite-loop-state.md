# Infinite Studio Loop State

- **Version**: v1.17.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 18 -> COMPLETE | Next: Sprint 19 (PENDING)
- **Status**: READY_FOR_SPRINT_19
- **Last Verified Checks (by Sprint 18 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`2,738,992` bytes, `EXPORT_EXIT=0`)
  - Vulkan Capture `_quit_capture()`: `CAPTURE_EXIT=0`, `0 ObjectDB leaks`
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.20s mem_delta_mb=0.25 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint18_lowhp_compass.png` (dual offscreen compass: Cyan `WP 92m` left edge + Orange `[R] 110m` safely below Mission Card, 0 overlap)
- **Sprint 19 Target (`v1.18.0` — Nearest Objective Offscreen Compass & Quick-Ping Pulse)**:
  1. **Nearest Objective Offscreen Pointer (`mission_system.gd`, `pause_menu.gd`, `main.gd`, `data/strings.csv`)**: Reuse `WaypointCompassCanvas` + `project_offscreen_compass()` to show a subtle offscreen gold/red pointer (`[★] XXm` nearest Scroll or Boss) when outside the viewport, controlled by a signed `compass_obj: bool = true` toggle in Pause Menu (`user://hokage_records.json` SHA-256).
  2. **Quick-Ping 3D Ground Pulse (`mission_system.gd`, `main.gd`, `vfx_manager.gd`)**: Trigger an expanding Cyan ring shockwave at the target ground point when `ping_waypoint_at()` places a beacon via `[G]`, Minimap Ping, or World Quick-Ping (`Alt+Click` / Drone Right-Click).
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Test `compass_obj` offscreen marker + SHA-256 setting toggle (VI/EN) and Quick-Ping ground pulse; capture & verify `production/qa/evidence/sprint19_objective_compass.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
