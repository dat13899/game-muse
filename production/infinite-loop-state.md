# Infinite Studio Loop State

- **Version**: v1.18.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 19 -> COMPLETE | Next: Sprint 20 (PENDING)
- **Status**: READY_FOR_SPRINT_20
- **Last Verified Checks (by Sprint 19 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`2,751,040` bytes, exit 0)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint19_objective_compass.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.22s mem_delta_mb=0.25 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint19_objective_compass.png` (gold `[★] 70m` + Cyan `WP 86m` separated offscreen pointers matching `Nearest: Hokage Scroll (~70m)`, 0 overlap)
- **Sprint 20 Target (`v1.19.0` — Minimap Ping-to-Toggle, Nearest Boss Tracker & BGM Toggle)**:
  1. **Minimap/World Ping-to-Cancel (`mission_system.gd`)**: Clicking via Minimap Ping or World Quick-Ping within `< 12m` of an already active Waypoint cleanly toggles/clears it with `TOAST_WAYPOINT_CLEARED` + ping SFX.
  2. **Tracker Nearest Boss Fallback (`mission_system.gd`, `data/strings.csv`)**: After Scrolls and Landmarks are complete, reuse `get_nearest_objective()` so `Nearest` in the Mission Tracker updates live to the closest living Boss / Rogue Ninja (`~XXm`, VI/EN).
  3. **Independent BGM Toggle & QA (`sfx_manager.gd`, `pause_menu.gd`, `main.gd`, `tests/*`)**: Add signed `bgm_enabled: bool = true` (SHA-256 `user://hokage_records.json` + capture guard) and a compact `BGM: ON/OFF` toggle on the Pause Menu audio row (keeping 720p panel clearance); add unit/E2E tests, capture & inspect `production/qa/evidence/sprint20_boss_nearest_bgm.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
