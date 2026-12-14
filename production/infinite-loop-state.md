# Infinite Studio Loop State

- **Version**: v1.50.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 51 -> COMPLETE | Next: Sprint 52 (PENDING)
- **Status**: READY_FOR_SPRINT_52
- **Last Verified Checks (by Sprint 51 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint51_photo_filter.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.23s mem_delta_mb=0.26 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint51_photo_filter.png` (`Noir` B&W + DoF + Rule-of-Thirds + `FOV 38° · Roll 0° · 3.5m · [P] Frozen · DoF · Noir`, 0 overlap)
- **Sprint 52 Target (`v1.51.0` — Photo Mode Exposure EV `[-]` / `[=]` & Reset)**:
  1. **Photo Mode Exposure EV `[-]` / `[=]` (`main.gd`, `mission_system.gd`, `rpg_hud.gd`)**: While `hud_visible == false` (Photo Mode `[H]`), pressing **`[-]`** (`KEY_MINUS`) / **`[=]`** (`KEY_EQUAL`) steps `photo_ev_stops: int` across `[-2, +2]` (`±0.25 EV` per step, i.e., `-0.5 .. +0.5 EV`, composing cleanly with `PHOTO_FILTERS` via `Environment.adjustment_brightness` & `adjustment_enabled`). Auto-resets `photo_ev_stops = 0` on `[C]`, `[H]`, `PauseMenu`, and `KEY_F5`; appends `· +0.5 EV` / `· -0.5 EV` to `photo_overlay` lens pill when non-zero, and adds `[-/=] EV` in `[F1]`.
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests verifying `KEY_MINUS`/`KEY_EQUAL` only step when `hud_visible == false`, clamp `[-2, +2]`, compose cleanly with `PHOTO_FILTERS`, update `lens_text`, and reset on `[C]` / `[H]` / `KEY_F5`; capture & inspect `production/qa/evidence/sprint52_photo_ev.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
