# Infinite Studio Loop State

- **Version**: v1.10.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 11 -> COMPLETE | Next: Sprint 12 (PENDING)
- **Status**: READY_FOR_SPRINT_12
- **Last Verified Checks (by Sprint 11 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`EXPORT_EXIT=0`, 102 steps)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.22s mem_delta_mb=0.25 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint11_clones_combat.png` (3 Kage Bunshin clones + white smoke/shockwave + golden `HIRAISHIN!` + full non-overlapping HUD)
- **Sprint 12 Target (`v1.11.0` — Audio Volume, Invert Y & Modal/Drone Input E2E)**:
  1. **Audio Volume & Invert Y Signed Settings (`pause_menu.gd`, `main.gd`, `sfx_manager.gd`, `data/strings.csv`)**: Add `audio_vol` (`0.0..1.0`, default `0.85` synced to `AudioServer` Master bus & mute `[M]` coherently) and `invert_y` (`bool`, default `false` flipping camera pitch input), both signed in `user://hokage_records.json` SHA-256 `"sig"` with safe clamp & capture guard; expose compact VI/EN controls in `pause_menu.gd` that fit cleanly inside 720p.
  2. **Modal & Drone Camera Input E2E (`tests/run_tests.gd`, `tests/unit/combat_math_test.gd`)**: Add E2E `root.push_input(InputEventKey)` checks for `KEY_ESCAPE` (toggles PauseMenu + `paused` state), `KEY_TAB` (toggles Drone camera mode), and `Invert Y` + `Audio Volume` persistence/tamper clamping.
  3. **Visual QA & Clean Build (`docs/release-notes-v1.0.md`)**: Capture & inspect `production/qa/evidence/sprint12_settings_ux.png` (EN PauseMenu showing Volume + Invert Y + Sensitivity + Hall of Fame + Reset Records inside 720p cleanly), rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
