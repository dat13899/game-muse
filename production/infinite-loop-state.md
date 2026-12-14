# Infinite Studio Loop State

- **Version**: v1.22.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 23 -> COMPLETE | Next: Sprint 24 (PENDING)
- **Status**: READY_FOR_SPRINT_24
- **Last Verified Checks (by Sprint 23 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`2,790,320` bytes, exit 0)
  - Vulkan Capture `_quit_capture()`: exit 0, `0 ObjectDB leaks` (`sprint23_vi_ripples.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.22s mem_delta_mb=0.26 draw_calls=0`, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint23_vi_ripples.png` (VI HUD: Cyan Waypoint + Red Boss dual ripples clipped cleanly inside 210m radar, 2-line `[R] Ichiraku / ● Địch ◎ Thủ Lĩnh` legend crisp)
- **Sprint 24 Target (`v1.23.0` — Minimap Hover Distance Preview & Boss-Clear Gold Ripple)**:
  1. **Minimap Hover Crosshair & `~XXm` Readout (`mission_system.gd`)**: Track `InputEventMouseMotion` & `mouse_exited` on `MinimapCanvas`, reusing `minimap_to_world()` to show a subtle hover ring/crosshair and `~XXm` distance-from-player label inside the radar (cleared on exit/pause/`KEY_F5`).
  2. **Boss Defeat / Wave Clear Gold Minimap Ripple (`main.gd`, `mission_system.gd`)**: Reuse `MinimapCanvas.trigger_radar_ping()` with a warm gold pulse (`Color(1.0, 0.85, 0.25)`, `1.4s`) when a Landmark Boss falls or Wave clears.
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for Minimap hover motion -> preview state & `mouse_exited` clear plus Boss-defeat gold radar ripple; capture & inspect `production/qa/evidence/sprint24_minimap_hover_ripple.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
