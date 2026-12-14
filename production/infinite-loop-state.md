# Infinite Studio Loop State

- **Version**: v1.8.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 9 -> COMPLETE | Next: Sprint 10 (PENDING)
- **Status**: READY_FOR_SPRINT_10
- **Last Verified Checks (by Sprint 9 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `%TEMP%`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.23s mem_delta_mb=0.26`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint9_hall_of_fame_en.png` (`WAVE CLEARED!` overlay + `Top 3 Hall of Fame:` #1-#3 clean alignment, 0 overlap)
- **Sprint 10 Target (`v1.9.0` — Combat Input E2E, Save Reset UX & Hiraishin Polish)**:
  1. **Tamper Notice & 2-Step Reset Hall of Fame (`main.gd`, `pause_menu.gd`, `data/strings.csv`)**: Surface a localized VI/EN warning toast if `_load_records()` resets a tampered/corrupt save; add a 2-step `Reset Records` -> `Confirm Reset?` button in `pause_menu.gd` that safely clears/resigns `user://hokage_records.json` and updates the UI live.
  2. **Combat Input E2E Smoke (`tests/run_tests.gd`, `tests/unit/combat_math_test.gd`)**: Exercise simulated `InputEventKey` through `root.push_input()` for `KEY_E` (Rasengan), `KEY_Q` (Kunai -> Hiraishin teleport recast), `KEY_4` (Chidori at Lv.2+), and `KEY_B` (Parry rising edge -> `parry_window_t > 0`) plus 2-step reset & tamper notice verification.
  3. **Hiraishin Flash Polish & QA (`main.gd`, `vfx_manager.gd`)**: Spawn a crisp golden Hiraishin flash ring at origin + destination on `[Q]` teleport recast; capture & inspect `production/qa/evidence/sprint10_skills_reset.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites pass with 0 leaks & 0 file-open errors.
