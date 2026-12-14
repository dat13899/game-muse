# Infinite Studio Loop State

- **Version**: v1.38.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 39 -> COMPLETE | Next: Sprint 40 (PENDING)
- **Status**: READY_FOR_SPRINT_40
- **Last Verified Checks (by Sprint 39 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint39_combo_decay_bar.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.25s mem_delta_mb=0.26 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint39_combo_decay_bar.png` (`Combo x12` + urgent amber-red `combo_bar` cleanly above `badge_row`, 0 overlap)
- **Sprint 40 Target (`v1.39.0` — Combat Shake & Hit-Stop Accessibility Toggle)**:
  1. **Signed `combat_shake` Setting (`main.gd`, `pause_menu.gd`, `data/strings.csv`)**: Add `combat_shake: bool = true` (persisted & SHA-256 signed in `user://hokage_records.json` with capture-mode guard) and a compact `Shake: ON/OFF` (`Rung/Khựng: BẬT/TẮT`) toggle button on `pause_menu.gd` (staying cleanly inside 720p). When `false`, suppress `cam_shake` and `hitstop_t` freeze frames on hits/parries/explosions.
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for `combat_shake` toggle VI/EN, SHA-256 save/tamper roundtrip, and zero `cam_shake` / `hitstop_t` when `combat_shake == false`; capture & inspect `production/qa/evidence/sprint40_shake_toggle_ui.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
