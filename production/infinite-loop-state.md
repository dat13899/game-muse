# Infinite Studio Loop State

- **Version**: v1.54.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 55 -> COMPLETE | Next: Sprint 56 (PENDING)
- **Status**: READY_FOR_SPRINT_56
- **Last Verified Checks (by Sprint 55 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint55_photo_preset.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.25s mem_delta_mb=0.26 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint55_photo_preset.png` (`anime_poster` 1:1 square mattes + Vivid + +0.25 EV + DoF + Vignette + pill cleanly inside 1:1 bounds, 0 overlap)
- **Sprint 56 Target (`v1.55.0` — Photo Mode Framing Angle Presets `[1]`/`[2]`/`[3]`)**:
  1. **Photo Mode Camera Angles `[1]`/`[2]`/`[3]` (`main.gd`, `rpg_hud.gd`, `data/strings.csv`)**: While `hud_visible == false` (Photo Mode `[H]`) and unpaused, pressing **`[1]`**, **`[2]`**, **`[3]`** snaps to 3 framing presets (`Portrait`: `3.5m / 38° / 0°`, `Heroic Dutch`: `5.2m / 46° / +12°`, `City Wide`: `14.0m / 68° / 0°`) without triggering combat skills (`action_lock == 0.0`, `ck` unchanged). Syncs `cam.fov` + `_sync_photo_lens()`, shows localized VI/EN toast (`TOAST_PHOTO_ANGLE`), and adds `[1-3] Angle` in `[F1]`.
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests verifying `KEY_1`/`KEY_2`/`KEY_3` trigger skills when `hud_visible == true` and snap framing presets when `hud_visible == false` (no skill cost, clean `[C]`/`[H]`/`KEY_F5` reset); capture & inspect `production/qa/evidence/sprint56_photo_angles.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
