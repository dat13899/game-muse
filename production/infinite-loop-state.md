# Infinite Studio Loop State

- **Version**: v1.42.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 43 -> COMPLETE | Next: Sprint 44 (PENDING)
- **Status**: READY_FOR_SPRINT_44
- **Last Verified Checks (by Sprint 43 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint43_photo_hud_toggle.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.24s mem_delta_mb=0.26 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint43_photo_hud_toggle.png` (2D HUD hidden cleanly via `[H]`, crisp 3D Hokage Naruto + Ichiraku Ramen + toast `HUD hidden (Press H to show)`)
- **Sprint 44 Target (`v1.43.0` — In-Game Screenshot `[F12]` & Photo Feedback)**:
  1. **In-Game Screenshot `[F12]` (`main.gd`, `rpg_hud.gd`, `data/strings.csv`)**: Press **`[F12]`** (`KEY_F12`) to save a PNG screenshot to `user://screenshots/hokage_<ms>.png` via a shared `take_user_screenshot(custom_path := "")` helper (safely creating `user://screenshots/`, playing a crisp shutter chime `sfx.play("pickup", ...)` and showing a localized VI/EN toast `TOAST_SCREENSHOT_SAVED`, plus `[F12] Screenshot` in `[F1]` controls).
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for `take_user_screenshot()` path formatting, headless-safe guard, `KEY_F12` toast VI/EN + real PNG write verification (`user://screenshots/` cleanup after test), capture & inspect `production/qa/evidence/sprint44_f12_screenshot.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
