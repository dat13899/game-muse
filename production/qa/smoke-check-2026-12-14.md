# Smoke Check Report (2026-12-14)
> **Verdict**: PASS

- **Automated Suites**:
  - `tests/unit/combat_math_test.gd` → `UNIT_TESTS_PASSED`
  - `tests/integration/game_loop_test.gd` → `INTEGRATION_ENTRY_OK`
  - `tests/run_tests.gd` (run directly and via `--main-pack build/MillbrookHokage.pck`) → `TESTS_PASSED: traffic=32 enemies=6 sfx=12`
  - `tests/smoke/soak_and_perf_test.gd` → `SOAK_PASSED frames=300 dur=2.06s mem_delta_mb=0.24`
- **Visual UI Evidence (`production/qa/evidence/`)**:
  - `release_hud_evidence.png`, `ui_start.png`, `ui_victory.png`, `ui_defeat.png`, `ui_help.png` — all rendered at `1280×720` and visually inspected.
- **Release Package**: `build/MillbrookHokage.exe` + `build/MillbrookHokage.pck` (`3.3 MB`).
