# Infinite Studio Loop State

- **Version**: v1.56.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 57 -> COMPLETE | Next: Sprint 58 (PENDING)
- **Status**: READY_FOR_SPRINT_58
- **Last Verified Checks (by Sprint 57 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint57_photo_pose.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.25s mem_delta_mb=0.25 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint57_photo_pose.png` (`Wave` pose + `Heroic Dutch` + `hokage_cinema` + `Photo Pose: Wave` toast, 0 overlap)
- **Sprint 58 Target (`v1.57.0` — Photo Mode Hero Turn `[Q]`/`[E]`)**:
  1. **Photo Mode Hero Turn `[Q]`/`[E]` (`main.gd`, `rpg_hud.gd`)**: While `hud_visible == false` (Photo Mode `[H]`) and unpaused, holding **`[Q]`** / **`[E]`** smoothly turns `hero_ctrl.rotation.y` (`±2.4 rad/s`, inside `_update_photo_camera_adjust(dt)`, working both live and while `photo_frozen == true`) **without** triggering Kunai/Hiraishin or Rasengan skills (`ck` unchanged, `rasengan_state == 0`, `kunai_mark` unchanged). Keep `[Q]/[E]` skills working normally when `hud_visible == true`. Add `[Q/E] Turn` in `[F1]`.
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests verifying `KEY_Q`/`KEY_E` trigger skills when `hud_visible == true` and rotate `hero_ctrl.rotation.y` (both live & `photo_frozen == true`) with zero CK spend when `hud_visible == false`; capture & inspect `production/qa/evidence/sprint58_photo_hero_turn.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
