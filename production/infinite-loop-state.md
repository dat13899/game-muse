# Infinite Studio Loop State

- **Version**: v1.41.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 42 -> COMPLETE | Next: Sprint 43 (PENDING)
- **Status**: READY_FOR_SPRINT_43
- **Last Verified Checks (by Sprint 42 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint42_fps_toggle_ui.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.25s mem_delta_mb=0.26 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint42_fps_toggle_ui.png` (`Show FPS: OFF` hidden top-right FPS box + balanced 2×4 `PAUSED - HOKAGE MENU`, 0 overlap)
- **Sprint 43 Target (`v1.42.0` — Photo / Clean HUD Toggle `[H]`)**:
  1. **Clean HUD / Photo Mode Toggle `[H]` (`main.gd`, `rpg_hud.gd`, `mission_system.gd`, `data/strings.csv`)**: Press **`[H]`** (`KEY_H` when unpaused) to toggle `hud_visible` cleanly across `rpg_hud`, `mission_system` (`mission_card` + `Minimap` + `compass_canvas`), and `PauseMenu` keeps working via `[Esc]`. Show a brief VI/EN toast (`TOAST_HUD_HIDDEN` / `TOAST_HUD_SHOWN`), add `[H] Toggle HUD` to `[F1]` controls, and restore `hud_visible = true` on `KEY_F5` reset.
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests (`root.push_input(KEY_H)`) verifying `rpg_hud`, `mission_system` card/minimap/compass visibility toggles cleanly off/on and resets on `KEY_F5`; capture & inspect `production/qa/evidence/sprint43_photo_hud_toggle.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
