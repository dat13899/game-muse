# Infinite Studio Loop State

- **Version**: v1.24.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 25 -> COMPLETE | Next: Sprint 26 (PENDING)
- **Status**: READY_FOR_SPRINT_26
- **Last Verified Checks (by Sprint 25 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`2,804,896` bytes, exit 0)
  - Vulkan Capture `_quit_capture()`: exit 0, `0 ObjectDB leaks` (`sprint25_minimap_snap.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.22s mem_delta_mb=0.25 draw_calls=0`, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint25_minimap_snap.png` (Ichiraku `[R]` orange-gold snap ring + cleanly bounded `Ichiraku ~100m` pill inside 210m bezel, 0 overlap)
- **Sprint 26 Target (`v1.25.0` — Minimap Roof Tag, `[RMB] WP` Hint & Nearest Tracker Quick-Ping)**:
  1. **Hover Roof Tag & `[RMB] WP` Radar Hint (`mission_system.gd`, `data/strings.csv`)**: When `get_hover_snap()` locks onto a rooftop objective (`y >= 3.5` / elevated Scroll or Landmark), include a compact `(Roof)` / `(Nóc)` tag in `_format_snap_label()` and show a tiny `[RMB] WP` micro-hint on the bottom-left edge of `MinimapCanvas` only while `hover_active` (respecting bezel margins & badge clearance).
  2. **Tracker Nearest Quick-Ping (`mission_system.gd`, `main.gd`)**: Allow Left-Clicking the `Nearest` tracker row (or compact click area on the Mission Card) to call `toggle_or_set_waypoint()` straight to `get_nearest_objective()` so players can route immediately without hunting on the radar.
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for `(Roof)`/`(Nóc)` elevation tagging, `[RMB] WP` hover hint state, and Mission Card click-to-ping Nearest toggle; capture & inspect `production/qa/evidence/sprint26_roof_snap_hint.png`, rebuild `build/MillbrookHokage.pck`, verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
