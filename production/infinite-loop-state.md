# Infinite Studio Loop State

- **Version**: v1.45.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 46 -> COMPLETE | Next: Sprint 47 (PENDING)
- **Status**: READY_FOR_SPRINT_47
- **Last Verified Checks (by Sprint 46 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint46_photo_freeze.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.25s mem_delta_mb=0.26 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint46_photo_freeze.png` (3.5m mid-Rasengan close-up frozen cleanly + `Photo Mode: Action Frozen` toast, 0 overlap)
- **Sprint 47 Target (`v1.46.0` — Photo Mode Camera Tilt/Roll `[Z]`/`[X]` & Level `[C]`)**:
  1. **Photo Mode Camera Roll (`main.gd`, `rpg_hud.gd`)**: While `hud_visible == false` (Photo Mode `[H]`), holding **`[Z]`** / **`[X]`** smoothly rolls `cam_roll_deg` (`-25.0 .. +25.0` deg, applied to `cam.rotation.z` after `look_at`), and **`[C]`** resets `cam_roll_deg = 0.0`. Restoring HUD (`set_hud_visible(true)`) or pressing `KEY_F5` automatically levels `cam_roll_deg = 0.0`. Add `[Z/X] Tilt · [C] Level` concisely in `[F1]`.
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests verifying `Z`/`X` roll only works when `hud_visible == false`, clamps within `[-25, +25]`, `KEY_C` levels back to `0.0`, and `[H]` / `KEY_F5` resets roll cleanly; capture & inspect `production/qa/evidence/sprint47_photo_roll.png` (cinematic Dutch-angle frozen Rasengan shot), rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
