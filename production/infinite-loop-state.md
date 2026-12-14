# Infinite Studio Loop State

- **Version**: v1.48.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 49 -> COMPLETE | Next: Sprint 50 (PENDING)
- **Status**: READY_FOR_SPRINT_50
- **Last Verified Checks (by Sprint 49 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint49_photo_grid.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.25s mem_delta_mb=0.26 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint49_photo_grid.png` (Rule-of-Thirds grid + bottom-left `FOV 38° · Roll +14° · 3.5m · [P] Frozen`, 0 overlap)
- **Sprint 50 Target (`v1.49.0` — Photo Mode Bokeh DoF `[O]`)**:
  1. **Photo Mode Bokeh Depth-of-Field `[O]` (`main.gd`, `mission_system.gd`, `rpg_hud.gd`)**: Add `photo_dof: bool = false` using `CameraAttributesPractical` on `cam.attributes`, focusing `dof_blur_far_distance` smoothly behind `cam_zoom` (`hero_dist + 4.5m`) so Naruto stays razor-sharp against soft cinematic street bokeh. Toggled via **`[O]`** (`KEY_O`) only when `not hud_visible` and unpaused; auto-disabled on `[H]` / `PauseMenu` / `KEY_F5`; appends `· DoF` to `photo_overlay` lens pill and `[O] DoF` in `[F1]`.
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests verifying `KEY_O` only toggles when `hud_visible == false`, toggles `dof_blur_far_enabled`, updates `lens_text` with `· DoF`, and resets cleanly on `[H]` / `KEY_F5` (`0 ObjectDB leaks`); capture & inspect `production/qa/evidence/sprint50_photo_dof.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
