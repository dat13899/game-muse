# Infinite Studio Loop State

- **Version**: v1.59.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 60 -> COMPLETE | Next: Sprint 61 (PENDING)
- **Status**: READY_FOR_SPRINT_61
- **Last Verified Checks (by Sprint 60 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint60_photo_sun.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.26s mem_delta_mb=0.26 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint60_photo_sun.png` (sun azimuth +125° rim light & diagonal cloak shadows on Rasengan Hokage Naruto, 0 overlap)
- **Sprint 61 Target (`v1.60.0` — Photo Mode Sun Elevation `[;]`/`[']` & Reset `[C]`)**:
  1. **Photo Mode Sun Elevation `[;]`/`[']` (`main.gd`, `rpg_hud.gd`)**: Store `_base_sun_pitch_deg = sun.rotation_degrees.x` in `_build_environment()`, add `photo_sun_pitch_deg` clamped inside `[-80.0, -10.0]` (`KEY_SEMICOLON` lowers toward `-10.0°` Golden Hour; `KEY_APOSTROPHE` raises toward `-80.0°` midday) inside `_update_photo_camera_adjust(dt)` -> `_sync_photo_sun()`, working both live & `photo_frozen == true`. Auto-resets to `_base_sun_pitch_deg` on `[C]`, `[H]`, `PauseMenu`, and `KEY_F5`; adds `[;/'] Elev` in `[F1]`.
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests verifying `KEY_SEMICOLON`/`KEY_APOSTROPHE` do NOT alter `sun.rotation_degrees.x` when `hud_visible == true`, adjust & clamp `[-80.0, -10.0]` when `not hud_visible` (including `photo_frozen == true`), and restore `_base_sun_pitch_deg` cleanly on `[C]` / `[H]` / `KEY_F5`; capture & inspect `production/qa/evidence/sprint61_photo_sun_elev.png` (low Golden Hour `-14°` backlight), rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
