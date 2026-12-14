# ADR-0002: Signal Event Bus & JSON Save Persistence

## Status
Accepted

## ADR Dependencies
Depends On: `ADR-0001`

## Engine Compatibility
Godot 4.3.stable (GDScript)

## GDD Requirements Addressed
`combat-enemies`, `missions-ux-audio`: decoupled mission/combat events and persistent high-score/rank storage.

## Decision
Use typed Godot signals on `MissionSystem` and `EnemyManager` wired in `main.gd`, and persist records to `user://hokage_records.json` using `JSON.stringify` / `JSON.parse_string`.

## Performance Implications
Zero per-frame polling overhead for events; negligible disk I/O only on wave record beat.
