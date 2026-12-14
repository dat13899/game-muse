# GDD: Combat, Enemies & Progression (`combat-enemies`)

> **Status**: Approved
> **Layer**: Feature
> **Source**: `enemy_manager.gd`, `vfx_manager.gd`, `main.gd`

## Overview
Soft Lock-On ninjutsu combat against Rogue Ninja squads and Landmark Bosses, backed by EXP leveling, wave scoring, and Combo Rank persistence.

## Player Fantasy
Chain fast Taijutsu combos, teleport to thrown Kunai with Hiraishin, and obliterate squads with Rasengan and Chidori.

## Detailed Rules
- `Click`/`J`: 3-hit Combo (`22/22/34` base dmg, `2.85m` reach) with `8.5m` Soft Lock-On and slash VFX.
- `E`/`1`: Rasengan (`30 CK`, `3.5s` base CD, `58` base AoE dmg in `3.2m`).
- `Q`/`2`: Kunai (`8 CK`, `24` dmg) — pressing `Q` while Kunai is flying triggers `Hiraishin` teleport (`15 CK`).
- `R`/`3`: `Kage Bunshin` (`35 CK`, `8.0s` CD) spawns 2 AI clones (`3` at `Lv.3+`) seeking enemies within `16m`.
- `4`: `Chidori` (`Lv.2+`, `45 CK`, `4.5s` CD, `68` base AoE dmg + `3.5m` lunge).
- Landmark Bosses (`170+ HP`) alternate `aoe_windup` (`24` dmg), `dash_charge` (`18` dmg), and 3-shuriken fan (`11` dmg).

## Formulas
- Level Scaling: `lv_mult = 1.0 + (lv - 1) * 0.12`; `exp_next = int(exp_next * 1.35)`; `max_hp += 15`, `max_ck += 15`.
- Hit Score: `int(round(dmg)) * min(5, 1 + combo_hits / 4)`; Combo decays after `3.5s` idle.
- Wave Rank: `S` (`<=90s`, `<=40` dmg taken, `>=6` max combo), `A` (`<=145s`, `<=85` dmg), `B` (`<=220s`), else `C`.

## Edge Cases
- Dash/Rasengan-dash/Chidori/Hiraishin grant brief `invuln_t` i-frames so player isn't unfairly clipped mid-skill.
- Player death resets cleanly at clear spawn with full HP/CK.

## Dependencies
- Depends on: `world-city`, `player-locomotion`.
- Required by: `missions-ux-audio`.

## Tuning Knobs
- Enemy patrol aggro `24m`, wave size `6` (`5` ninjas + `1` Landmark Boss), hitstop `0.028s / 0.055s`.

## Acceptance Criteria
- [x] All 5 player combat skills, Boss patterns, EXP level-ups, and `user://hokage_records.json` Rank persistence pass automated tests.
