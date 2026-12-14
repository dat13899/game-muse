# Infinite Studio Loop State

- **Version**: v1.31.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 32 -> COMPLETE | Next: Sprint 33 (PENDING)
- **Status**: READY_FOR_SPRINT_33
- **Last Verified Checks (by Sprint 32 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint32_minimap_mmb_lm.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.23s mem_delta_mb=0.25 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint32_minimap_mmb_lm.png` (top-left `210m`, bottom-left `[RMB] WP · [MMB] Zoom`, Landmark/Scroll `▲` triangles, clean snap pill, 0 overlap)
- **Sprint 33 Target (`v1.32.0` — Minimap `LMB` Zoom Badge & Trackpad UX)**:
  1. **Clickable Minimap Zoom Badge (`mission_system.gd`)**: Define a single shared `ZOOM_BADGE_RECT = Rect2(5, 5, 38, 16)` in `MinimapCanvas`; highlight it subtly when hovered (`zoom_badge_hovered`) and handle `MOUSE_BUTTON_LEFT` inside `ZOOM_BADGE_RECT` to call `toggle_minimap_zoom()` + `accept_event()` (trackpad-friendly zoom toggle without triggering player melee `action_lock == 0.0`).
  2. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for `ZOOM_BADGE_RECT` hover highlight + `MOUSE_BUTTON_LEFT` zoom toggle (`210m <-> 420m`, `action_lock == 0.0`, outside-rect LMB not toggling zoom); capture & inspect `production/qa/evidence/sprint33_zoom_badge_lmb.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
