# Sprint 94 Plan — Glide Chain Combo (v1.93.0)

Status: PLANNED (chưa chạy; loop đang STOPPED_BY_USER từ sprint 93)
Previous: Sprint 93 COMPLETE — Wind Glide HUD timer pill & Dash slot cyan cue, v1.92.0
Carryover: none

## Goal
Nối chuỗi Updraft (88-92) + Wind Glide HUD (93) thành một vòng parkour có thưởng:
bay qua nhiều updraft liên tiếp thì tích combo, đáp đất an toàn thì nhận thưởng.

## Stories
1. **Glide chain counter** — Đếm số updraft chạm liên tiếp trong một lần glide;
   HUD pill hiện "x2, x3..." cạnh timer pill của sprint 93. Rớt đất thì reset.
2. **Landing reward** — Đáp đất sau chain >= 3: +CK theo chain (vd +5 CK mỗi mốc),
   floating text 3D + SFX cue, dùng lại hệ floating text của finisher (sprint 87).
3. **Minimap chain cue** — Updraft tiếp theo trong chain nhấp nháy trên minimap
   (mở rộng marker sprint 89), waypoint tự chuyển sang updraft gần nhất chưa chạm.

## Acceptance
- Unit test mới cho chain counter + reward math trong `tests/unit/combat_math_test.gd`
  (hoặc file test parkour riêng), `UNIT_TESTS_PASSED`.
- `run_tests.gd`: `TESTS_PASSED`, 0 ObjectDB leaks.
- Visual QA screenshot: `production/qa/evidence/sprint94_glide_chain.png`.
- Export pack exit 0, version bump v1.93.0.

## Out of scope
- Map mới, boss mới, jutsu mới. Sprint này chỉ nối hệ glide/updraft sẵn có.
