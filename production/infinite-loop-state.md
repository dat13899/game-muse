# Infinite Studio Loop State

- **Version**: v1.36.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 37 -> COMPLETE | Next: Sprint 38 (PENDING)
- **Status**: READY_FOR_SPRINT_38
- **Last Verified Checks (by Sprint 37 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint37_legend_auto_reset.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.25s mem_delta_mb=0.25 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint37_legend_auto_reset.png` (`420m` Boss highlight, single-line `[V] Focus: Boss  [RMB: Reset]`, 0 overlap)
- **Sprint 38 Target (`v1.37.0` — 10-Hit Combo Milestone Reward & Wave-Start Filter Reset)**:
  1. **Combo Milestone Bonus (`main.gd`, `data/strings.csv`)**: Award `+8 CK` + `+120` bonus score, subtle chime, golden floating text (`COMBO x10! +8 CK`), and localized VI/EN toast every 10-hit melee/skill combo milestone (`combo == 10, 20, 30...`), cleanly synced with `HUD` and reset on combo drop / `KEY_F5`.
  2. **Wave-Start Radar Reset & Legend Hover Tint (`main.gd`, `mission_system.gd`)**: Ensure `_start_wave()` resets `radar_filter` cleanly to `"all"` (`reset_radar_filter(false)`) and brighten `minimap_legend` text tint slightly when `legend_hovered == true` for clear clickability affordance.
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for 10-hit combo milestone (`+8 CK`, `+120` score, VI/EN toast), `_start_wave()` radar reset, and `minimap_legend` hover tint; capture & inspect `production/qa/evidence/sprint38_combo_milestone.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
