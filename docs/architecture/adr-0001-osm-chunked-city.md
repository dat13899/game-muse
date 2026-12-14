# ADR-0001: Chunked OSM City & Grid Collision

## Status
Accepted

## ADR Dependencies
None

## Engine Compatibility
Godot 4.3.stable (Mobile Forward, GDScript)

## GDD Requirements Addressed
`world-city`: 2 km² city rendering at 60 FPS, rooftop/water height queries, obstacle step-up.

## Decision
Build buildings in 4×4 `SurfaceTool` spatial chunks, use `MultiMeshInstance3D` for trees/lamps/parked & 32 moving traffic cars, and index polygons in a 20m×20m `Dictionary` grid (`city_builder.gd`).

## Performance Implications
Keeps draw calls around ~350–400 and ground FPS near 60 Hz on Intel UHD 630.
