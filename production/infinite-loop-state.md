# Infinite Studio Loop State

- **Version**: v1.12.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 13 -> COMPLETE | Next: Sprint 14 (PENDING)
- **Status**: READY_FOR_SPRINT_14
- **Last Verified Checks (by Sprint 13 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`EXPORT_EXIT=0`, 102 steps)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.23s mem_delta_mb=0.25 draw_calls=0`, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint13_ramen_drone.png` (`Ichiraku Ramen` + `+RAMEN BUFF!` + `Parry x2 · 3.2s` & `Ramen Stamina · 18.4s` on `badge_row`, clean non-overlapping HUD)
- **Sprint 14 Target (`v1.13.0` — Minimap Ichiraku Beacon, Drone Zoom/Alt Clamp & Overview QA)**:
  1. **Minimap Ichiraku Ramen Marker (`rpg_hud.gd`, `data/strings.csv`)**: Render a distinct orange-gold marker (`R` / Ramen icon) at `city.ramen_pos` on the radar Minimap (with clean edge clamping when off-radius & compact VI/EN legend tag) so players can navigate back to heal/refresh Ramen Stamina from anywhere in the city.
  2. **Drone Camera Altitude/Zoom Clamp (`main.gd`)**: Clamp Drone zoom distance & camera altitude (`drone_dist` / vertical elevation) cleanly inside safe min/max aerial limits (`8m..180m` / pitch clamp), testable via `MOUSE_BUTTON_WHEEL_UP`/`DOWN` input events and helper functions.
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend `combat_math_test.gd` and `run_tests.gd` for Minimap Ramen beacon projection + Drone zoom/altitude wheel clamp; capture & inspect `production/qa/evidence/sprint14_drone_minimap.png` (aerial Drone view + Minimap with Ichiraku beacon & non-overlapping HUD), rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
