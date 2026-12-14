# Infinite Studio Loop State

- **Version**: v1.13.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 14 -> COMPLETE | Next: Sprint 15 (PENDING)
- **Status**: READY_FOR_SPRINT_15
- **Last Verified Checks (by Sprint 14 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`2,707,648` bytes, exit 0)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.22s mem_delta_mb=0.25 draw_calls=0`, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint14_drone_minimap.png` (aerial Drone Văn Miếu view + Minimap `[R]` Ichiraku beacon + single-line legend, 0 overlap)
- **Sprint 15 Target (`v1.14.0` — Minimap Zoom Toggle, Waypoint Beacon & Low-HP Ichiraku Aid)**:
  1. **Minimap Radar Zoom Toggle `[N]` (`mission_system.gd`, `main.gd`, `rpg_hud.gd`, `data/strings.csv`)**: Press `[N]` to toggle radar radius (`210m` Tactical <-> `420m` District) using `world_to_minimap()`, showing a crisp corner badge (`210m` / `420m`) + short VI/EN toast.
  2. **Waypoint Beacon `[G]` & Low-HP Ichiraku Guide (`mission_system.gd`, `main.gd`)**: Press `[G]` to place/clear a bright cyan Waypoint Beacon at player position or Drone target (visible as a pulsing pillar in 3D + cyan diamond on Minimap, cleared cleanly on `F5` / `_exit_tree`); when `HP < 45%` and Ramen is ready, append `Ichiraku ~XXm` distance guidance in the mission tracker (VI/EN).
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Add unit + `InputEventKey` (`KEY_N`, `KEY_G`, `KEY_F5`) tests for Minimap scale projection, Waypoint lifecycle, and low-HP Ichiraku tracker line; capture & verify `production/qa/evidence/sprint15_minimap_zoom_wp.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
