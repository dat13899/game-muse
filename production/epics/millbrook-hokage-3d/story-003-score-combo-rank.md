# story-003: Bảng điểm & Combo Rank (`S/A/B/C`)

> **Status**: Complete
> **Build step**: core
> **Source**: `design/game-brief.md` — Features (Next Expansion)

## Notes
- Track hit combo counter (`combo_hits`, decays after `3.5s` without hit) and wave clear time in `main.gd`.
- Persist best score & rank to `user://hokage_records.json` cleanly.

## Acceptance Criteria
- [ ] HUD displays live Combo hit counter and total Score during combat; combo decays cleanly after `3.5s` idle.
- [ ] Completing a full enemy wave calculates Rank (`S`, `A`, `B`, `C`) from clear time, max combo, and damage taken, and shows a brief summary toast/card.
- [ ] Best score and Rank persist across runs in `user://hokage_records.json` and pass unit/integration checks in `tests/run_tests.gd`.
