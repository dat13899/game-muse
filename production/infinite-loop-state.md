# Infinite Studio Loop State

- **Version**: v1.3.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 4 -> COMPLETE | Next: Sprint 5 (PENDING)
- **Status**: READY_FOR_SPRINT_5
- **Last Verified Checks (by Sprint 4 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (102 steps, exit 0)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=12`)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.20s mem_delta_mb=0.24`)
  - Visual QA: `production/qa/evidence/sprint4_parry_en.png` (EN HUD + Perfect Parry shockwave + emerald Chakra Orb + non-overlapping toast)
- **Sprint 5 Target (`v1.4.0` — Combat Variety & Build Hygiene)**:
  1. **Enemy Variety & Parry Streak (`enemy_manager.gd`, `main.gd`)**: Add a Ranged Rogue Ninja variant (keeps mid-range distance & throws Kunai telegraphed projectiles parryable/dodgeable) + Consecutive Perfect Parry streak bonus (parry chain within 4.0s awards extra CK + score multiplier & floating streak badge).
  2. **Camera & Lock-On Wall Polish (`main.gd`)**: Smooth lock-on camera offset interpolation and simple ground/building clearance check so tight street fights near walls never clip or jerk.
  3. **Packaging Hygiene & QA (`export_presets.cfg`, `tests/run_tests.gd`)**: Exclude `production/qa/evidence/*` from `.pck` export filters (`asset-audit` cleanup), add unit/integration tests for ranged variant & parry streak, capture `production/qa/evidence/sprint5_combat_streak.png`, rebuild `build/MillbrookHokage.pck`, and re-verify all 4 suites.
