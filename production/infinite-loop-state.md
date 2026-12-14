# Infinite Studio Loop State

- **Version**: v1.26.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 27 -> COMPLETE | Next: Sprint 28 (PENDING)
- **Status**: READY_FOR_SPRINT_28
- **Last Verified Checks (by Sprint 27 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`2,819,696` bytes, exit 0)
  - Vulkan Capture `_quit_capture()`: `0 ObjectDB leaks` (`sprint27_card_hover_ping.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, exit 0, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, exit 0, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.23s mem_delta_mb=0.25 draw_calls=0`, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint27_card_hover_ping.png` (`mission_card` 2px Cyan hover border + `[LMB: Ping Nearest] [Click Ichiraku]` single-line footer + Waypoint ripple on `[R]` Ichiraku, 0 overlap)
- **Sprint 28 Target (`v1.27.0` — Compass Verticality `▲`/`▼` & Drone Jump-to-Waypoint)**:
  1. **Compass & 3D Elevation Clue (`▲`/`▼`) (`mission_system.gd`)**: Add a concise vertical elevation indicator (`▲` when target sits `>= 3.5m` above player, `▼` when `>= 3.5m` below player) to offscreen Compass labels (`[★] 65m ▲`, `WP 72m ▲`) and the 3D Waypoint `Label3D`, helping players judge rooftop vs street targets immediately.
  2. **Drone Jump-to-Waypoint (`main.gd`, `mission_system.gd`)**: Pressing `Alt+G` (or clicking the `• WP ~XXm` badge on `mission_card` while Drone/Play active) switches cleanly to Drone view centered & clamped over the active Waypoint (`drone_target = wp_pos`, `clamp_drone_view()`), making cross-city scouting effortless.
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for `▲`/`▼` elevation indicator across Compass/3D `Label3D` and `Alt+G` / WP badge Drone Jump-to-Waypoint; capture & inspect `production/qa/evidence/sprint28_elevation_drone_jump.png`, rebuild `build/MillbrookHokage.pck`, and verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
