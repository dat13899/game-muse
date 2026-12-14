# GDD: World & OSM 3D City (`world-city`)

> **Status**: Approved
> **Layer**: Foundation
> **Source**: `city_builder.gd`, `tools/fetch_osm_map.py`

## Overview
Generates a ~2 km² 3D city from `data/hanoi_map.json` with 4×4 spatial building chunks, roads, parks, courtyards, lakes, steles, 32 moving traffic cars, and the Ichiraku Ramen stall.

## Player Fantasy
Explore a recognizable real-world Hanoi district as a playground where every roof, courtyard, and lake is traversable.

## Detailed Rules
- `is_blocked(x, z, margin, y_pos)` queries 20m×20m spatial grid cells for buildings and walls.
- `get_floor_height(x, z, current_y)` resolves ground (`0.25m`), water surface (`0.26m`), and flat rooftops (`b["h"]`).
- `get_step_up_height(x, z, y_pos, margin)` allows automatic step-up onto obstacles `<= y_pos + 1.35m`.
- `update_traffic(dt)` moves 32 `MultiMesh` cars along major road segments (`len >= 26m`).
- Stepping within `2.65m` of `ramen_pos` heals HP & Chakra to 100% (`2.5s` cooldown).

## Formulas
- Grid Cell Index: `Vector2i(floori(x / 20.0), floori(z / 20.0))`
- Traffic Progress: `t = fmod(t + (spd / max(1.0, len)) * dt, 1.0)` where `spd = 6.5 + (i % 4) * 1.4`

## Edge Cases
- Multi-island lakes bridged cleanly in `fetch_osm_map.py` (`bridge_holes`) so triangulation has zero self-intersections.
- `find_clear_ground()` spirals outward (`2m..40m`) if a landmark center sits inside a building footprint.

## Dependencies
- Required by: `player-locomotion`, `combat-enemies`, `missions-ux-audio`.

## Tuning Knobs
- `CELL_SIZE = 20.0`, `CHUNKS = 4`, traffic cap `32` cars, minimap resolution `320×320`.

## Acceptance Criteria
- [x] City builds with zero Z-fighting across ground/courtyard/road/water layers.
- [x] Rooftops, water surfaces, traffic lanes, and clear spawn/mission spots resolve deterministically.
