# Infinite Studio Loop State

- **Version**: v1.16.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 17 -> COMPLETE | Next: Sprint 18 (PENDING)
- **Status**: READY_FOR_SPRINT_18
- **Last Verified Checks (by Sprint 17 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`2,730,400` bytes, exit 0)
  - Vulkan Capture `_quit_capture()`: `CAPTURE_EXIT=0`, `0 ObjectDB leaks`
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.22s mem_delta_mb=0.25 draw_calls=0`, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint17_waypoint_compass.png` (Cyan edge compass arrow + `90m` above Hotbar, matched with Minimap `210m` & `• WP ~90m`, 0 overlap)
- **Sprint 18 Target (`v1.17.0` — Low-HP Ichiraku Compass Pointer & Drone World Quick-Ping)**:
  1. **Shared Offscreen Low-HP Ichiraku Pointer (`mission_system.gd`, `rpg_hud.gd`)**: Reuse `project_offscreen_compass()` to render a warm orange `[R] XXm` edge compass arrow alongside any Cyan Waypoint arrow whenever `low_hp_aid` is active and `city.ramen_pos` is offscreen (hidden once player heals above `45%` or looks directly at Ichiraku).
  2. **World Ground Quick-Ping (`main.gd`, `mission_system.gd`)**: Add a concise camera-ray ground projection helper (`project_screen_to_city_ground`) so `Alt + Right/Middle Click` (or Right-Click in Drone mode outside HUD/Minimap) drops a Cyan Waypoint directly on street ground clamped within `city.get_map_half_bound()`.
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Test dual offscreen compass arrows (Cyan `WP` + Orange `[R]`) and screen-to-ground Drone quick-ping projection; capture & inspect `production/qa/evidence/sprint18_lowhp_compass.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
