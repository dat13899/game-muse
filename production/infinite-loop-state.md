# Infinite Studio Loop State

- **Version**: v1.55.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 56 -> COMPLETE | Next: Sprint 57 (PENDING)
- **Status**: READY_FOR_SPRINT_57
- **Last Verified Checks (by Sprint 56 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint56_photo_angles.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.24s mem_delta_mb=0.26 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint56_photo_angles.png` (`Heroic Dutch` `46° / +12° / 5.2m` + `toast_label` safely below top `2.39:1` letterbox bar, 0 overlap)
- **Sprint 57 Target (`v1.56.0` — Photo Mode Pose Selector `[Y]`)**:
  1. **Photo Mode Pose Selector `[Y]` (`main.gd`, `hero_controller.gd`, `rpg_hud.gd`, `data/strings.csv`)**: While `hud_visible == false` (Photo Mode `[H]`) and unpaused, pressing **`[Y]`** (`KEY_Y`) cycles 4 Hokage poses (`"live"` -> `"rasengan"` -> `"wave"` -> `"taijutsu"`), updating `hero_ctrl` cleanly even while `photo_frozen == true` (`set_photo_pose(pose)` steps pose cleanly without unfreezing enemies/traffic!). Resets to `"live"` on `[C]`, `[H]`, `PauseMenu`, and `KEY_F5`; shows localized VI/EN toast (`TOAST_PHOTO_POSE`) and adds `[Y] Pose` in `[F1]`.
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests verifying `KEY_Y` only cycles when `hud_visible == false`, updates `photo_pose_idx` & `hero_ctrl` animation state even while `photo_frozen == true`, displays VI/EN toast, and resets cleanly on `[C]` / `[H]` / `KEY_F5`; capture & inspect `production/qa/evidence/sprint57_photo_pose.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
