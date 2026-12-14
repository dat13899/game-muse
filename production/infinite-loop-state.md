# Infinite Studio Loop State

- **Version**: v1.35.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 36 -> COMPLETE | Next: Sprint 37 (PENDING)
- **Status**: READY_FOR_SPRINT_37
- **Last Verified Checks (by Sprint 36 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint36_filter_nearest.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.24s mem_delta_mb=0.25 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint36_filter_nearest.png` (`420m` Boss highlight, `Nearest: Boss Phố Cát Linh (~524m)`, `[V] Focus: Boss`, red `[★] 524m` compass, 0 overlap)
- **Sprint 37 Target (`v1.36.0` — Auto-Reset Completed Filter & Legend Hover Hint)**:
  1. **Auto-Reset Completed Radar Filter (`mission_system.gd`)**: When `radar_filter == "scroll"` and `scrolls_done >= scrolls_total` (or `radar_filter == "boss"` with zero living Bosses left), automatically reset `radar_filter` back to `"all"` with a short localized toast so players are never stranded on an empty filter.
  2. **Legend Hover `[RMB: Reset]` Hint (`mission_system.gd`, `data/strings.csv`)**: Track `legend_hovered` via `mouse_entered`/`mouse_exited` on `minimap_legend` (cleared on paused/`KEY_F5`); when `legend_hovered && radar_filter != "all"`, append `[RMB: Reset]` / `[P: Đặt lại]` cleanly on the legend line without overflowing the card.
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for auto-reset upon completing last Scroll/Boss and `minimap_legend` hover `[RMB: Reset]` VI/EN visibility; capture & inspect `production/qa/evidence/sprint37_legend_auto_reset.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
