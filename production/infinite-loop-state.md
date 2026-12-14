# Infinite Studio Loop State

- **Version**: v1.19.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 20 -> COMPLETE | Next: Sprint 21 (PENDING)
- **Status**: READY_FOR_SPRINT_21
- **Last Verified Checks (by Sprint 20 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`PACK_EXIT=0`, 102 steps)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint20_boss_nearest_bgm.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.24s mem_delta_mb=0.25 draw_calls=0`, exit 0, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint20_boss_nearest_bgm.png` (`Nearest: Boss Phố Cát Linh (~24m)` + red `[★] 25m` compass + Boss HUD, PauseMenu `[Audio: ON] [BGM: ON] [Invert Y: OFF]` cleanly in 720p)
- **Sprint 21 Target (`v1.20.0` — Minimap Boss Pulse Ring & BGM Smart Ducking)**:
  1. **Minimap Boss Distinction Ring (`mission_system.gd`, `enemy_manager.gd`)**: Pass Boss flag/state with enemy positions to `MinimapCanvas` so Landmark Bosses render with a pulsing crimson/gold halo ring around their radar dot (brighter/amber halo in Phase 2), clearly separating them from standard Rogue Ninjas.
  2. **Smart BGM Ducking (`sfx_manager.gd`, `main.gd`)**: Add smooth BGM volume ducking (`-7 dB` while Pause/Title/Victory/Defeat menu open, subtle `-4 dB` briefly on `phase2_roar` so the roar punches cleanly through the mix) restoring smoothly on resume/`F5` without breaking `[M]` mute or `BGM: OFF` or `0 ObjectDB leaks`.
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for Boss radar halo state, BGM ducking `volume_db` under Pause / `phase2_roar` / `BGM: OFF`, capture & inspect `production/qa/evidence/sprint21_boss_ring_duck.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
