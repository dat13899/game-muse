# Infinite Studio Loop State

- **Version**: v1.11.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 12 -> COMPLETE | Next: Sprint 13 (PENDING)
- **Status**: READY_FOR_SPRINT_13
- **Last Verified Checks (by Sprint 12 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`savepack: end`, exit 0)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.21s mem_delta_mb=0.25 draw_calls=0`, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint12_settings_ux.png` (centered `PAUSED - HOKAGE MENU` 1280×720 with aligned Volume/Sensitivity sliders, `Audio: ON | Invert Y: OFF`, Hall of Fame, Reset Records)
- **Sprint 13 Target (`v1.12.0` — Ichiraku Stamina Buff, Drone Bounds & Pause UI E2E)**:
  1. **Ichiraku Ramen Stamina Buff (`main.gd`, `rpg_hud.gd`, `data/strings.csv`)**: Upgrade Ichiraku Ramen interaction (30s cooldown) to grant a 20s **Ramen Stamina** buff (`+15%` move speed & `+4/s` passive CK regen) alongside full HP/CK heal, shown cleanly as a compact HUD status badge (VI/EN) and reset safely on `F5`.
  2. **Drone Camera Map Bounds (`main.gd`)**: Clamp `drone_target` X/Z inside real OSM city limits (`city_builder` bounds) during Drone `WASD` panning so aerial scouting cannot drift into empty void.
  3. **Pause UI Control & Drone E2E + QA (`tests/*`)**: Test PauseMenu button/slider interactions (`mute_btn`, `invert_btn`, `lang_btn`, `audio_vol` / `cam_sens` signals), Drone `WASD` movement + boundary clamping, and Ichiraku Ramen Stamina buff (`F5` clear); capture & inspect `production/qa/evidence/sprint13_ramen_drone.png`, rebuild `build/MillbrookHokage.pck`, verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
