# Infinite Studio Loop State

- **Version**: v1.58.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 59 -> COMPLETE | Next: Sprint 60 (PENDING)
- **Status**: READY_FOR_SPRINT_60
- **Last Verified Checks (by Sprint 59 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint59_photo_pan.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.23s mem_delta_mb=0.26 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint59_photo_pan.png` (off-center Rasengan Hokage Naruto on right Rule-of-Thirds line in `2.39:1`, 0 overlap)
- **Sprint 60 Target (`v1.59.0` — Photo Mode Sun Azimuth Rotation `[,]`/`[.]` & Reset `[C]`)**:
  1. **Photo Mode Sun Rotation `[,]`/`[.]` (`main.gd`, `rpg_hud.gd`)**: While `hud_visible == false` (Photo Mode `[H]`) and unpaused, holding **`KEY_COMMA`** / **`KEY_PERIOD`** smoothly rotates `photo_sun_offset_deg` (`wrapf` / `±48°/s` around default `sun` Y rotation in `_update_photo_camera_adjust(dt)` -> `_sync_photo_sun()`, working both live & `photo_frozen == true`) for dynamic shadow/rim-light sculpting. Auto-resets `photo_sun_offset_deg = 0.0` on `[C]`, `[H]`, `PauseMenu`, and `KEY_F5`; adds `[,/.] Sun` in `[F1]`.
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests verifying `KEY_COMMA`/`KEY_PERIOD` do NOT rotate `sun` when `hud_visible == true`, rotate `sun.rotation_degrees.y` smoothly when `not hud_visible` (including `photo_frozen == true`), and restore default sun rotation cleanly on `[C]` / `[H]` / `KEY_F5`; capture & inspect `production/qa/evidence/sprint60_photo_sun.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
