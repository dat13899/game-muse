# Infinite Studio Loop State

- **Version**: v1.15.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 16 -> COMPLETE | Next: Sprint 17 (PENDING)
- **Status**: READY_FOR_SPRINT_17
- **Last Verified Checks (by Sprint 16 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`2,724,576` bytes, exit 0)
  - Vulkan Capture `_quit_capture()`: `CAPTURE_EXIT=0`, `0 ObjectDB leaks`, `0 Orphan StringName`
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.21s mem_delta_mb=0.25 draw_calls=0`, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint16_minimap_ping.png` (`210m` Minimap Cyan diamond + `• WP ~21m` tracker + 3D Cyan beacon + `Cyan Waypoint set` toast, 0 overlap)
- **Sprint 17 Target (`v1.16.0` — Waypoint Auto-Clear & Offscreen Compass)**:
  1. **Waypoint Arrival Auto-Clear (`mission_system.gd`, `main.gd`, `data/strings.csv`)**: Automatically clear Cyan Waypoint with localized toast (`TOAST_WAYPOINT_REACHED`) & `"pickup"` SFX when player walks within `< 8.0m` (only when placed from Drone/Minimap OR after leaving `> 10m` / `1.5s` grace so pressing `[G]` underfoot never vanishes immediately).
  2. **3D Label & Offscreen Compass Arrow (`mission_system.gd`, `rpg_hud.gd`)**: Add a live `Label3D` (`WP ~XXm`) above the 3D Waypoint pillar plus a clean Cyan **offscreen directional compass arrow + `XXm`** along the viewport margin whenever the active Waypoint sits behind/outside the camera view (hidden automatically when on-screen or inactive).
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Test arrival auto-clear + placement grace logic and offscreen compass viewport clamping math; capture & inspect `production/qa/evidence/sprint17_waypoint_compass.png` (showing offscreen Cyan compass arrow + clean HUD, 0 capture leaks), rebuild `build/MillbrookHokage.pck`, verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
