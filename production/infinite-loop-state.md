# Infinite Studio Loop State

- **Version**: v1.32.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 33 -> COMPLETE | Next: Sprint 34 (PENDING)
- **Status**: READY_FOR_SPRINT_34
- **Last Verified Checks (by Sprint 33 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`savepack: end`, exit 0)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint33_zoom_badge_lmb.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.23s mem_delta_mb=0.25 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint33_zoom_badge_lmb.png` (`420m` Minimap + Cyan-highlighted `ZOOM_BADGE_RECT`, crisp centered text, 0 overlap)
- **Sprint 34 Target (`v1.33.0` — Minimap Mouse Wheel Zoom & Badge Hover Hint)**:
  1. **Minimap Wheel Zoom (`mission_system.gd`)**: Extract a shared `set_minimap_zoom(range_m: float)` helper used by `toggle_minimap_zoom()` and `MinimapCanvas._gui_input()`; handle `MOUSE_BUTTON_WHEEL_UP` (`210.0m`) and `MOUSE_BUTTON_WHEEL_DOWN` (`420.0m`) inside `MinimapCanvas` (`accept_event()`, preventing 3D `cam_dist`/`drone_dist` from changing behind the radar!).
  2. **Zoom Badge Hover Micro-Hint (`mission_system.gd`, `data/strings.csv`)**: When `zoom_badge_hovered == true`, show a compact `[LMB] 210/420` (or localized VI/EN hint) cleanly beside `ZOOM_BADGE_RECT` inside the top bezel without colliding with `210m`/`420m`.
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for `MOUSE_BUTTON_WHEEL_UP`/`DOWN` on `MinimapCanvas` (`210.0 <-> 420.0`, 3D `cam_dist` / `drone_dist` untouched) and `zoom_badge_hovered` hint VI/EN; capture & inspect `production/qa/evidence/sprint34_minimap_wheel.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
