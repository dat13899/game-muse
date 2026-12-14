# Infinite Studio Loop State

- **Version**: v1.33.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 34 -> COMPLETE | Next: Sprint 35 (PENDING)
- **Status**: READY_FOR_SPRINT_35
- **Last Verified Checks (by Sprint 34 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint34_minimap_wheel.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.24s mem_delta_mb=0.25 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint34_minimap_wheel.png` (District `420m` + Cyan-bordered badge + `[LMB/Wheel] 210↔420` micro-hint in top bezel, 0 overlap)
- **Sprint 35 Target (`v1.34.0` — Minimap Legend Focus Filter `[V]` / Click)**:
  1. **Minimap Radar Focus Filter (`mission_system.gd`, `main.gd`, `data/strings.csv`)**: Add `radar_filter` (`"all"`, `"scroll"`, `"boss"`, `"ramen"`) cycled cleanly via **`[V]`** (`KEY_V`) or clicking **`minimap_legend`** (`MOUSE_BUTTON_LEFT`, `accept_event()`, keeping `action_lock == 0.0`) — dimming non-selected radar dots and emphasizing matching markers with a crisp ring + compact VI/EN filter tag on `minimap_legend` (reset cleanly to `"all"` on `KEY_F5`).
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for `KEY_V` & `minimap_legend` `MOUSE_BUTTON_LEFT` cycling (`all -> scroll -> boss -> ramen -> all`), `action_lock == 0.0`, VI/EN filter label, and `KEY_F5` reset; capture & inspect `production/qa/evidence/sprint35_legend_filter.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
