# Infinite Studio Loop State

- **Version**: v1.5.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 6 -> COMPLETE | Next: Sprint 7 (PENDING)
- **Status**: READY_FOR_SPRINT_7
- **Last Verified Checks (by Sprint 6 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (102 steps, exit 0)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=12`, exit 0)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.19s mem_delta_mb=0.24`, exit 0)
  - Visual QA: `production/qa/evidence/sprint6_wave_modifier.png` (Wave 3 Ambush Squad, Lv.3 `[Hokage Seal]`, non-clipped 6-slot hotbar, Kunai orange trail + `PARRY x2!`)
- **Sprint 7 Target (`v1.6.0` — Boss Stance Break, HUD Polish & Tech Debt Cleanup)**:
  1. **Boss Stance / Guard Break (`enemy_manager.gd`, `main.gd`, `data/strings.csv`)**: Give Landmark Bosses a visible Stance / Posture gauge (`stance` / `max_stance`); Rasengan, Chidori, and Perfect Parries rapidly deplete stance, triggering a 2.8s `STANCE BROKEN!` dizzy state (`1.5x` bonus damage taken + gold burst VFX + VI/EN floating callout/toast).
  2. **Live Parry Streak HUD & Seal Cooldown Polish (`rpg_hud.gd`, `main.gd`)**: Show active `Parry xN` countdown pill next to the Score/Combo line when `parry_streak > 0`, and reflect effective reduced cooldown on Kunai slot when `Hokage Seal` is active.
  3. **Tech Debt & Leak Audit (`tests/*`, `export_presets.cfg`, `enemy_manager.gd`, `main.gd`)**: Cleanly free orphan nodes/instances flagged as `ObjectDB instances leaked at exit` in `combat_math_test.gd` / `run_tests.gd` / `soak_and_perf_test.gd`, verify `export_presets.cfg` includes all `.translation` & runtime assets cleanly, extend unit/integration tests for Boss Stance Break + Parry HUD badge, capture `production/qa/evidence/sprint7_stance_break.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites pass cleanly.
