# Infinite Studio Loop State

- **Version**: v1.37.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 38 -> COMPLETE | Next: Sprint 39 (PENDING)
- **Status**: READY_FOR_SPRINT_39
- **Last Verified Checks (by Sprint 38 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint38_combo_milestone.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.22s mem_delta_mb=0.25 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint38_combo_milestone.png` (`COMBO x10! +8 CK` + gold shockwave + toast `COMBO x10! (+8 CK / +120 pts)`, 0 overlap)
- **Sprint 39 Target (`v1.38.0` — Combo Decay Countdown Bar & Urgent Pulse)**:
  1. **Combo Decay Bar (`rpg_hud.gd`, `main.gd`)**: Add a sleek 3px `combo_bar` directly beneath `score_label` driven by `combo_timer / COMBO_TIMEOUT` (default `1.0` optional parameter in `update_stats()` for full backward compatibility) — visible when `combo >= 2`, glowing gold when healthy and shifting to urgent amber-red pulse when `< 1.2s` remains, hidden when `combo <= 1` or on `KEY_F5`.
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for `combo_bar` visibility (`combo == 0/1` hidden vs `combo >= 2` visible), fill ratio, urgent warning color (`< 1.2s`), and `KEY_F5` / decay reset; capture & inspect `production/qa/evidence/sprint39_combo_decay_bar.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
