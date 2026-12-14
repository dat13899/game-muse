# Game Concept: Millbrook Hokage 3D

> **Status**: Approved
> **Review Verdict**: APPROVED
> **Engine**: Godot 4.3 (Mobile, GDScript)
> **Genre**: 3D Cel-Shaded Open-World Action-Parkour RPG

## Elevator Pitch
Play as Adult Hokage Naruto patrolling a real-world ~2 km² OpenStreetMap 3D city (switchable between Văn Miếu Hanoi and any global coordinates), combining rooftop parkour, water-running, and fluid ninjutsu combat against Rogue Ninja squads and Landmark Bosses.

## Target Audience
- Action-RPG and anime fans who enjoy responsive 3D melee/jutsu combat (`Genshin Impact` / `Naruto Storm` style) and open-world city parkour.
- PC players (Windows x86_64, integrated/mid-range GPUs targeting 60 FPS).

## Game Pillars
1. **Fluid Ninja Traversal**: Snappy default run (`9.6 m/s`), double-jump, auto wall-climb onto flat rooftops, and chakra water-running across real city lakes.
2. **Responsive Soft Lock-On Combat**: Zero-whiff Mouse+WASD combat with Taijutsu combos, Rasengan AoE, Hiraishin Kunai teleport, Chidori lightning dash, and autonomous Kage Bunshin clones.
3. **Real-World 3D City Playground**: Data-driven OSM city geometry with baked Minimap radar, moving street traffic, Ichiraku Ramen healing hub, and Landmark Boss patrols.

## Core Loop
1. **Explore & Navigate**: Use Minimap & Landmark Beacons to traverse real streets, lakes, and rooftops.
2. **Collect & Patrol**: Gather 5 Hokage Scrolls (`+EXP`, `+HP/CK`) and check in at 3 Landmarks.
3. **Fight & Progress**: Defeat 6 Rogue Ninjas + Landmark Boss using combos/jutsu, earn EXP to level up (`+15 Max HP/CK`, `+12% dmg`, unlock `Chidori` at `Lv.2` and 3 clones at `Lv.3`), score Combo Rank (`S/A/B/C`), and save high-score records.

## Visual Identity Anchor
- **One-line Visual Rule**: Crisp stylized anime cel-shading with camera-adaptive ink outlines (`chibi_outline.gdshader`) contrasting vibrant character colors against clean F4Map pastel-white city architecture.
- **Supporting Principles**:
  1. Warm sunlight + cool shadow-tinted 2-step cel ramp (`toon_chibi.gdshader`) keeps Naruto and Rogue Ninjas immediately readable against neutral streets.
  2. High-contrast emissive VFX (cyan Rasengan/Chidori, gold Scrolls, crimson Boss telegraphs) communicate combat state without UI clutter.
  3. Subtle tilt-shift depth blur (`tilt_shift.gdshader`) frames the 3D city like a living miniature diorama.
