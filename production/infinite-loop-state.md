# Infinite Studio Loop State

- **Version**: v1.43.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 44 -> COMPLETE | Next: Sprint 45 (PENDING)
- **Status**: READY_FOR_SPRINT_45
- **Last Verified Checks (by Sprint 44 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint44_f12_screenshot.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.22s mem_delta_mb=0.26 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint44_f12_screenshot.png` (Photo Mode clean 3D scene + `Saved screenshot: hokage_...png` toast, 0 overlap)
- **Sprint 45 Target (`v1.44.0` — Photo Mode Shutter Flash & Close-Up Framing)**:
  1. **Shutter Flash Overlay (`mission_system.gd` / `main.gd`)**: Add a lightweight `shutter_flash` (`ColorRect`, white-gold alpha `0.38 -> 0.0` over `0.18s`) on `hud_layer` triggered by `take_user_screenshot()` (`KEY_F12`), visible even when HUD is hidden (`[H]`).
  2. **Photo Mode Close-Up Framing (`main.gd`)**: Allow closer camera framing down to `3.5m` (`PHOTO_ZOOM_MIN = 3.5`, normal `6.0..18.0` -> Photo Mode `3.5..18.0`) when `hud_visible == false` via Mouse Wheel, resetting cleanly on `KEY_F5`.
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for `shutter_flash` trigger & fade-out and Photo Mode `cam_zoom` close-up bounds + `KEY_F5` restore; capture & inspect `production/qa/evidence/sprint45_photo_zoom_flash.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
