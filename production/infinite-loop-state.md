# Infinite Studio Loop State

- **Version**: v1.47.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 48 -> COMPLETE | Next: Sprint 49 (PENDING)
- **Status**: READY_FOR_SPRINT_49
- **Last Verified Checks (by Sprint 48 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint48_photo_fov.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.23s mem_delta_mb=0.26 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint48_photo_fov.png` (Photo Mode frozen Rasengan tele `38°`, crisp background compression, 0 overlap)
- **Sprint 49 Target (`v1.48.0` — Photo Mode Rule-of-Thirds Grid & Lens Readout `[T]`)**:
  1. **Photo Mode Composition Grid & Lens Readout (`mission_system.gd`, `main.gd`, `rpg_hud.gd`)**: While `hud_visible == false`, pressing **`[T]`** (`KEY_T`) toggles `photo_grid: bool` drawing subtle rule-of-thirds lines + a compact bottom-left lens badge (`FOV 38° · Roll +16° · 3.5m`) on `hud_layer` (auto-hidden when restoring HUD `[H]` or `KEY_F5`, and hidden cleanly when `take_user_screenshot()` saves PNGs). Add `[T] Grid` in `[F1]`.
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests verifying `KEY_T` only toggles when `hud_visible == false`, displays accurate `FOV / Roll / Zoom` lens readout, hides cleanly on `[H]` / `KEY_F5`, and suppresses grid during `take_user_screenshot()`; capture & inspect `production/qa/evidence/sprint49_photo_grid.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
