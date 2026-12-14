# Smoke Test: Critical Paths

**Purpose**: Verify core gameplay, world, combat, and UI in under 10 minutes.
**Run via**: `/smoke-check` or `tests/run_tests.gd`

## Core Stability
1. `main.tscn` launches cleanly with `data/hanoi_map.json` and `models/hero.glb`.
2. `Esc` opens/closes Pause Menu and frees mouse look; `Tab` toggles Chibi / Aerial F4Map camera.

## Core Mechanics
3. `WASD` moves at `9.6 m/s`, `Space x2` double-jumps, running into walls climbs/steps onto rooftops.
4. `Click`/`J` (Combo), `E` (`Rasengan`), `Q` (`Kunai`), `R` (`Kage Bunshin`) lock onto nearby enemies and deal damage.
5. `5` Scrolls, `3` Landmark Beacons, `6` Rogue Ninjas + Boss update Minimap and grant EXP/Level-Up.
6. Ichiraku Ramen restores HP & Chakra; `32` traffic cars drive along major roads; `12` SFX + BGM loop load cleanly.

## Performance
7. Ground view holds `>= 59 FPS` (VSync 60 Hz) on Intel UHD 630 (`HERO_BENCH=1`).
