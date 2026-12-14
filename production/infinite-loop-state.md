# Infinite Studio Loop State

- **Version**: v1.6.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 7 -> COMPLETE | Next: Sprint 8 (PENDING)
- **Status**: READY_FOR_SPRINT_8
- **Last Verified Checks (by Sprint 7 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (57 files packed, 0 evidence files, exit 0)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `%TEMP%`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=12`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.20s mem_delta_mb=0.24`, exit 0, 0 leaks)
  - Visual QA: `production/qa/evidence/sprint7_stance_break.png` (Boss Stance bar + `STANCE BROKEN! x1.5 DMG`, `Parry x3 · 3.2s` pill, `[Q] Kunai/TP 0.32s`)
- **Sprint 8 Target (`v1.7.0` — Boss Phase 2, VFX/Prop Perf & Save Integrity)**:
  1. **Boss Phase 2 Enrage (`enemy_manager.gd`, `main.gd`, `rpg_hud.gd`, `data/strings.csv`)**: Below `50% HP`, Landmark Bosses enter Phase 2 once (burst VFX + VI/EN toast + `[PHASE 2]` Boss HUD indicator + cross/multi-angle AoE telegraph & faster rhythm).
  2. **Perf & Pooling (`vfx_manager.gd`, `city_builder.gd`, `tests/smoke/soak_and_perf_test.gd`)**: Share meshes/materials & pool transient VFX rings/slashes in `vfx_manager.gd`, set sensible `visibility_range_end` distance culling on minor street props/signage in `city_builder.gd` to cut draw calls, and verify soak frame budget (`mem_delta_mb <= 1.0`).
  3. **Save Tamper Hardening & QA (`main.gd`, `tests/*`)**: Add SHA-256 integrity signature + range clamping to `user://hokage_records.json` (with safe one-time migration for legacy unsigned files and rejection of tampered fields), add unit & integration tests, capture & visually inspect `production/qa/evidence/sprint8_boss_phase2.png`, rebuild `build/MillbrookHokage.pck`, verify all 4 suites PASS with 0 ObjectDB leaks.
