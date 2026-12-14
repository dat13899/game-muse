# Infinite Studio Loop State

- **Version**: v1.23.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 24 -> COMPLETE | Next: Sprint 25 (PENDING)
- **Status**: READY_FOR_SPRINT_25
- **Last Verified Checks (by Sprint 24 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (exit 0, 102 steps, evidence excluded)
  - Vulkan Capture `_quit_capture()`: exit 0, `0 ObjectDB leaks` (`sprint24_minimap_hover_ripple.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.22s mem_delta_mb=0.26 draw_calls=0`, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint24_minimap_hover_ripple.png` (Minimap Cyan hover crosshair + edge-clamped `~159m` pill + Boss-defeat gold ripple concentric rings, 0 overlap)
- **Sprint 25 Target (`v1.24.0` — Minimap Hover Snap & Landmark/Ichiraku/Boss Tooltip)**:
  1. **Minimap Marker Hover Snap (`mission_system.gd`, `data/strings.csv`)**: Add a single clean `get_hover_snap()` helper inside `MinimapCanvas` reusing `world_to_minimap()`; when hovering within `12px` of Ichiraku `[R]`, active Scroll, Landmark, or Landmark Boss (`is_boss`), highlight a subtle snap ring, clamp a concise label (`Ichiraku ~140m`, `Scroll ~65m`, `Boss ... ~80m` in VI/EN) safely inside `MinimapCanvas`, and let Right/Middle-Click ping exact snapped coordinates.
  2. **Clean Fallback & Code Hygiene (`mission_system.gd`)**: Away from markers (`> 12px`), fall back cleanly to free-cursor `~XXm` preview without bloating `_draw()`.
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for snap hit (`[R]` / Scroll / Boss VI & EN), free fallback (`> 12px`), and Right-Click snapped Waypoint coordinates; capture & verify `production/qa/evidence/sprint25_minimap_snap.png`, rebuild `build/MillbrookHokage.pck`, verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
