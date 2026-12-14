# Infinite Studio Loop State

- **Version**: v1.49.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 50 -> COMPLETE | Next: Sprint 51 (PENDING)
- **Status**: READY_FOR_SPRINT_51
- **Last Verified Checks (by Sprint 50 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint50_photo_dof.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.23s mem_delta_mb=0.25 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint50_photo_dof.png` (3.5m tele `38°` Hokage Naruto sharp + Hanoi street bokeh + `FOV 38° · Roll 0° · 3.5m · [P] Frozen · DoF`, 0 overlap)
- **Sprint 51 Target (`v1.50.0` — Photo Mode Color Filter Presets `[K]`)**:
  1. **Photo Mode Color Filter `[K]` (`main.gd`, `mission_system.gd`, `rpg_hud.gd`)**: While `hud_visible == false` (Photo Mode `[H]`), pressing **`[K]`** (`KEY_K`) cycles 4 `WorldEnvironment.environment` adjustment presets (`normal` -> `vivid` -> `drama` -> `noir` B&W via `adjustment_enabled`, `adjustment_saturation`, `adjustment_contrast`, `adjustment_brightness`). Auto-resets to `"normal"` (`adjustment_enabled = false`) on `[C]`, `[H]`, `PauseMenu`, and `KEY_F5`; appends `· Vivid/Drama/Noir` to `photo_overlay` lens pill and `[K] Filter` in `[F1]`.
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests verifying `KEY_K` only cycles when `hud_visible == false`, applies `Environment.adjustment_*` (`noir` -> `saturation <= 0.15`), updates `lens_text`, and resets cleanly on `[C]` / `[H]` / `KEY_F5`; capture & inspect `production/qa/evidence/sprint51_photo_filter.png` (`Noir` or `Vivid` frozen shot), rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
