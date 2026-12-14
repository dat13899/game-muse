# Infinite Studio Loop State

- **Version**: v1.9.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 10 -> COMPLETE | Next: Sprint 11 (PENDING)
- **Status**: READY_FOR_SPRINT_11
- **Last Verified Checks (by Sprint 10 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`EXPORT_EXIT=0`, 102 steps)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.22s mem_delta_mb=0.25`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint10_skills_reset.png` (`PAUSED - HOKAGE MENU` EN + Top-3 Hall of Fame + 2-step `Reset Records` button aligned beside `Quit Game`)
- **Sprint 11 Target (`v1.10.0` — Camera Sensitivity UX, Clone Polish & Full Input E2E)**:
  1. **Camera Sensitivity Slider & Signed Setting (`pause_menu.gd`, `main.gd`, `data/strings.csv`)**: Add `cam_sens` (`0.5..2.0`, default `1.0`) persisted inside the SHA-256 signed `user://hokage_records.json` (clamped on load, guarded in capture mode) with a compact VI/EN slider in Pause/Title menu.
  2. **Kage Bunshin Polish & Cleanup (`main.gd`, `vfx_manager.gd`)**: Ensure `[R]` Shadow Clones spawn with smoke/chakra burst VFX, respect `city_builder` collision bounds, track nearby enemies reliably, and despawn with `0 ObjectDB leaks` on `F5` / quit.
  3. **Full Movement/Clone Input E2E & QA (`tests/*`)**: Add E2E input checks for `KEY_R` (Kage Bunshin summon + tick), `WASD` movement, `MouseButton` attack, and `cam_sens` persistence/tamper clamping; capture & inspect `production/qa/evidence/sprint11_clones_combat.png` (showing Shadow Clones in street combat + Hiraishin flash or clean HUD), rebuild `build/MillbrookHokage.pck`, verify all 4 suites PASS with 0 leaks & 0 file-open errors.
