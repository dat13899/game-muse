# story-002: Jutsu mới (`Hiraishin` & `Chidori`)

> **Status**: Complete
> **Build step**: core
> **Source**: `design/game-brief.md` — Features (Next Expansion)

## Notes
- `Hiraishin` (`Q` recast while Kunai is in flight, or unlocked at `Lv.2+`): teleports Naruto (`char_pos`) safely to active Kunai position with smoke/flash VFX.
- `Chidori` (`4` or unlocked at `Lv.3+`): high-speed lightning lunge (`45 CK`) with `VfxManager` cyan-white spark shockwave.

## Acceptance Criteria
- [ ] Pressing `Q` again while a player Kunai is active in flight teleports Naruto to a clear spot near the Kunai (`city.find_clear_ground`), consumes `15 CK`, and triggers VFX + SFX.
- [ ] `Chidori` (`4`) unlocks at `Lv >= 2` (or via skill slot), dashes toward locked enemy (`get_lock_target`), deals `68` base AoE/pierce damage, and respects `4.5s` cooldown.
- [ ] Both skills update `RpgHud` cooldown/unlock state and pass headless assertions in `tests/run_tests.gd`.
