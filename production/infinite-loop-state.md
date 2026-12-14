# Infinite Studio Loop State

- **Version**: v1.52.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 53 -> COMPLETE | Next: Sprint 54 (PENDING)
- **Status**: READY_FOR_SPRINT_54
- **Last Verified Checks (by Sprint 53 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint53_photo_letterbox.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.27s mem_delta_mb=0.25 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint53_photo_letterbox.png` (`2.39:1` cinema mattes + Rule-of-Thirds + DoF + Vivid + `FOV 38° · ... · 2.39:1` cleanly above bottom bar, 0 overlap)
- **Sprint 54 Target (`v1.53.0` — Photo Mode Cinematic Vignette `[V]`)**:
  1. **Photo Mode Vignette `[V]` (`main.gd`, `mission_system.gd`, `rpg_hud.gd`)**: While `hud_visible == false` (Photo Mode `[H]`), pressing **`[V]`** (`KEY_V` — when `hud_visible == true` `[V]` continues cycling `radar_filter`) toggles `photo_vignette: bool` rendering a soft radial vignette `ColorRect` (`ShaderMaterial` canvas_item radial falloff, `MOUSE_FILTER_IGNORE`, kept visible in `[F12]` screenshots alongside `letterbox_overlay`). Auto-resets `photo_vignette = false` on `[C]`, `[H]`, `PauseMenu`, and `KEY_F5`; appends `· Vignette` to `photo_overlay` lens pill and `[V] Vignette` in `[F1]`.
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests verifying `KEY_V` cycles `radar_filter` when `hud_visible == true` and toggles `photo_vignette` when `hud_visible == false`, stays visible during `take_user_screenshot()`, updates `lens_text`, and resets cleanly on `[C]` / `[H]` / `KEY_F5`; capture & inspect `production/qa/evidence/sprint54_photo_vignette.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
