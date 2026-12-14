# Infinite Studio Loop State

- **Version**: v1.40.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 41 -> COMPLETE | Next: Sprint 42 (PENDING)
- **Status**: READY_FOR_SPRINT_42
- **Last Verified Checks (by Sprint 41 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint41_dmg_toggle_ui.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.23s mem_delta_mb=0.26 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint41_dmg_toggle_ui.png` (`PAUSED - HOKAGE MENU` 580px, `Dmg Popups: ON` cleanly aligned in 1280×720, 0 overlap)
- **Sprint 42 Target (`v1.41.0` — FPS/Perf Telemetry Toggle)**:
  1. **Signed `show_fps` Setting (`rpg_hud.gd`, `main.gd`, `pause_menu.gd`, `data/strings.csv`)**: Add `show_fps: bool = true` (SHA-256 signed in `user://hokage_records.json` with capture-mode guard) and `rpg_hud.set_fps_visible(on: bool)` toggling the top-right `FPS / Tris / Calls` badge cleanly. Add `fps_btn` (`Show FPS: ON/OFF` / `Hiện FPS: BẬT/TẮT`) completing the symmetric 4th column on row 2 of `PauseMenu` (inside 580×720 without overflow).
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for `fps_btn` VI/EN toggle, SHA-256 roundtrip/tamper rejection, and `rpg_hud` FPS badge visibility; capture & inspect `production/qa/evidence/sprint42_fps_toggle_ui.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
