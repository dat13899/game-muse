# Infinite Studio Loop State

- **Version**: v1.34.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 35 -> COMPLETE | Next: Sprint 36 (PENDING)
- **Status**: READY_FOR_SPRINT_36
- **Last Verified Checks (by Sprint 35 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`savepack: end`, exit 0)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint35_legend_filter.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.24s mem_delta_mb=0.25 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint35_legend_filter.png` (VI: 4 Scroll dots highlighted with `▲`, non-matching dots dimmed `0.28`, single-line `[V] Lọc: Bí Kíp`, 0 overlap)
- **Sprint 36 Target (`v1.35.0` — 1-Click Radar Reset & Filtered Nearest Routing)**:
  1. **1-Click Radar Reset (`mission_system.gd`, `main.gd`)**: Pressing `Shift+V` or `MOUSE_BUTTON_RIGHT` on `minimap_legend` immediately resets `radar_filter` to `"all"` (`accept_event()`, keeping `rmb_held == false`).
  2. **Filter-Aware `get_nearest_objective()` (`mission_system.gd`)**: When `radar_filter != "all"`, `get_nearest_objective()` and `ping_nearest_objective()` prioritize the nearest matching target (`"scroll"`, `"boss"`, or `"ramen"` Ichiraku), falling back to default if none remain in that filter.
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for `Shift+V` & `RMB` `minimap_legend` 1-click reset (`rmb_held == false`) and filter-aware `get_nearest_objective()` / `ping_nearest_objective()`; capture & inspect `production/qa/evidence/sprint36_filter_nearest.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
