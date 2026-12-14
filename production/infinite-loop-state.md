# Infinite Studio Loop State

- **Version**: v1.57.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 58 -> COMPLETE | Next: Sprint 59 (PENDING)
- **Status**: READY_FOR_SPRINT_59
- **Last Verified Checks (by Sprint 58 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`EXPORT_EXIT=0`, 102 steps)
  - Vulkan Capture `_quit_capture()`: `CAPTURE_EXIT=0`, `0 ObjectDB leaks` (`sprint58_photo_hero_turn.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.25s mem_delta_mb=0.26 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint58_photo_hero_turn.png` (3/4 turned Rasengan Hokage Naruto in `1:1` Anime Poster, crisp headband & glowing Rasengan, 0 overlap)
- **Sprint 59 Target (`v1.58.0` — Photo Mode Camera Framing Pan `[Arrows]` & Reset `[C]`)**:
  1. **Photo Mode Framing Pan `[Arrows]` (`main.gd`, `rpg_hud.gd`)**: While `hud_visible == false` (Photo Mode `[H]`) and unpaused, holding **`KEY_LEFT`/`KEY_RIGHT`/`KEY_UP`/`KEY_DOWN`** smoothly pans `cam_pan_offset: Vector2` (`x` clamped `[-1.5, +1.5]m` along camera right vector, `y` clamped `[-0.8, +1.2]m` vertically) inside `_update_photo_camera_adjust(dt)`, applied to `cam_look_pos` in `_update_camera()` for effortless Rule-of-Thirds off-center framing (both live & `photo_frozen == true`). Resets `cam_pan_offset = Vector2.ZERO` on `[C]`, `[H]`, `PauseMenu`, and `KEY_F5`; adds `[Arrows] Pan` in `[F1]`.
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests verifying Arrow keys do NOT pan camera when `hud_visible == true`, pan & clamp `cam_pan_offset` inside `[-1.5, +1.5] x [-0.8, +1.2]` when `not hud_visible` (including `photo_frozen == true`), and reset cleanly on `[C]` / `[H]` / `KEY_F5`; capture & inspect `production/qa/evidence/sprint59_photo_pan.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
