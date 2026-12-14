# Infinite Studio Loop State

- **Version**: v1.25.0
- **Stage**: Release / Live Evolution
- **Current Sprint**: Sprint 26 -> COMPLETE (commit `0adacb3`) | Sprint 27 (STOPPED_BEFORE_CODE_EDIT)
- **Status**: STOPPED_BY_USER
- **Last Verified Checks (by Sprint 26 dev)**:
  - `export-pack build/MillbrookHokage.pck` PASS (`EXPORT_EXIT=0`, 102 steps)
  - Vulkan Capture `_quit_capture()`: `EXIT=0`, `0 ObjectDB leaks` (`sprint26_roof_snap_hint.png`)
  - `combat_math_test.gd` PASS (`UNIT_TESTS_PASSED`, 0 ObjectDB leaks, 0 file-open errors)
  - `run_tests.gd` (source & `--main-pack build/MillbrookHokage.pck` from `$env:TEMP`) PASS (`TESTS_PASSED: traffic=32 enemies=6 sfx=13`, 0 leaks, 0 file-open errors)
  - `soak_and_perf_test.gd` PASS (`SOAK_PASSED frames=300 dur=2.23s mem_delta_mb=0.25 draw_calls=0`, 0 leaks, 0 file-open errors)
  - Visual QA: `production/qa/evidence/sprint26_roof_snap_hint.png` (`210m` badge, concentric snap ring + `Scroll (Roof) ~63m`, bottom-left `[RMB] WP` micro-hint, 0 overlap)
- **Sprint 27 Target (`v1.26.0` — Mission Card Hover Highlight & Low-HP Ichiraku Quick-Ping)**:
  1. **Mission Card Hover Highlight (`mission_system.gd`, `data/strings.csv`)**: Connect `mouse_entered`/`mouse_exited` on `mission_card` (`_card_hovered`) to brighten the card border in subtle Cyan and append a crisp `[LMB: Ping Nearest]` / `[Click: Hẹn Gần]` footer/tag (cleared cleanly on `mouse_exited`/`paused`/`KEY_F5`) without breaking layout height.
  2. **Low-HP Ichiraku Card Click-to-Ping (`mission_system.gd`, `main.gd`)**: When `low_hp_aid` is active (`HP < 45%` & Ramen ready), clicking on the Ichiraku row inside `mission_card` (or `Alt`/`Shift`+Left-Click on card) calls `ping_ichiraku_ramen()` -> `toggle_or_set_waypoint(ramen_pos, false)` without triggering player melee (`action_lock == 0.0`).
  3. **E2E Verification & Visual QA (`tests/*`, `docs/release-notes-v1.0.md`)**: Extend unit/E2E tests for card hover border/label VI/EN + exit clear and clicking Ichiraku row -> Cyan Waypoint at `ramen_pos`; capture & inspect `production/qa/evidence/sprint27_card_hover_ping.png`, rebuild `build/MillbrookHokage.pck`, verify all 4 suites PASS with 0 ObjectDB leaks & 0 file-open errors.
