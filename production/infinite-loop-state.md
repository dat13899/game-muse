# Infinite Studio Loop State

- **Version**: v1.14.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 15 -> COMPLETE | Next: Sprint 16 (PENDING)
- **Status**: READY_FOR_SPRINT_16
- **Last Verified Checks (by Sprint 15 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.22s mem_delta_mb=0.25 draw_calls=0`, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint15_minimap_zoom_wp.png` (Minimap `420m`, clean UV region without bottom stretch, Cyan Waypoint 3D + diamond, Low-HP `[R] Ichiraku ~110m`, 0 overlap)
- **Sprint 16 Target (`v1.15.0` — Minimap Ping Click, Waypoint Distance & Capture Cleanup)**:
  1. **Minimap Click-to-Ping & Inverse Projection (`mission_system.gd`, `main.gd`, `data/strings.csv`)**: Add `MinimapCanvas.minimap_to_world()` inverse helper paired with `world_to_minimap()`; allow right/middle click directly inside the Minimap radar (works at both `210m` & `420m` zoom and clamps to city bounds) to drop/clear the Cyan Waypoint Beacon with subtle SFX ping, plus display `• WP ~XXm` in Mission Tracker (VI/EN).
  2. **Capture Shutdown Hygiene (`main.gd`)**: Ensure `_capture()` stops audio/frees `sfx.cleanup()` before `get_tree().quit()` so Vulkan screenshot captures exit cleanly without audio leaks.
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Test `world_to_minimap` <-> `minimap_to_world` roundtrip math (`210m` & `420m`), Minimap mouse-click Waypoint placement/city-bound clamp, and `WP ~XXm` VI/EN tracker line; capture & inspect `production/qa/evidence/sprint16_minimap_ping.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
