# Infinite Studio Loop State

- **Version**: v1.39.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 40 -> COMPLETE | Next: Sprint 41 (PENDING)
- **Status**: READY_FOR_SPRINT_41
- **Last Verified Checks (by Sprint 40 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint40_shake_toggle_ui.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.24s mem_delta_mb=0.26 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint40_shake_toggle_ui.png` (`PAUSED - HOKAGE MENU` 520px with two 3-col toggle rows `Shake/FX: ON`, 0 overlap)
- **Sprint 41 Target (`v1.40.0` — Floating Damage Numbers Toggle)**:
  1. **Signed `show_dmg_nums` Setting (`vfx_manager.gd`, `main.gd`, `pause_menu.gd`, `data/strings.csv`)**: Add `show_dmg_nums: bool = true` (SHA-256 signed in `user://hokage_records.json` with capture-mode guard) and `vfx.set_damage_numbers_enabled(on: bool)` so floating combat popups are cleanly suppressed when `false`. Add compact `Dmg Popups: ON/OFF` (`Số ST: BẬT/TẮT`) toggle in `pause_menu.gd` keeping 720p panel clearance.
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for `show_dmg_nums` toggle VI/EN, SHA-256 roundtrip/tamper rejection, and `vfx.spawn_damage_num()` suppression when `false`; capture & inspect `production/qa/evidence/sprint41_dmg_toggle_ui.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
