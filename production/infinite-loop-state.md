# Infinite Studio Loop State

- **Version**: v1.46.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 47 -> COMPLETE | Next: Sprint 48 (PENDING)
- **Status**: READY_FOR_SPRINT_48
- **Last Verified Checks (by Sprint 47 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint47_photo_roll.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.23s mem_delta_mb=0.26 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint47_photo_roll.png` (16° Dutch-angle frozen Rasengan close-up, 0 overlap)
- **Sprint 48 Target (`v1.47.0` — Photo Mode Tele/Wide FOV `[` / `]` & Reset)**:
  1. **Photo Mode FOV Control (`main.gd`, `rpg_hud.gd`)**: While `hud_visible == false` (Photo Mode `[H]`), holding **`[` / `]`** (`KEY_BRACKETLEFT` / `KEY_BRACKETRIGHT`) adjusts `cam_fov_deg` smoothly within `[35.0, 85.0]` (`cam.fov = cam_fov_deg`, works both live and while `photo_frozen == true`). Pressing **`[C]`** in Photo Mode, restoring HUD (`[H]`), or pressing `KEY_F5` resets `cam_fov_deg` to `CAM_DEFAULT_FOV` alongside `cam_roll_deg = 0.0`. Add `[/] FOV` concisely in `[F1]`.
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests verifying `[` / `]` FOV control only works when `hud_visible == false`, clamps `[35.0, 85.0]`, updates `cam.fov` while frozen, and resets on `[C]` / `[H]` / `KEY_F5`; capture & inspect `production/qa/evidence/sprint48_photo_fov.png` (tele 38° portrait shot), rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
