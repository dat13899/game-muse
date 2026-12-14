# story-001: Boss theo địa danh

> **Status**: Complete
> **Build step**: core
> **Source**: `design/game-brief.md` — Features (Next Expansion)

## Notes
- Extend `enemy_manager.gd` (`_spawn_squads` / `_spawn_enemy`) to bind Boss title & signature move set to nearby `city.landmarks` name.
- Reuse `boss_ring` telegraph and `rpg_hud.gd` Boss HP bar.

## Acceptance Criteria
- [ ] Each spawned Boss pulls a nearby landmark name from `city.landmarks` (fallback to `city.location_name`) and displays it on tag + top Boss HP bar.
- [ ] Landmark Boss selects at least 2 distinct attack patterns (e.g. AOE Slam + Shuriken Fan or Dash Charge) with red ground warning before impact.
- [ ] Defeating a Landmark Boss grants bonus EXP (`>= 90`) and updates `MissionSystem` / `tests/run_tests.gd` pass without regressions.
