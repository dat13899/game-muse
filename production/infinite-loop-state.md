# Infinite Studio Loop State

- **Version**: v1.7.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 8 -> COMPLETE | Next: Sprint 9 (PENDING)
- **Status**: READY_FOR_SPRINT_9
- **Last Verified Checks (by Sprint 8 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`EXPORT_EXIT=0`, `2,662,496` bytes, evidence excluded)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `%TEMP%`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=12`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.21s mem_delta_mb=0.26`, exit 0, 0 leaks; Vulkan `HERO_BENCH=1`: `avg_fps=59.3 avg_ms=16.9 calls=455`)
  - Visual QA: `production/qa/evidence/sprint8_boss_phase2.png` (Boss HUD `[PHA 2]`, toast `BOSS PHA 2: CUỒNG NỘ!`, 5-shuriken fan + red AoE ring, Kunai CD `0.32s`)
- **Sprint 9 Target (`v1.8.0` — Input Smoke E2E, Top-3 Hall of Fame & Boss Phase 2 Audio)**:
  1. **Top-3 Hall of Fame Runs (`main.gd`, `pause_menu.gd`, `data/strings.csv`)**: Extend the SHA-256 signed `user://hokage_records.json` schema with bounded `top_runs` (up to 3 highest runs: `score`, `wave`, `streak`, `rank`) keeping strict tamper rejection & capture-mode write guard; display concise Top-3 Hall of Fame lines in Title/Pause/Victory/Defeat (VI/EN).
  2. **Boss Phase 2 SFX Roar (`sfx_manager.gd`, `main.gd`, `tests/run_tests.gd`)**: Add a dedicated Boss Phase 2 intimidate roar/chakra surge sound triggered when `boss_phase2_entered` fires (consistent with `SfxManager.cleanup()` & `0 ObjectDB leaks`).
  3. **Input-Event Smoke Coverage & QA (`tests/run_tests.gd`, `tests/unit/combat_math_test.gd`)**: Add simulated `InputEventKey` smoke checks (`F5` clean reset, `F1` control hints toggle, `M` audio mute toggle) + Top-3 save tamper/sorting tests, capture & visually verify `production/qa/evidence/sprint9_hall_of_fame_en.png` (EN Phase 2 or Victory/Hall-of-Fame overlay cleanly laid out), rebuild `build/MillbrookHokage.pck`, verify all 4 suites PASS with 0 leaks.
