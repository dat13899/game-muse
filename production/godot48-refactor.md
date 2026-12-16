# Godot 4.8 refactor plan
1. Trail3D: dash done, kunai done, chidori/slash next
2. NavigationAgent3D enemy pathfinding
3. CharacterBody3D + move_and_slide player/enemy collision
4. Area3D projectile/explosion, RayCast3D lock-on LOS
5. Tween UI/VFX, Timer cooldowns
6. ConfigFile settings, TranslationServer i18n
7. AudioStreamPolyphonic + buses
8. SpringArm3D camera anti-clip
Each step: test unit+E2E, screenshot, local only, no push/build without Dat order.

## Audit 2026-12-16 14:12 (self-check, local only)
Real: Trail3D dash+kunai, enemy steering around buildings (not navmesh),
Tween toast, TranslationServer registration in project.godot.
Was cosmetic, now wired: kunai Area3D body_entered kills kunai on building
hit (radius 0.18); camera anti-clip now also raycasts building
StaticBody3D via PhysicsRayQueryParameters3D, manual polygon sampling kept
as fallback outside the 260m body zone. Unit test on Godot 4.8:
UNIT_TESTS_PASSED.
Still manual / not done: CharacterBody3D move_and_slide (player+enemy),
NavigationAgent3D navmesh, SpringArm3D camera rig, Area3D enemy hits
(enemies have no physics bodies yet).
Note: refactor steps after 4.8b are LOCAL only, not in the 4.8b build Dat
has; animation fix in 4.8b still unconfirmed by Dat playtest.

## Update 2026-12-16 14:17
Done: CharacterBody3D hero proxy synced, NavigationRegion3D navmesh grid
walkable near center, SpringArm3D camera arm node. E2E TESTS_PASSED on 4.8.
Manual parkour movement remains authoritative for rooftop climbing.
