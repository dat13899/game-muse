extends Node
## Spawns & updates Ninja Luu Vong enemies across OSM landmarks/streets with AI, HP bars, and hit reactions.

const CityBuilder = preload("res://city_builder.gd")
const HeroController = preload("res://hero_controller.gd")
const SwarmEnemy = preload("res://swarm_enemy.gd")
const SWARM_PER_ELITE := 9

signal enemy_damaged(pos: Vector3, dmg: float, heavy: bool)
signal enemy_defeated(done_count: int, total_count: int, pos: Vector3, is_boss: bool)
signal boss_stance_broken(pos: Vector3, boss_title: String)
signal boss_stance_recovered(pos: Vector3)
signal boss_stance_vulnerable(pos: Vector3)
signal stance_finisher_landed(pos: Vector3, dmg: float, is_deep: bool)
signal boss_phase2_entered(pos: Vector3, boss_title: String)
signal boss_regen_interrupted(pos: Vector3)
signal boss_stance_locked(pos: Vector3)
signal boss_deep_break(pos: Vector3)
signal attack_telegraph_cue(pos: Vector3, is_boss: bool)
signal projectile_deflected(pos: Vector3, count: int)
signal player_hit(dmg: float, knock_dir: Vector2)
signal orb_collected(pos: Vector3)

const MAX_ORBS := 16
const MAX_ENEMY_PROJECTILES := 24
const BOSS_MAX_STANCE := 100.0
const BOSS_STANCE_BROKEN_DUR := 2.8
const BOSS_DEEP_BREAK_BONUS := 0.6
const BOSS_STANCE_REGEN_RATE := 10.0
const BOSS_STANCE_REGEN_P2_MULT := 1.35
const BOSS_STANCE_REGEN_DELAY := 1.2
const BOSS_STANCE_REGEN_PARRY_EXT := 0.5
const BOSS_STANCE_REGEN_DELAY_MAX := 2.0
const BOSS_STANCE_MAX_LOCK_THRESHOLD := 1.8
const BOSS_STANCE_MAX_LOCK_COLOR := Color(0.55, 0.90, 1.0)
const BOSS_STANCE_REGEN_INTERRUPT_CHIP := 4.0
const BOSS_STANCE_GRACE_DUR := 1.5
const BOSS_STANCE_GRACE_P2_DUR := 1.0
const BOSS_STANCE_GRACE_CUE_WIN := 0.4
const BOSS_STANCE_VULN_FLASH_DUR := 0.35
const STANCE_FINISHER_MULT := 1.5
const DEEP_BREAK_FINISHER_MULT := 1.75
const WAVE_MODIFIERS := [
	{"id": "patrol", "name_vi": "Tuần tra chuẩn", "name_en": "Standard Patrol", "desc_vi": "Nhịp độ cân bằng", "desc_en": "Balanced pace", "ck_regen_mult": 1.0, "orb_ck_bonus": 0.0, "score_mult": 1.0, "speed_mult": 1.0, "hex": "#b8c2d8"},
	{"id": "chakra_surge", "name_vi": "Bùng nổ Chakra", "name_en": "Chakra Surge", "desc_vi": "Hồi CK nhanh & Ngọc +5 CK", "desc_en": "Faster CK regen & Orb +5 CK", "ck_regen_mult": 1.4, "orb_ck_bonus": 5.0, "score_mult": 1.0, "speed_mult": 1.0, "hex": "#45e6ff"},
	{"id": "ambush", "name_vi": "Đội phục kích", "name_en": "Ambush Squad", "desc_vi": "Nhiều Tầm Xa & +25% điểm", "desc_en": "More Ranged & +25% pts", "ck_regen_mult": 1.0, "orb_ck_bonus": 0.0, "score_mult": 1.25, "speed_mult": 1.0, "hex": "#ffaa3b"},
	{"id": "hokage_trial", "name_vi": "Thử thách Hokage", "name_en": "Hokage Trial", "desc_vi": "Địch nhanh hơn & x1.5 điểm", "desc_en": "Faster enemies & 1.5x score", "ck_regen_mult": 1.0, "orb_ck_bonus": 0.0, "score_mult": 1.5, "speed_mult": 1.22, "hex": "#ff5c7c"},
]

func is_akatsuki_wave(w: int = -1) -> bool:
	var lv_w := wave_level if w < 1 else w
	return lv_w >= 6 and lv_w % 3 == 0

func get_wave_modifier(w: int = -1) -> Dictionary:
	var lv_w := wave_level if w < 1 else w
	if is_akatsuki_wave(lv_w):
		var ak := {"id": "akatsuki", "name_vi": "Akatsuki xâm lược", "name_en": "Akatsuki Invasion", "desc_vi": "Hộ Pháp & Sát Thủ, x1.5 điểm", "desc_en": "Brutes & Assassins, 1.5x score", "ck_regen_mult": 1.0, "orb_ck_bonus": 5.0, "score_mult": 1.5, "speed_mult": 1.08, "hex": "#ff2a2a"}
		ak["name"] = ak["name_en"] if lang_code == "en" else ak["name_vi"]
		ak["desc"] = ak["desc_en"] if lang_code == "en" else ak["desc_vi"]
		return ak
	var idx := clampi(lv_w - 1, 0, WAVE_MODIFIERS.size() - 1)
	var m: Dictionary = WAVE_MODIFIERS[idx].duplicate()
	m["name"] = m["name_en"] if lang_code == "en" else m["name_vi"]
	m["desc"] = m["desc_en"] if lang_code == "en" else m["desc_vi"]
	return m

var city: CityBuilder
var world_root: Node3D
var enemies: Array = []
var enemy_shurikens: Array = []
var orbs: Array = []
var last_hit_attacker: Dictionary = {}
var last_defeated_kind := ""
var _last_hit_parried := false
var _in_shuriken_hit := false
var total_enemies := 0
var defeated_count := 0
var wave_level := 1
var lang_code := "vi"
var lock_ring: MeshInstance3D
var boss_ring: MeshInstance3D
var boss_aura: MeshInstance3D
var _boss_ring_mat: StandardMaterial3D
var _aura_pulse_t := 0.0
var _kunai_telegraphs: Array = []
var _kunai_telegraph_mesh: BoxMesh

func setup(p_city: CityBuilder, p_root: Node3D) -> void:
	city = p_city
	world_root = p_root
	_build_lock_ring()
	_spawn_squads()

func respawn_wave(next_wave: int = -1) -> void:
	wave_level = next_wave if next_wave > 0 else (wave_level + 1)
	for e in enemies:
		e["stance_grace_t"] = 0.0
		e["stance_flash_t"] = 0.0
		e["stance_regen_delay"] = 0.0
		e["broken_t"] = 0.0
		e["finisher_ready"] = false
		e["deep_broken"] = false
		var sbar: Variant = e.get("stance_bar")
		if sbar is MeshInstance3D and is_instance_valid(sbar):
			(sbar as MeshInstance3D).scale.y = 1.0
		var smat: Variant = e.get("stance_mat")
		if smat is StandardMaterial3D:
			(smat as StandardMaterial3D).albedo_color = Color(1.0, 0.82, 0.18)
		e["stance_mat"] = null
		if is_instance_valid(e["node"]):
			e["node"].queue_free()
	enemies.clear()
	clear_projectiles()
	clear_orbs()
	_hide_all_kunai_telegraphs()
	last_hit_attacker = {}
	defeated_count = 0
	if boss_ring:
		boss_ring.visible = false
	_sync_boss_aura(false)
	_aura_pulse_t = 0.0
	_spawn_squads()

func _exit_tree() -> void:
	cleanup()

func cleanup() -> void:
	for r in [lock_ring, boss_ring, boss_aura]:
		if is_instance_valid(r):
			r.queue_free()
	lock_ring = null
	boss_ring = null
	boss_aura = null
	_boss_ring_mat = null
	for e in enemies:
		e["stance_grace_t"] = 0.0
		e["stance_flash_t"] = 0.0
		e["stance_regen_delay"] = 0.0
		e["broken_t"] = 0.0
		e["finisher_ready"] = false
		e["deep_broken"] = false
		var sbar: Variant = e.get("stance_bar")
		if sbar is MeshInstance3D and is_instance_valid(sbar):
			(sbar as MeshInstance3D).scale.y = 1.0
		var smat: Variant = e.get("stance_mat")
		if smat is StandardMaterial3D:
			(smat as StandardMaterial3D).albedo_color = Color(1.0, 0.82, 0.18)
		e["stance_mat"] = null
		e["stance_bar"] = null
	for kt in _kunai_telegraphs:
		var kn: Variant = kt.get("node")
		if is_instance_valid(kn):
			(kn as Node).queue_free()
	_kunai_telegraphs.clear()
	_kunai_telegraph_mesh = null

func _build_lock_ring() -> void:
	lock_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.72; tm.outer_radius = 0.88; tm.rings = 24; tm.ring_segments = 8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.38, 0.16)
	mat.emission_enabled = true; mat.emission = Color(1.0, 0.42, 0.14); mat.emission_energy_multiplier = 1.8
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.material = mat
	lock_ring.mesh = tm
	lock_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lock_ring.visible = false
	world_root.add_child(lock_ring)

	boss_ring = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 3.2; cm.bottom_radius = 3.2; cm.height = 0.08; cm.radial_segments = 28
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.98, 0.16, 0.18, 0.35)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_boss_ring_mat = bmat
	cm.material = bmat
	boss_ring.mesh = cm
	boss_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	boss_ring.visible = false
	world_root.add_child(boss_ring)

	boss_aura = MeshInstance3D.new()
	var am := TorusMesh.new()
	am.inner_radius = 1.15; am.outer_radius = 1.45; am.rings = 24; am.ring_segments = 8
	var amat := StandardMaterial3D.new()
	amat.albedo_color = Color(1.0, 0.34, 0.10, 0.85)
	amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amat.emission_enabled = true; amat.emission = Color(1.0, 0.38, 0.12); amat.emission_energy_multiplier = 2.2
	amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.material = amat
	boss_aura.mesh = am
	boss_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	boss_aura.visible = false
	world_root.add_child(boss_aura)

func _sync_boss_aura(active: bool, pos: Vector3 = Vector3.ZERO, dt: float = 0.0) -> void:
	if not boss_aura:
		return
	boss_aura.visible = active
	if active:
		_aura_pulse_t += dt * 4.5
		var s := 1.0 + 0.14 * sin(_aura_pulse_t)
		boss_aura.position = Vector3(pos.x, pos.y + 0.12, pos.z)
		boss_aura.scale = Vector3(s, 1.0, s)
		boss_aura.rotation.y += dt * 1.8

func _spawn_squads() -> void:
	var sp := city.spawn_xz
	var spots: Array[Vector2] = []

	# 1. Place 1 nearby training rogue ninja ~24-42m away so combat is immediately accessible
	var near_cands: Array = []
	for st in city.street_spots:
		var d := st.distance_to(sp)
		if d >= 22.0 and d <= 52.0:
			near_cands.append({"p": st, "d": d})
	near_cands.sort_custom(func(a, b): return a["d"] < b["d"])
	if not near_cands.is_empty():
		spots.append(city.find_clear_ground(near_cands[0]["p"], 0.0, 12.0))
	else:
		spots.append(city.find_clear_ground(sp + Vector2(18.0, -18.0), 4.0, 32.0))

	# 2. Place remaining rogue ninjas guarding streets/landmarks 65..280m from spawn
	var far_cands: Array = []
	for lm in city.landmarks:
		var d: float = lm["pos"].distance_to(sp)
		if d >= 60.0 and d <= 300.0:
			far_cands.append({"p": lm["pos"], "d": d})
	for st in city.street_spots:
		var d := st.distance_to(sp)
		if d >= 65.0 and d <= 280.0:
			far_cands.append({"p": st, "d": d})
	far_cands.sort_custom(func(a, b): return a["d"] < b["d"])

	for c in far_cands:
		var pt: Vector2 = c["p"]
		var ok := true
		for ex in spots:
			if pt.distance_to(ex) < 44.0:
				ok = false; break
		if ok:
			spots.append(city.find_clear_ground(pt, 3.0, 28.0))
			if spots.size() >= 6:
				break

	var mod := get_wave_modifier()
	for i in spots.size():
		var is_boss := (i == spots.size() - 1 and spots.size() >= 4)
		var is_ranged := (not is_boss) and (i >= 1 if mod["id"] == "ambush" else i % 2 == 1)
		var kind_ov := ""
		if not is_boss and is_akatsuki_wave():
			kind_ov = ["brute", "assassin", "ranged", "brute", "assassin"][mini(i, 4)]
		elif not is_boss and wave_level >= 2 and mod["id"] != "ambush":
			if i == 0: kind_ov = "brute"
			elif i == 2: kind_ov = "assassin"
		_spawn_enemy(spots[i], is_boss, i, is_ranged, kind_ov)
	for i in spots.size():
		for j in SWARM_PER_ELITE:
			var ang := TAU * float(j) / float(SWARM_PER_ELITE) + float(i) * 0.7
			var rad := 3.0 + float(j % 3) * 2.0
			var sxz := city.find_clear_ground(spots[i] + Vector2(cos(ang), sin(ang)) * rad, 0.0, 8.0)
			_spawn_swarm(sxz, i * SWARM_PER_ELITE + j)
	total_enemies = enemies.size()

func _spawn_enemy(xz: Vector2, is_boss: bool, idx: int, is_ranged: bool = false, kind_ov: String = "") -> void:
	var hc := HeroController.new()
	var sc := 1.32 if is_boss else (1.45 if kind_ov == "brute" else (1.05 if kind_ov == "assassin" else 1.15))
	hc.scale = Vector3(sc, sc, sc)
	var fy := city.get_floor_height(xz.x, xz.y, 0.3)
	hc.position = Vector3(xz.x, fy, xz.y)
	world_root.add_child(hc)
	_recolor_rogue(hc, is_boss, is_ranged, kind_ov)

	# Floating HP bar + label above head
	var hp_root := Node3D.new()
	hp_root.position = Vector3(0.0, 2.05, 0.0)
	hc.add_child(hp_root)

	var bg := MeshInstance3D.new()
	var qbg := QuadMesh.new(); qbg.size = Vector2(0.95, 0.11)
	var mbg := StandardMaterial3D.new(); mbg.albedo_color = Color(0.10, 0.08, 0.12, 0.85)
	mbg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mbg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mbg.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qbg.material = mbg; bg.mesh = qbg; bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hp_root.add_child(bg)

	var fg := MeshInstance3D.new()
	var qfg := QuadMesh.new(); qfg.size = Vector2(0.89, 0.07)
	var mfg := StandardMaterial3D.new()
	mfg.albedo_color = Color(0.96, 0.25, 0.24) if not is_boss else Color(0.92, 0.34, 0.96)
	mfg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mfg.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qfg.material = mfg; fg.mesh = qfg; fg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fg.position = Vector3(0.0, 0.0, 0.01)
	hp_root.add_child(fg)

	var stance_fg: MeshInstance3D = null
	var stance_mat: StandardMaterial3D = null
	if is_boss:
		var sbg := MeshInstance3D.new()
		var qsbg := QuadMesh.new(); qsbg.size = Vector2(0.95, 0.065)
		var msbg := StandardMaterial3D.new(); msbg.albedo_color = Color(0.10, 0.08, 0.04, 0.85)
		msbg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; msbg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		msbg.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		qsbg.material = msbg; sbg.mesh = qsbg; sbg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sbg.position = Vector3(0.0, -0.095, 0.0)
		hp_root.add_child(sbg)

		stance_fg = MeshInstance3D.new()
		var qsfg := QuadMesh.new(); qsfg.size = Vector2(0.89, 0.042)
		stance_mat = StandardMaterial3D.new()
		stance_mat.albedo_color = Color(1.0, 0.82, 0.18)
		stance_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		stance_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		qsfg.material = stance_mat; stance_fg.mesh = qsfg; stance_fg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stance_fg.position = Vector3(0.0, -0.095, 0.01)
		hp_root.add_child(stance_fg)

	var kind := "boss" if is_boss else (kind_ov if kind_ov != "" else ("ranged" if is_ranged else "melee"))
	var landmark := city.nearest_landmark(xz.x, xz.y)
	var boss_title := _enemy_title(is_boss, landmark, idx, kind)
	var base_tag_col := Color(1.0, 0.62, 0.96) if is_boss else (Color(1.0, 0.45, 0.30) if kind == "brute" else (Color(0.85, 0.55, 1.0) if kind == "assassin" else (Color(0.65, 0.92, 1.0) if is_ranged else Color(1.0, 0.72, 0.72))))
	var tag := Label3D.new()
	tag.text = boss_title
	tag.font_size = 24; tag.pixel_size = 0.011
	tag.modulate = base_tag_col
	tag.outline_size = 6; tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position = Vector3(0.0, 0.16, 0.0)
	tag.visibility_range_end = 45.0
	hp_root.add_child(tag)

	var max_hp := (170.0 + float(wave_level - 1) * 45.0) if is_boss else (90.0 + float(wave_level - 1) * 20.0) * (2.2 if kind == "brute" else (0.7 if kind == "assassin" else 1.0))
	var nav_agent := NavigationAgent3D.new()
	nav_agent.path_desired_distance = 1.2
	nav_agent.target_desired_distance = 1.8
	hc.add_child(nav_agent)
	hc.add_to_group("enemies")
	enemies.append({
		"node": hc, "nav": nav_agent,
		"hp_bar": fg,
		"stance_bar": stance_fg,
		"stance_mat": stance_mat,
		"hp_root": hp_root,
		"tag": tag,
		"tag_col": base_tag_col,
		"landmark": landmark,
		"idx": idx,
		"kind": kind, "base_scale": sc,
		"boss_title": boss_title,
		"pos": Vector3(xz.x, fy, xz.y),
		"home": xz,
		"patrol_ang": float(idx) * 1.4,
		"facing": Vector2(0.0, 1.0),
		"vel": Vector3.ZERO,
		"hp": max_hp,
		"max_hp": max_hp,
		"stance": BOSS_MAX_STANCE if is_boss else 0.0,
		"max_stance": BOSS_MAX_STANCE if is_boss else 0.0,
		"broken_t": 0.0,
		"finisher_ready": false,
		"deep_broken": false,
		"stance_grace_t": 0.0,
		"stance_flash_t": 0.0,
		"stance_regen_delay": 0.0,
		"is_boss": is_boss,
		"phase2": false,
		"state": "idle",       # idle, chase, windup, kunai_windup, aoe_windup, dash_charge, recover, stagger, stance_broken, dead
		"state_t": 0.0,
		"atk_cd": 0.6,
		"special_cd": 4.2,
		"shuriken_cd": 1.4 if is_ranged else 3.4,
		"pattern_i": 0,
		"hit_pending": false,
		"dead": false,
		"telegraph_idx": -1,
		"telegraph_slots": [],
		"cue_played": false,
	})

func _spawn_swarm(xz: Vector2, idx: int) -> void:
	var node := SwarmEnemy.new()
	var fy := city.get_floor_height(xz.x, xz.y, 0.3)
	node.position = Vector3(xz.x, fy, xz.y)
	world_root.add_child(node)
	var hp_root := Node3D.new()
	hp_root.position = Vector3(0.0, 2.15, 0.0)
	node.add_child(hp_root)
	var fg := MeshInstance3D.new()
	var qfg := QuadMesh.new(); qfg.size = Vector2(0.7, 0.06)
	var mfg := StandardMaterial3D.new()
	mfg.albedo_color = Color(0.96, 0.45, 0.30)
	mfg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mfg.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qfg.material = mfg; fg.mesh = qfg; fg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hp_root.add_child(fg)
	var max_hp := 35.0 + float(wave_level - 1) * 6.0
	enemies.append({
		"node": node, "hp_bar": fg, "stance_bar": null, "stance_mat": null,
		"hp_root": hp_root, "tag": null, "tag_col": Color.WHITE,
		"landmark": "", "idx": idx, "kind": "swarm",
		"boss_title": "Swarm Ninja" if lang_code == "en" else "Lính Ninja",
		"pos": Vector3(xz.x, fy, xz.y), "home": xz,
		"patrol_ang": float(idx) * 0.9, "facing": Vector2(0.0, 1.0),
		"vel": Vector3.ZERO, "hp": max_hp, "max_hp": max_hp,
		"stance": 0.0, "max_stance": 0.0, "broken_t": 0.0,
		"finisher_ready": false, "deep_broken": false,
		"stance_grace_t": 0.0, "stance_flash_t": 0.0, "stance_regen_delay": 0.0,
		"is_boss": false, "phase2": false, "state": "idle", "state_t": 0.0,
		"atk_cd": 0.8, "special_cd": 4.2, "shuriken_cd": 3.4,
		"pattern_i": 0, "hit_pending": false, "dead": false,
		"telegraph_idx": -1, "telegraph_slots": [], "cue_played": false,
	})

func _recolor_rogue(node: Node, is_boss: bool, is_ranged: bool = false, kind_ov: String = "") -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for s in mi.get_surface_override_material_count():
			var sm := mi.get_active_material(s)
			if sm is ShaderMaterial:
				var mat := sm.duplicate() as ShaderMaterial
				var orig := mi.mesh.surface_get_material(s) if mi.mesh else null
				var mn := orig.resource_name.to_lower() if orig else ""
				if "cloak" in mn:
					var cloak_col := Color(0.08, 0.05, 0.08) if kind_ov in ["brute", "assassin"] else (Color(0.24, 0.15, 0.22) if is_boss else (Color(0.14, 0.24, 0.28) if is_ranged else Color(0.20, 0.20, 0.26)))
					mat.set_shader_parameter("base_color", cloak_col)
					mat.set_shader_parameter("shadow_tint", Color(0.10, 0.24, 0.34) if is_ranged else Color(0.45, 0.10, 0.14))
					mat.set_shader_parameter("rim_strength", 0.38)
					if mat.next_pass:
						var np := mat.next_pass.duplicate() as ShaderMaterial
						mat.next_pass = np
				elif "hair" in mn:
					var hair_col := Color(0.75, 0.22, 0.30) if is_boss else (Color(0.18, 0.34, 0.42) if is_ranged else Color(0.24, 0.26, 0.34))
					mat.set_shader_parameter("base_color", hair_col)
					mat.set_shader_parameter("shadow_tint", Color(0.14, 0.12, 0.18))
				elif "skin" in mn or "face" in mn:
					mat.set_shader_parameter("base_color", Color(0.86, 0.80, 0.78))
				mi.set_surface_override_material(s, mat)
	for ch in node.get_children():
		_recolor_rogue(ch, is_boss, is_ranged, kind_ov)

func clear_projectiles() -> void:
	for s in enemy_shurikens:
		var n: Node3D = s["node"]
		if is_instance_valid(n):
			n.queue_free()
	enemy_shurikens.clear()

func clear_orbs() -> void:
	for o in orbs:
		var n: Node3D = o["node"]
		if is_instance_valid(n):
			n.queue_free()
	orbs.clear()

func spawn_orb(pos: Vector3) -> void:
	if not world_root:
		return
	while orbs.size() >= MAX_ORBS:
		var old: Dictionary = orbs.pop_front()
		var old_n: Node3D = old["node"]
		if is_instance_valid(old_n):
			old_n.queue_free()
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.24; sm.height = 0.48; sm.radial_segments = 6; sm.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 1.0, 0.72)
	mat.emission_enabled = true
	mat.emission = Color(0.22, 0.96, 0.68)
	mat.emission_energy_multiplier = 2.2
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mat
	m.mesh = sm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var base_p := Vector3(pos.x, pos.y + 0.75, pos.z)
	m.position = base_p
	world_root.add_child(m)
	orbs.append({"node": m, "base_pos": base_p, "phase": randf() * TAU, "life": 35.0})

func _update_orbs(dt: float, player_pos: Vector3) -> void:
	var target: Vector3 = player_pos + Vector3(0.0, 0.75, 0.0)
	for i in range(orbs.size() - 1, -1, -1):
		var o: Dictionary = orbs[i]
		var n: MeshInstance3D = o["node"]
		if not is_instance_valid(n):
			orbs.remove_at(i)
			continue
		var life: float = float(o["life"]) - dt
		if life <= 0.0:
			n.queue_free()
			orbs.remove_at(i)
			continue
		o["life"] = life
		var phase: float = float(o["phase"]) + dt * 3.8
		o["phase"] = phase
		n.rotation.y += dt * 2.8
		n.rotation.x += dt * 1.1
		var base_p: Vector3 = o["base_pos"]
		var d: float = base_p.distance_to(target)
		if d <= 3.5:
			base_p = base_p.move_toward(target, maxf(7.5, (4.0 - d) * 4.5) * dt)
			o["base_pos"] = base_p
			d = base_p.distance_to(target)
		n.position = base_p + Vector3(0.0, sin(phase) * 0.14, 0.0)
		if d < 1.4:
			var collect_pos: Vector3 = n.position
			n.queue_free()
			orbs.remove_at(i)
			orb_collected.emit(collect_pos)

func update_enemies(dt: float, player_pos: Vector3) -> void:
	_update_shurikens(dt, player_pos)
	_update_orbs(dt, player_pos)
	var p_xz := Vector2(player_pos.x, player_pos.z)
	var spd_mult: float = float(get_wave_modifier().get("speed_mult", 1.0))
	var boss_aoe_active := false
	var boss_vuln_ring_active := false
	var boss_vuln_pos := Vector3.ZERO
	var boss_vuln_ft := 0.0
	var boss_p2_active := false
	var boss_p2_pos := Vector3.ZERO
	for e in enemies:
		var hc: Node3D = e["node"]
		if e["dead"]:
			e["state_t"] += dt
			if e["state_t"] > 0.65:
				hc.position.y -= dt * 1.4
			if e["state_t"] > 1.25:
				hc.visible = false
			continue

		if e["atk_cd"] > 0.0: e["atk_cd"] -= dt
		if e["special_cd"] > 0.0: e["special_cd"] -= dt
		if e["shuriken_cd"] > 0.0: e["shuriken_cd"] -= dt
		if e["is_boss"]:
			if float(e["broken_t"]) > 0.0:
				e["stance_flash_t"] = 0.0
				e["broken_t"] = maxf(0.0, float(e["broken_t"]) - dt)
				_refresh_boss_tag(e)
				if float(e["broken_t"]) <= 0.0:
					e["finisher_ready"] = false
					e["deep_broken"] = false
					e["state"] = "chase"
					e["stance_grace_t"] = BOSS_STANCE_GRACE_P2_DUR if bool(e.get("phase2", false)) else BOSS_STANCE_GRACE_DUR
					_refresh_boss_tag(e)
					boss_stance_recovered.emit(e["pos"])
			else:
				var prev_gt := float(e.get("stance_grace_t", 0.0))
				if prev_gt > 0.0:
					var new_gt := maxf(0.0, prev_gt - dt)
					e["stance_grace_t"] = new_gt
					if new_gt <= 0.0:
						e["stance_flash_t"] = BOSS_STANCE_VULN_FLASH_DUR
						boss_stance_vulnerable.emit(e["pos"])
					_refresh_boss_tag(e)
				elif float(e.get("stance_flash_t", 0.0)) > 0.0:
					e["stance_flash_t"] = maxf(0.0, float(e.get("stance_flash_t", 0.0)) - dt)
					_refresh_boss_tag(e)
				if float(e.get("stance_regen_delay", 0.0)) > 0.0:
					e["stance_regen_delay"] = maxf(0.0, float(e.get("stance_regen_delay", 0.0)) - dt)
				if e["state"] != "stagger" and float(e["stance"]) < float(e["max_stance"]):
					var regen_mult := BOSS_STANCE_REGEN_P2_MULT if (bool(e.get("phase2", false)) and float(e.get("stance_grace_t", 0.0)) <= 0.0 and float(e.get("stance_regen_delay", 0.0)) <= 0.0) else 1.0
					e["stance"] = minf(float(e["max_stance"]), float(e["stance"]) + BOSS_STANCE_REGEN_RATE * regen_mult * dt)
					_set_quad_bar(e.get("stance_bar"), float(e["stance"]) / maxf(1.0, float(e["max_stance"])))
				if float(e.get("stance_grace_t", 0.0)) <= 0.0 and float(e.get("stance_flash_t", 0.0)) <= 0.0:
					var smat_chk: Variant = e.get("stance_mat")
					if is_p2_stance_regen_active(e) or is_p2_stance_max_locked(e) or (smat_chk is StandardMaterial3D and not (smat_chk as StandardMaterial3D).albedo_color.is_equal_approx(Color(1.0, 0.82, 0.18))):
						_refresh_boss_tag(e)

		var pos: Vector3 = e["pos"]
		var exz := Vector2(pos.x, pos.z)
		var to_p := p_xz - exz
		var d_p := to_p.length()
		var move_dir := Vector2.ZERO
		var spd_norm := 0.0
		var p2 := bool(e["is_boss"]) and bool(e.get("phase2", false))
		if p2:
			boss_p2_active = true
			boss_p2_pos = pos

		if e["state"] == "stance_broken":
			e["vel"] = Vector3.ZERO
			e["hit_pending"] = false
		elif e["state"] == "stagger":
			e["state_t"] -= dt
			pos += e["vel"] * dt
			e["vel"] *= exp(-7.5 * dt)
			if e["state_t"] <= 0.0:
				e["state"] = "chase"
		elif e["state"] == "aoe_windup":
			boss_aoe_active = true
			e["state_t"] -= dt
			var dur := 0.90 if p2 else 0.85
			var prog := clampf(1.0 - e["state_t"] / dur, 0.15, 1.0)
			if boss_ring:
				if _boss_ring_mat:
					_boss_ring_mat.albedo_color = Color(1.0, 0.36, 0.08, 0.48) if p2 else Color(0.98, 0.16, 0.18, 0.35)
					_boss_ring_mat.emission_enabled = p2
					_boss_ring_mat.emission = Color(1.0, 0.34, 0.08)
				boss_ring.visible = true
				boss_ring.position = Vector3(pos.x, pos.y + 0.06, pos.z)
				var r_sc := prog * (1.22 if p2 else 1.0)
				boss_ring.scale = Vector3(r_sc, 1.0, r_sc)
			if e["hit_pending"] and e["state_t"] <= 0.10:
				e["hit_pending"] = false
				hc.trigger_action("Attack_3")
				hc.trigger_smoke_burst()
				if d_p < (3.95 if p2 else 3.35) and absf(pos.y - player_pos.y) < 2.6:
					_emit_player_hit(26.0 if p2 else 24.0, to_p.normalized() if d_p > 0.01 else e["facing"], e)
				if p2:
					_spawn_shuriken_fan(pos, e["facing"], [0.0, PI * 0.5, PI, PI * 1.5], e)
			if e["state_t"] <= 0.0:
				if boss_ring: boss_ring.visible = false
				e["state"] = "recover"
				e["state_t"] = 0.50 if p2 else 0.55
		elif e["state"] == "dash_charge":
			e["state_t"] -= dt
			if e["state_t"] > 0.35:
				e["facing"] = to_p.normalized() if d_p > 0.01 else e["facing"]
				if boss_ring:
					boss_ring.visible = true
					boss_ring.position = Vector3(pos.x, pos.y + 0.06, pos.z)
					boss_ring.scale = Vector3(0.55, 1.0, 0.55)
			else:
				if boss_ring: boss_ring.visible = false
				var step: Vector2 = (e["facing"] as Vector2) * 15.0 * spd_mult * dt
				if not city.is_blocked(pos.x + step.x, pos.z, 0.42, pos.y): pos.x += step.x
				if not city.is_blocked(pos.x, pos.z + step.y, 0.42, pos.y): pos.z += step.y
				spd_norm = 1.0
				if e["hit_pending"] and d_p < 2.2 and absf(pos.y - player_pos.y) < 2.4:
					e["hit_pending"] = false
					_emit_player_hit(18.0, e["facing"], e)
			if e["state_t"] <= 0.0:
				e["state"] = "recover"
				e["state_t"] = 0.45
		elif e["state"] == "kunai_windup":
			e["state_t"] -= dt
			e["facing"] = to_p.normalized() if d_p > 0.01 else e["facing"]
			var wind_dur := 0.40 if e["is_boss"] else 0.34
			if e["hit_pending"] and e["state_t"] > 0.08:
				var k_prog := clampf(1.0 - (float(e["state_t"]) - 0.08) / wind_dur, 0.0, 1.0)
				_update_kunai_telegraph(e, pos, player_pos, k_prog)
				if k_prog >= 0.72 and not bool(e.get("cue_played", false)):
					e["cue_played"] = true
					attack_telegraph_cue.emit(pos, bool(e["is_boss"]))
			if e["hit_pending"] and e["state_t"] <= 0.08:
				e["hit_pending"] = false
				_hide_kunai_telegraph(e)
				if e["is_boss"]:
					_spawn_boss_shurikens(pos, e["facing"], e)
				else:
					_spawn_enemy_projectile(pos, e["facing"], true, e)
			if e["state_t"] <= 0.0:
				_hide_kunai_telegraph(e)
				if is_instance_valid(e["tag"]):
					e["tag"].modulate = e["tag_col"]
				e["state"] = "recover"
				e["state_t"] = 0.35
		elif e["state"] == "windup":
			e["state_t"] -= dt
			if e["hit_pending"] and e["state_t"] <= 0.22:
				e["hit_pending"] = false
				if d_p < (2.5 if e["is_boss"] else (2.45 if e["kind"] == "brute" else 2.15)) and absf(pos.y - player_pos.y) < 2.2:
					var dmg := 14.0 if e["is_boss"] else (18.0 if e["kind"] == "brute" else (11.0 if e["kind"] == "assassin" else (5.0 if e["kind"] == "swarm" else 9.0)))
					_emit_player_hit(dmg, to_p.normalized() if d_p > 0.01 else e["facing"], e)
			if e["state_t"] <= 0.0:
				e["state"] = "recover"
				e["state_t"] = 0.40
		elif e["state"] == "recover":
			e["state_t"] -= dt
			if e["state_t"] <= 0.0:
				e["state"] = "chase"
		else:
			if d_p < (16.0 if e["kind"] == "swarm" else 24.0):
				e["state"] = "chase"
				if e["is_boss"] and d_p <= 6.2 and e["special_cd"] <= 0.0 and absf(pos.y - player_pos.y) < 2.5:
					e["facing"] = to_p.normalized() if d_p > 0.01 else e["facing"]
					e["pattern_i"] = (int(e["pattern_i"]) + 1) % 2
					e["special_cd"] = 4.6 if p2 else 6.0
					e["hit_pending"] = true
					if e["pattern_i"] == 0 or d_p <= 3.5:
						e["state"] = "aoe_windup"
						e["state_t"] = 0.90 if p2 else 0.85
						hc.trigger_action("Rasengan_Charge")
					else:
						e["state"] = "dash_charge"
						e["state_t"] = 0.80
						hc.trigger_action("Rasengan_Dash")
				elif e["is_boss"] and d_p >= 6.0 and d_p <= 16.5 and e["shuriken_cd"] <= 0.0:
					e["facing"] = to_p.normalized()
					e["shuriken_cd"] = 3.2 if p2 else 4.4
					e["state"] = "kunai_windup"
					e["state_t"] = 0.48
					e["hit_pending"] = true
					e["cue_played"] = false
					hc.trigger_action("Throw")
					_update_kunai_telegraph(e, pos, player_pos, 0.0)
				elif e["kind"] == "ranged":
					if d_p >= 4.5 and d_p <= 15.0 and e["shuriken_cd"] <= 0.0 and absf(pos.y - player_pos.y) < 3.5:
						e["facing"] = to_p.normalized()
						e["shuriken_cd"] = 2.6
						e["state"] = "kunai_windup"
						e["state_t"] = 0.42
						e["hit_pending"] = true
						e["cue_played"] = false
						hc.trigger_action("Throw")
						_update_kunai_telegraph(e, pos, player_pos, 0.0)
						if is_instance_valid(e["tag"]):
							e["tag"].modulate = Color(1.0, 0.78, 0.25)
					elif d_p < 6.0:
						move_dir = -to_p.normalized() if d_p > 0.01 else -e["facing"]
						var step := move_dir * 4.0 * spd_mult * dt
						if not city.is_blocked(pos.x + step.x, pos.z, 0.42, pos.y): pos.x += step.x
						if not city.is_blocked(pos.x, pos.z + step.y, 0.42, pos.y): pos.z += step.y
						e["facing"] = -move_dir
						spd_norm = 0.48
					elif d_p > 12.0:
						move_dir = to_p.normalized()
						var step := move_dir * 4.9 * spd_mult * dt
						if not city.is_blocked(pos.x + step.x, pos.z, 0.42, pos.y): pos.x += step.x
						if not city.is_blocked(pos.x, pos.z + step.y, 0.42, pos.y): pos.z += step.y
						e["facing"] = move_dir
						spd_norm = 0.62
					else:
						e["facing"] = to_p.normalized() if d_p > 0.01 else e["facing"]
				elif e["kind"] == "assassin" and d_p >= 6.0 and d_p <= 15.0 and e["special_cd"] <= 0.0 and absf(pos.y - player_pos.y) < 3.0:
					e["special_cd"] = 5.0
					hc.trigger_smoke_burst()
					var back_dir := (exz - p_xz).normalized()
					pos.x = player_pos.x + back_dir.x * 1.7
					pos.z = player_pos.z + back_dir.y * 1.7
					pos.y = city.get_floor_height(pos.x, pos.z, player_pos.y)
					e["facing"] = -back_dir
					e["atk_cd"] = minf(float(e["atk_cd"]), 0.35)
					hc.trigger_smoke_burst()
					hc.trigger_action("Attack_1")
				elif d_p > 1.75:
					move_dir = to_p.normalized()
					var nav: NavigationAgent3D = e.get("nav")
					if nav and is_instance_valid(nav):
						nav.target_position = player_pos
						var nxt := nav.get_next_path_position()
						var nd := Vector2(nxt.x - pos.x, nxt.z - pos.z)
						if nd.length() > 0.5:
							move_dir = nd.normalized()
					# Navigation steering: probe ahead, veer around buildings
					if city.is_blocked(pos.x + move_dir.x * 2.2, pos.z + move_dir.y * 2.2, 0.42, pos.y):
						for ang in [0.9, -0.9, 1.7, -1.7]:
							var cand := move_dir.rotated(ang)
							if not city.is_blocked(pos.x + cand.x * 2.2, pos.z + cand.y * 2.2, 0.42, pos.y):
								move_dir = cand
								break
					var chase_spd := ((6.6 if p2 else 5.8) if e["is_boss"] else (3.6 if e["kind"] == "brute" else (6.2 if e["kind"] == "assassin" else 4.9))) * spd_mult
					var step := move_dir * chase_spd * dt
					if not city.is_blocked(pos.x + step.x, pos.z, 0.42, pos.y):
						pos.x += step.x
					if not city.is_blocked(pos.x, pos.z + step.y, 0.42, pos.y):
						pos.z += step.y
					e["facing"] = move_dir
					spd_norm = 0.62
				elif e["atk_cd"] <= 0.0 and absf(pos.y - player_pos.y) < 2.5:
					e["facing"] = to_p.normalized() if d_p > 0.01 else e["facing"]
					e["state"] = "windup"
					e["state_t"] = 0.42
					e["hit_pending"] = true
					e["atk_cd"] = (1.00 if p2 else 1.25) if e["is_boss"] else 1.55
					hc.trigger_action("Attack_2" if e["is_boss"] else "Attack_1")
			else:
				e["state"] = "patrol"
				e["patrol_ang"] += dt * 0.55
				var target_p: Vector2 = e["home"] + Vector2(cos(e["patrol_ang"]), sin(e["patrol_ang"])) * 4.5
				var tp_v := target_p - exz
				if tp_v.length() > 0.4:
					move_dir = tp_v.normalized()
					var step := move_dir * 2.0 * spd_mult * dt
					if not city.is_blocked(pos.x + step.x, pos.z, 0.42, pos.y):
						pos.x += step.x
					if not city.is_blocked(pos.x, pos.z + step.y, 0.42, pos.y):
						pos.z += step.y
					e["facing"] = move_dir
					spd_norm = 0.28

		var fy := city.get_floor_height(pos.x, pos.z, pos.y)
		pos.y = lerpf(pos.y, fy, 1.0 - exp(-12.0 * dt))
		e["pos"] = pos
		hc.position = pos
		var sq_t: float = float(e.get("squash_t", 0.0))
		if sq_t > 0.0:
			e["squash_t"] = sq_t - dt
			var base_sc: float = float(e.get("base_scale", 1.0))
			if float(e["squash_t"]) <= 0.0:
				hc.scale = Vector3(base_sc, base_sc, base_sc)
			else:
				var sq_u: float = clampf(sq_t / 0.16, 0.0, 1.0)
				var sq_y: float = 1.0 - 0.30 * sin(sq_u * PI)
				hc.scale = Vector3(base_sc / sqrt(sq_y), base_sc * sq_y, base_sc / sqrt(sq_y))
		if e["kind"] == "swarm":
			hc.moving = spd_norm > 0.05
			hc.rotation.y = atan2(-e["facing"].x, -e["facing"].y)
		else:
			hc.update_hero(dt, e["facing"], spd_norm, true, 0.0, city.is_in_water(pos.x, pos.z), false, false)
		if e["is_boss"] and float(e.get("broken_t", 0.0)) <= 0.0 and float(e.get("stance_grace_t", 0.0)) <= 0.0 and float(e.get("stance_flash_t", 0.0)) > 0.0 and not (e["state"] in ["aoe_windup", "dash_charge"]):
			boss_vuln_ring_active = true
			boss_vuln_pos = pos
			boss_vuln_ft = float(e.get("stance_flash_t", 0.0))
	if not boss_aoe_active and boss_ring:
		if boss_vuln_ring_active:
			var v_pulse := 0.5 + 0.5 * sin(boss_vuln_ft * 26.0)
			if _boss_ring_mat:
				_boss_ring_mat.albedo_color = Color(1.0, 0.94, 0.36, lerpf(0.28, 0.56, v_pulse))
				_boss_ring_mat.emission_enabled = true
				_boss_ring_mat.emission = Color(1.0, 0.92, 0.30)
			boss_ring.visible = true
			boss_ring.position = Vector3(boss_vuln_pos.x, boss_vuln_pos.y + 0.06, boss_vuln_pos.z)
			var vr_sc := lerpf(0.72, 0.90, v_pulse)
			boss_ring.scale = Vector3(vr_sc, 1.0, vr_sc)
		else:
			boss_ring.visible = false
	_sync_boss_aura(boss_p2_active, boss_p2_pos, dt)

func _boss_shuriken_angles(e: Dictionary) -> Array:
	return [-0.44, -0.22, 0.0, 0.22, 0.44] if bool(e.get("phase2", false)) else [-0.22, 0.0, 0.22]

func _alloc_telegraph_slot() -> int:
	for i in _kunai_telegraphs.size():
		if not bool(_kunai_telegraphs[i]["in_use"]):
			_kunai_telegraphs[i]["in_use"] = true
			return i
	if not _kunai_telegraph_mesh:
		_kunai_telegraph_mesh = BoxMesh.new()
		_kunai_telegraph_mesh.size = Vector3.ONE
	var mi := MeshInstance3D.new()
	mi.mesh = _kunai_telegraph_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mi.material_override = mat
	mi.visible = false
	world_root.add_child(mi)
	var idx := _kunai_telegraphs.size()
	_kunai_telegraphs.append({"node": mi, "mat": mat, "in_use": true})
	return idx

func _update_kunai_telegraph(e: Dictionary, origin: Vector3, target: Vector3, prog: float) -> void:
	if not world_root:
		return
	var is_boss := bool(e.get("is_boss", false))
	var angles: Array = _boss_shuriken_angles(e) if is_boss else [0.0]
	var slots: Array = e.get("telegraph_slots", [])
	while slots.size() > angles.size():
		var extra_idx: int = int(slots.pop_back())
		if extra_idx >= 0 and extra_idx < _kunai_telegraphs.size():
			_kunai_telegraphs[extra_idx]["in_use"] = false
			var emi: MeshInstance3D = _kunai_telegraphs[extra_idx]["node"]
			if is_instance_valid(emi):
				emi.visible = false
	while slots.size() < angles.size():
		slots.append(_alloc_telegraph_slot())
	e["telegraph_slots"] = slots
	e["telegraph_idx"] = int(slots[slots.size() / 2]) if not slots.is_empty() else -1
	var p0 := origin + Vector3(0.0, 1.08, 0.0)
	var p1 := target + Vector3(0.0, 1.05, 0.0)
	var delta := p1 - p0
	var raw_len := delta.length()
	var base_dir := delta / raw_len if raw_len > 0.001 else Vector3(e["facing"].x, 0.0, e["facing"].y).normalized()
	if base_dir.length_squared() < 0.001:
		base_dir = Vector3(0.0, 0.0, 1.0)
	var base_dir2 := Vector2(base_dir.x, base_dir.z).normalized()
	if base_dir2.length_squared() < 0.001:
		base_dir2 = e["facing"]
	var dist := clampf(raw_len, 0.5, 16.5 if is_boss else 16.0)
	var p := clampf(prog, 0.0, 1.0)
	var w := lerpf(0.05 if is_boss else 0.045, 0.09 if is_boss else 0.08, p)
	var col := (Color(1.0, 0.34, 0.16) if is_boss else Color(1.0, 0.48, 0.14)).lerp(Color(1.0, 0.90, 0.34), p)
	col.a = lerpf(0.35 if is_boss else 0.32, 0.90 if is_boss else 0.88, p)
	var e_mult := lerpf(1.6 if is_boss else 1.4, 4.6 if is_boss else 4.2, p)
	for i in angles.size():
		var idx: int = int(slots[i])
		var slot: Dictionary = _kunai_telegraphs[idx]
		slot["in_use"] = true
		var mi: MeshInstance3D = slot["node"]
		var mat: StandardMaterial3D = slot["mat"]
		var dir := base_dir
		if is_boss:
			var r2 := base_dir2.rotated(float(angles[i]))
			dir = Vector3(r2.x, 0.0, r2.y).normalized()
		mat.albedo_color = col
		mat.emission = col
		mat.emission_energy_multiplier = e_mult
		var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
		mi.basis = Basis.looking_at(dir, up)
		mi.scale = Vector3(w, w, dist)
		mi.position = p0 + dir * (dist * 0.5)
		mi.visible = true

func _hide_kunai_telegraph(e: Dictionary) -> void:
	for raw_idx in e.get("telegraph_slots", []):
		var idx: int = int(raw_idx)
		if idx >= 0 and idx < _kunai_telegraphs.size():
			var slot: Dictionary = _kunai_telegraphs[idx]
			slot["in_use"] = false
			var mi: MeshInstance3D = slot["node"]
			if is_instance_valid(mi):
				mi.visible = false
	var single_idx: int = int(e.get("telegraph_idx", -1))
	if single_idx >= 0 and single_idx < _kunai_telegraphs.size():
		var s_slot: Dictionary = _kunai_telegraphs[single_idx]
		s_slot["in_use"] = false
		var smi: MeshInstance3D = s_slot["node"]
		if is_instance_valid(smi):
			smi.visible = false
	e["telegraph_slots"] = []
	e["telegraph_idx"] = -1
	e["cue_played"] = false

func _hide_all_kunai_telegraphs() -> void:
	for slot in _kunai_telegraphs:
		slot["in_use"] = false
		var mi: MeshInstance3D = slot["node"]
		if is_instance_valid(mi):
			mi.visible = false
	for e in enemies:
		e["telegraph_slots"] = []
		e["telegraph_idx"] = -1
		e["cue_played"] = false

func _emit_player_hit(dmg: float, kdir: Vector2, attacker: Dictionary = {}) -> void:
	last_hit_attacker = attacker
	_last_hit_parried = false
	player_hit.emit(dmg, kdir)
	last_hit_attacker = {}

func handle_parry(player_pos: Vector3) -> void:
	_last_hit_parried = true
	apply_aoe_hit(player_pos, 3.2, 10.0, 6.0, false, 38.0, true)
	if not last_hit_attacker.is_empty() and not last_hit_attacker.get("dead", true):
		var ep: Vector3 = last_hit_attacker["pos"]
		if ep.distance_to(player_pos) > 3.2:
			var d2 := Vector2(ep.x - player_pos.x, ep.z - player_pos.z)
			_damage_enemy(last_hit_attacker, 12.0, d2.normalized() if d2.length() > 0.05 else Vector2(0.0, -1.0), 4.5, false, 38.0, true)
	last_hit_attacker = {}
	if not _in_shuriken_hit:
		var parry_pt := player_pos + Vector3(0.0, 0.9, 0.0)
		var chained := deflect_nearby_projectiles(parry_pt, 1.4)
		if chained > 0:
			projectile_deflected.emit(parry_pt, chained)

func _attach_projectile_trail(parent: MeshInstance3D, col: Color, offset: Vector3, rot: Vector3) -> void:
	var trail := MeshInstance3D.new()
	trail.name = "Trail"
	var tm := CapsuleMesh.new()
	tm.radius = 0.032; tm.height = 0.85; tm.radial_segments = 6; tm.rings = 1
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(col.r, col.g, col.b, 0.72)
	tmat.emission_enabled = true; tmat.emission = col; tmat.emission_energy_multiplier = 2.4
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.material = tmat
	trail.mesh = tm
	trail.position = offset
	trail.rotation = rot
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(trail)

func _spawn_enemy_projectile(origin: Vector3, dir2: Vector2, is_kunai: bool, owner_e: Dictionary = {}) -> void:
	if not world_root:
		return
	while enemy_shurikens.size() >= MAX_ENEMY_PROJECTILES:
		var old: Dictionary = enemy_shurikens.pop_front()
		var old_n: Node3D = old["node"]
		if is_instance_valid(old_n):
			old_n.queue_free()
	var d := dir2.normalized() if dir2.length_squared() > 0.001 else Vector2(0.0, 1.0)
	var m := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	var yaw := atan2(-d.x, -d.y)
	if is_kunai:
		var pm := PrismMesh.new()
		pm.size = Vector3(0.09, 0.42, 0.045)
		mat.albedo_color = Color(1.0, 0.48, 0.16)
		mat.emission_enabled = true; mat.emission = Color(1.0, 0.36, 0.10); mat.emission_energy_multiplier = 2.0
		pm.material = mat
		m.mesh = pm
		m.rotation = Vector3(-PI * 0.5, yaw, 0.0)
		_attach_projectile_trail(m, Color(1.0, 0.56, 0.18), Vector3(0.0, -0.52, 0.0), Vector3.ZERO)
	else:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.20; cm.bottom_radius = 0.20; cm.height = 0.03; cm.radial_segments = 6
		mat.albedo_color = Color(0.98, 0.22, 0.26)
		mat.emission_enabled = true; mat.emission = Color(1.0, 0.18, 0.20); mat.emission_energy_multiplier = 1.6
		cm.material = mat
		m.mesh = cm
		m.rotation = Vector3(0.0, yaw, 0.0)
		_attach_projectile_trail(m, Color(1.0, 0.26, 0.32), Vector3(0.0, 0.0, 0.52), Vector3(PI * 0.5, 0.0, 0.0))
	m.position = origin + Vector3(d.x * 0.6, 1.1, d.y * 0.6)
	world_root.add_child(m)
	enemy_shurikens.append({
		"node": m, "mat": mat, "dir": d, "life": 1.5 if is_kunai else 1.4,
		"speed": 16.0 if is_kunai else 18.0, "dmg": 10.0 if is_kunai else 11.0,
		"is_kunai": is_kunai, "owner": owner_e, "deflected": false,
	})

func _spawn_shuriken_fan(origin: Vector3, dir2: Vector2, angles: Array, owner_e: Dictionary = {}) -> void:
	for ang_off in angles:
		_spawn_enemy_projectile(origin, dir2.rotated(float(ang_off)), false, owner_e)

func _spawn_boss_shurikens(origin: Vector3, dir2: Vector2, owner_e: Dictionary = {}) -> void:
	_spawn_shuriken_fan(origin, dir2, _boss_shuriken_angles(owner_e), owner_e)

func _apply_deflect(s: Dictionary, n: MeshInstance3D) -> void:
	var rev := -(s["dir"] as Vector2).normalized()
	if rev.length_squared() < 0.001:
		rev = Vector2(0.0, -1.0)
	s["dir"] = rev
	s["deflected"] = true
	s["speed"] = float(s.get("speed", 18.0)) * 1.45
	s["life"] = 1.4
	s["dmg"] = maxf(float(s.get("dmg", 11.0)) * 1.8, 18.0)
	s["stance_dmg"] = 24.0
	var yaw := atan2(-rev.x, -rev.y)
	n.rotation = Vector3(-PI * 0.5, yaw, 0.0) if bool(s.get("is_kunai", false)) else Vector3(0.0, yaw, 0.0)
	var mat: StandardMaterial3D = s.get("mat")
	if mat:
		mat.albedo_color = Color(1.0, 0.92, 0.30)
		mat.emission = Color(1.0, 0.85, 0.20)
		mat.emission_energy_multiplier = 3.6

func deflect_nearby_projectiles(origin: Vector3, radius: float = 1.4, primary: Dictionary = {}) -> int:
	var count := 0
	for other in enemy_shurikens:
		if other == primary or bool(other.get("deflected", false)):
			continue
		var on: MeshInstance3D = other.get("node")
		if is_instance_valid(on) and on.position.distance_to(origin) <= radius:
			_apply_deflect(other, on)
			count += 1
	return count

func _deflect_projectile(s: Dictionary, n: MeshInstance3D, chain_radius: float = 1.4) -> int:
	_apply_deflect(s, n)
	var count := 1
	if chain_radius > 0.0:
		count += deflect_nearby_projectiles(n.position, chain_radius, s)
	projectile_deflected.emit(n.position, count)
	return count

func _update_shurikens(dt: float, player_pos: Vector3) -> void:
	for i in range(enemy_shurikens.size() - 1, -1, -1):
		var s: Dictionary = enemy_shurikens[i]
		var n: MeshInstance3D = s["node"]
		if not is_instance_valid(n):
			enemy_shurikens.remove_at(i)
			continue
		var d: Vector2 = s["dir"]
		s["life"] -= dt
		n.position += Vector3(d.x, 0.0, d.y) * float(s.get("speed", 18.0)) * dt
		if s.get("is_kunai", false):
			n.rotate_object_local(Vector3.UP, dt * 16.0)
		else:
			n.rotate_object_local(Vector3.FORWARD, dt * 14.0)
		if bool(s.get("deflected", false)):
			var hit_e := check_projectile_hit(n.position, 0.95, float(s.get("dmg", 18.0)), float(s.get("stance_dmg", 24.0)), true)
			if hit_e or s["life"] <= 0.0 or city.is_blocked(n.position.x, n.position.z, 0.15, n.position.y):
				n.queue_free(); enemy_shurikens.remove_at(i)
		else:
			var hit_p := Vector2(n.position.x - player_pos.x, n.position.z - player_pos.z).length() < 0.85 and absf(n.position.y - (player_pos.y + 0.9)) < 1.2
			if hit_p:
				_in_shuriken_hit = true
				_emit_player_hit(float(s.get("dmg", 11.0)), d, s.get("owner", {}))
				_in_shuriken_hit = false
				if _last_hit_parried:
					_last_hit_parried = false
					_deflect_projectile(s, n)
				else:
					n.queue_free(); enemy_shurikens.remove_at(i)
			elif s["life"] <= 0.0 or city.is_blocked(n.position.x, n.position.z, 0.15, n.position.y):
				n.queue_free(); enemy_shurikens.remove_at(i)

func _enemy_title(is_boss: bool, landmark: String, idx: int, kind: String = "melee") -> String:
	var prefix := "Boss" if lang_code == "en" else "Thủ Lĩnh"
	var mob := ("Akatsuki Brute" if kind == "brute" else ("Akatsuki Assassin" if kind == "assassin" else ("Ranged Ninja" if kind == "ranged" else "Rogue Ninja"))) if lang_code == "en" else ("Hộ Pháp Akatsuki" if kind == "brute" else ("Sát Thủ Akatsuki" if kind == "assassin" else ("Ninja Tầm Xa" if kind == "ranged" else "Ninja Lưu Vong")))
	return ("%s %s" % [prefix, landmark]) if is_boss else ("%s #%d" % [mob, idx + 1])

func _set_quad_bar(bar: Variant, ratio: float) -> void:
	if bar is MeshInstance3D and is_instance_valid(bar):
		var r := clampf(ratio, 0.0, 1.0)
		(bar as MeshInstance3D).scale.x = maxf(0.001, r)
		(bar as MeshInstance3D).position.x = -(1.0 - r) * 0.445

static func is_p2_stance_regen_active(e: Dictionary) -> bool:
	return bool(e.get("is_boss", false)) and not bool(e.get("dead", false)) and bool(e.get("phase2", false)) and float(e.get("broken_t", 0.0)) <= 0.0 and float(e.get("stance_grace_t", 0.0)) <= 0.0 and float(e.get("stance_regen_delay", 0.0)) <= 0.0 and float(e.get("stance", 0.0)) < float(e.get("max_stance", BOSS_MAX_STANCE)) and str(e.get("state", "")) != "stagger"

static func is_p2_stance_max_locked(e: Dictionary) -> bool:
	return bool(e.get("is_boss", false)) and not bool(e.get("dead", false)) and bool(e.get("phase2", false)) and float(e.get("broken_t", 0.0)) <= 0.0 and float(e.get("stance_grace_t", 0.0)) <= 0.0 and float(e.get("stance_flash_t", 0.0)) <= 0.0 and float(e.get("stance_regen_delay", 0.0)) >= BOSS_STANCE_MAX_LOCK_THRESHOLD and float(e.get("stance", 0.0)) < float(e.get("max_stance", BOSS_MAX_STANCE))

static func compute_grace_bar_color(grace_t: float, flash_t: float = 0.0) -> Color:
	const SILVER := Color(0.75, 0.80, 0.88)
	const GOLD := Color(1.0, 0.82, 0.18)
	const BRIGHT_GOLD := Color(1.0, 0.96, 0.45)
	if flash_t > 0.0:
		return GOLD.lerp(BRIGHT_GOLD, clampf(flash_t / BOSS_STANCE_VULN_FLASH_DUR, 0.0, 1.0))
	if grace_t > 0.0:
		if grace_t <= BOSS_STANCE_GRACE_CUE_WIN:
			var ramp := clampf(1.0 - (grace_t / BOSS_STANCE_GRACE_CUE_WIN), 0.0, 1.0)
			var pulse := 0.5 + 0.5 * sin((BOSS_STANCE_GRACE_CUE_WIN - grace_t) * 28.0)
			var w := clampf(lerpf(ramp * 0.45, 1.0, pulse * (0.45 + 0.55 * ramp)), 0.0, 1.0)
			return SILVER.lerp(BRIGHT_GOLD, w)
		return SILVER
	return GOLD

func _refresh_boss_tag(e: Dictionary) -> void:
	if not is_instance_valid(e.get("tag")):
		return
	var tag: Label3D = e["tag"]
	var bt := float(e.get("broken_t", 0.0))
	var gt := float(e.get("stance_grace_t", 0.0))
	var ft := float(e.get("stance_flash_t", 0.0))
	var in_grace: bool = bool(e["is_boss"]) and bt <= 0.0 and gt > 0.0
	var regen_active: bool = is_p2_stance_regen_active(e)
	var max_locked: bool = is_p2_stance_max_locked(e)
	var smat: Variant = e.get("stance_mat")
	if smat is StandardMaterial3D:
		var bar_col := Color(1.0, 0.82, 0.18)
		if bool(e["is_boss"]) and bt > 0.0 and bool(e.get("deep_broken", false)):
			bar_col = BOSS_STANCE_MAX_LOCK_COLOR
		elif bool(e["is_boss"]) and bt <= 0.0:
			if gt > 0.0 or ft > 0.0:
				bar_col = compute_grace_bar_color(gt, ft)
			elif max_locked:
				bar_col = BOSS_STANCE_MAX_LOCK_COLOR
			elif regen_active:
				var regen_pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.008)
				bar_col = Color(1.0, 0.66, 0.12).lerp(Color(1.0, 0.76, 0.20), regen_pulse)
		(smat as StandardMaterial3D).albedo_color = bar_col
	var sbar: Variant = e.get("stance_bar")
	if sbar is MeshInstance3D and is_instance_valid(sbar):
		var pulse_y := (1.0 + 0.55 * clampf(ft / BOSS_STANCE_VULN_FLASH_DUR, 0.0, 1.0)) if (bool(e["is_boss"]) and bt <= 0.0 and ft > 0.0) else 1.0
		(sbar as MeshInstance3D).scale.y = pulse_y
	if e["is_boss"] and bt > 0.0:
		var is_deep := bool(e.get("deep_broken", false))
		var lbl := (("DEEP BREAK %.1fs" if is_deep else "STANCE BROKEN %.1fs") if lang_code == "en" else ("PHÁ SÂU %.1fs" if is_deep else "PHÁ THẾ %.1fs")) % bt
		tag.text = "%s [%s]" % [e["boss_title"], lbl]
		tag.modulate = BOSS_STANCE_MAX_LOCK_COLOR if is_deep else Color(1.0, 0.88, 0.24)
	elif in_grace:
		var grace_lbl := "GRACE" if lang_code == "en" else "MIỄN NHIỄM"
		if bool(e.get("phase2", false)):
			var p2_lbl := "PHASE 2" if lang_code == "en" else "PHA 2"
			tag.text = "%s [%s · %s]" % [e["boss_title"], p2_lbl, grace_lbl]
			tag.modulate = Color(1.0, 0.42, 0.22)
		else:
			tag.text = "%s [%s]" % [e["boss_title"], grace_lbl]
			var cue_w := clampf(1.0 - (gt / BOSS_STANCE_GRACE_CUE_WIN), 0.0, 1.0) if gt <= BOSS_STANCE_GRACE_CUE_WIN else 0.0
			tag.modulate = Color(0.82, 0.88, 0.96).lerp(Color(1.0, 0.94, 0.45), cue_w)
	elif bool(e["is_boss"]) and ft > 0.0:
		var vuln_lbl := "VULNERABLE!" if lang_code == "en" else "MỞ THẾ!"
		if bool(e.get("phase2", false)):
			var p2_lbl := "PHASE 2" if lang_code == "en" else "PHA 2"
			tag.text = "%s [%s · %s]" % [e["boss_title"], p2_lbl, vuln_lbl]
		else:
			tag.text = "%s [%s]" % [e["boss_title"], vuln_lbl]
		tag.modulate = Color(1.0, 0.96, 0.45)
	elif e["is_boss"] and bool(e.get("phase2", false)):
		var p2_lbl := "PHASE 2" if lang_code == "en" else "PHA 2"
		if max_locked:
			var lock_lbl := "MAX LOCK" if lang_code == "en" else "KHÓA TỐI ĐA"
			tag.text = "%s [%s · %s]" % [e["boss_title"], p2_lbl, lock_lbl]
			tag.modulate = Color(0.68, 0.92, 1.0)
		elif regen_active:
			var regen_lbl := "REGEN" if lang_code == "en" else "HỒI THẾ"
			tag.text = "%s [%s · %s]" % [e["boss_title"], p2_lbl, regen_lbl]
			tag.modulate = Color(1.0, 0.78, 0.26)
		else:
			tag.text = "%s [%s]" % [e["boss_title"], p2_lbl]
			tag.modulate = Color(1.0, 0.42, 0.22)
	else:
		tag.text = e["boss_title"]
		tag.modulate = e.get("tag_col", Color.WHITE)

func set_language(code: String) -> void:
	lang_code = "en" if code == "en" else "vi"
	for e in enemies:
		var title := _enemy_title(e["is_boss"], e["landmark"], e["idx"], e.get("kind", "melee"))
		e["boss_title"] = title
		_refresh_boss_tag(e)

func get_active_boss_info(player_pos: Vector3) -> Dictionary:
	for e in enemies:
		if not e["dead"] and e["is_boss"]:
			if player_pos.distance_to(e["pos"]) <= 30.0:
				var p2_regen_active: bool = is_p2_stance_regen_active(e)
				return {
					"name": "%s (Lv.%d)" % [e["boss_title"], wave_level],
					"hp": e["hp"], "max_hp": e["max_hp"],
					"stance": e.get("stance", 0.0), "max_stance": e.get("max_stance", BOSS_MAX_STANCE),
					"broken_t": e.get("broken_t", 0.0),
					"deep_broken": bool(e.get("deep_broken", false)),
					"stance_grace_t": float(e.get("stance_grace_t", 0.0)),
					"stance_flash_t": float(e.get("stance_flash_t", 0.0)),
					"stance_regen_delay": float(e.get("stance_regen_delay", 0.0)),
					"stance_regen_active": p2_regen_active,
					"phase2": bool(e.get("phase2", false)),
				}
	return {}

func apply_melee_hit(origin: Vector3, facing: Vector2, radius: float, damage: float, knockback: float, heavy: bool, stance_dmg: float = -1.0) -> int:
	var hits := 0
	var f2 := facing.normalized() if facing.length_squared() > 0.001 else Vector2(0.0, -1.0)
	for e in enemies:
		if e["dead"]:
			continue
		var dvec: Vector3 = e["pos"] - origin
		if absf(dvec.y) > 2.4:
			continue
		var d2 := Vector2(dvec.x, dvec.z)
		var dist := d2.length()
		if dist <= radius and (dist < 1.1 or d2.normalized().dot(f2) > -0.15):
			_damage_enemy(e, damage, d2.normalized() if dist > 0.05 else f2, knockback, heavy, stance_dmg)
			hits += 1
	return hits

func apply_aoe_hit(center: Vector3, radius: float, damage: float, knockback: float, heavy: bool, stance_dmg: float = -1.0, parry_ext: bool = false) -> int:
	var hits := 0
	for e in enemies:
		if e["dead"]:
			continue
		var dvec: Vector3 = e["pos"] - center
		if absf(dvec.y) > 3.2:
			continue
		var d2 := Vector2(dvec.x, dvec.z)
		var dist := d2.length()
		if dist <= radius:
			_damage_enemy(e, damage, d2.normalized() if dist > 0.05 else Vector2(0.0, -1.0), knockback, heavy, stance_dmg, parry_ext)
			hits += 1
	return hits

func check_projectile_hit(pos: Vector3, radius: float, damage: float, stance_dmg: float = 8.0, parry_ext: bool = false) -> bool:
	for e in enemies:
		if e["dead"]:
			continue
		var ep: Vector3 = e["pos"] + Vector3(0.0, 0.95, 0.0)
		if pos.distance_to(ep) <= radius:
			var d2 := Vector2(ep.x - pos.x, ep.z - pos.z)
			_damage_enemy(e, damage, d2.normalized() if d2.length() > 0.05 else Vector2(0.0, -1.0), 4.5, false, stance_dmg, parry_ext)
			return true
	return false

func _extend_p2_parry_stance_delay(e: Dictionary) -> bool:
	if not bool(e.get("is_boss", false)) or bool(e.get("dead", false)) or not bool(e.get("phase2", false)):
		return false
	if float(e.get("broken_t", 0.0)) > 0.0 or float(e.get("stance_grace_t", 0.0)) > 0.0:
		return false
	var cur := float(e.get("stance_regen_delay", 0.0))
	var next := minf(BOSS_STANCE_REGEN_DELAY_MAX, cur + BOSS_STANCE_REGEN_PARRY_EXT)
	if next <= cur:
		return false
	e["stance_regen_delay"] = next
	boss_stance_locked.emit(e["pos"])
	return true

func _damage_enemy(e: Dictionary, dmg: float, dir2: Vector2, knock: float, heavy: bool, stance_dmg: float = -1.0, parry_ext: bool = false) -> void:
	var was_broken := bool(e["is_boss"]) and float(e.get("broken_t", 0.0)) > 0.0
	var is_finisher := was_broken and heavy and bool(e.get("finisher_ready", false))
	var is_deep_finisher := is_finisher and bool(e.get("deep_broken", false))
	var fin_mult := DEEP_BREAK_FINISHER_MULT if is_deep_finisher else STANCE_FINISHER_MULT
	var final_dmg := dmg * fin_mult if is_finisher else dmg
	e["hp"] = maxf(0.0, e["hp"] - final_dmg)
	_set_quad_bar(e["hp_bar"], e["hp"] / e["max_hp"])
	e["vel"] = Vector3.ZERO if was_broken else Vector3(dir2.x * knock, 0.0, dir2.y * knock) * (0.35 if e.get("kind", "") == "brute" else 1.0)
	e["hit_pending"] = false
	var regen_interrupted := is_p2_stance_regen_active(e)
	var was_max_locked := is_p2_stance_max_locked(e)
	if e["is_boss"]:
		e["stance_regen_delay"] = maxf(float(e.get("stance_regen_delay", 0.0)), BOSS_STANCE_REGEN_DELAY)
	_hide_kunai_telegraph(e)

	var hc: Node3D = e["node"]
	e["squash_t"] = 0.16 if heavy else 0.11
	hc.trigger_smoke_burst()
	if is_finisher:
		e["finisher_ready"] = false
		stance_finisher_landed.emit(e["pos"], final_dmg, is_deep_finisher)
	enemy_damaged.emit(e["pos"], final_dmg, heavy or is_finisher)

	if e["hp"] <= 0.0:
		e["dead"] = true
		e["phase2"] = false
		e["state"] = "dead"
		e["state_t"] = 0.0
		e["broken_t"] = 0.0
		e["finisher_ready"] = false
		e["deep_broken"] = false
		e["stance_grace_t"] = 0.0
		e["stance_flash_t"] = 0.0
		e["stance_regen_delay"] = 0.0
		e["broken_t"] = 0.0
		e["finisher_ready"] = false
		e["deep_broken"] = false
		e["hp_root"].visible = false
		if e["is_boss"]:
			_sync_boss_aura(false)
			if boss_ring:
				boss_ring.visible = false
		_refresh_boss_tag(e)
		hc.trigger_action("Knockdown")
		defeated_count += 1
		last_defeated_kind = str(e.get("kind", ""))
		spawn_orb(e["pos"])
		enemy_defeated.emit(defeated_count, total_enemies, e["pos"], e["is_boss"])
		return

	if e["is_boss"] and DisplayServer.get_name() != "headless" and not bool(e.get("summoned106", false)) and e["hp"] < e["max_hp"] * 0.66:
		e["summoned106"] = true
		for si in 6:
			var sang := TAU * float(si) / 6.0
			_spawn_swarm(Vector2(e["pos"].x + cos(sang) * 6.0, e["pos"].z + sin(sang) * 6.0), 950 + si)
		total_enemies = enemies.size()
	if e["is_boss"] and not bool(e.get("enraged106", false)) and e["hp"] < e["max_hp"] * 0.33:
		e["enraged106"] = true
		e["special_cd"] = 0.3
		e["shuriken_cd"] = 0.4
		boss_phase2_entered.emit(e["pos"], e["boss_title"])
	if e["is_boss"] and not bool(e.get("phase2", false)) and e["hp"] < e["max_hp"] * 0.5:
		e["phase2"] = true
		e["special_cd"] = minf(float(e["special_cd"]), 0.6)
		e["shuriken_cd"] = minf(float(e["shuriken_cd"]), 0.8)
		_refresh_boss_tag(e)
		_sync_boss_aura(true, e["pos"], 0.0)
		hc.trigger_action("Rasengan_Charge")
		boss_phase2_entered.emit(e["pos"], e["boss_title"])

	if e["is_boss"] and not was_broken and float(e.get("stance_grace_t", 0.0)) <= 0.0:
		var s_dmg := (stance_dmg if stance_dmg >= 0.0 else (30.0 if heavy else 10.0)) + (BOSS_STANCE_REGEN_INTERRUPT_CHIP if regen_interrupted else 0.0)
		e["stance"] = maxf(0.0, float(e["stance"]) - s_dmg)
		_set_quad_bar(e.get("stance_bar"), float(e["stance"]) / maxf(1.0, float(e["max_stance"])))
		if regen_interrupted:
			boss_regen_interrupted.emit(e["pos"])
		if float(e["stance"]) <= 0.0:
			var break_dur := BOSS_STANCE_BROKEN_DUR + (BOSS_DEEP_BREAK_BONUS if was_max_locked else 0.0)
			e["broken_t"] = break_dur
			e["stance_regen_delay"] = 0.0
			e["finisher_ready"] = true
			e["deep_broken"] = was_max_locked
			e["state"] = "stance_broken"
			e["state_t"] = break_dur
			e["vel"] = Vector3.ZERO
			if boss_ring:
				boss_ring.visible = false
			_refresh_boss_tag(e)
			hc.trigger_action("Knockdown")
			boss_stance_broken.emit(e["pos"], e["boss_title"])
			if was_max_locked:
				boss_deep_break.emit(e["pos"])
			return
	if parry_ext:
		_extend_p2_parry_stance_delay(e)

	if was_broken:
		e["state"] = "stance_broken"
		hc.trigger_action("Hit_Stagger")
	else:
		e["state"] = "stagger"
		e["state_t"] = 0.55 if heavy else 0.34
		_refresh_boss_tag(e)
		hc.trigger_action("Knockdown" if heavy else "Hit_Stagger")

func get_nearest_enemy_pos(from: Vector3, max_range: float = 24.0) -> Variant:
	var best_d := max_range * max_range
	var best_pos: Variant = null
	for e in enemies:
		if e["dead"]:
			continue
		var d2: float = from.distance_squared_to(e["pos"])
		if d2 < best_d:
			best_d = d2
			best_pos = e["pos"]
	return best_pos

func get_lock_target(from: Vector3, max_range: float, prefer_dir: Vector2) -> Dictionary:
	var best_score := 1e9
	var best_e: Dictionary = {}
	var pdir := prefer_dir.normalized() if prefer_dir.length_squared() > 0.001 else Vector2(0.0, -1.0)
	for e in enemies:
		if e["dead"]:
			continue
		var ep: Vector3 = e["pos"]
		if absf(ep.y - from.y) > 6.5:
			continue
		var d2 := Vector2(ep.x - from.x, ep.z - from.z)
		var dist := d2.length()
		if dist > max_range:
			continue
		var align := 0.0 if dist < 0.2 else (1.0 - clampf(d2.normalized().dot(pdir), -1.0, 1.0))
		var score := dist + align * 4.5
		if score < best_score:
			best_score = score
			best_e = e
	if best_e.is_empty():
		return {}
	var tp: Vector3 = best_e["pos"]
	var v2 := Vector2(tp.x - from.x, tp.z - from.z)
	return {"pos": tp, "dir2": v2.normalized() if v2.length() > 0.05 else pdir, "dist": v2.length()}

func update_lock_indicator(from: Vector3, prefer_dir: Vector2, max_range: float = 16.0) -> void:
	if not lock_ring:
		return
	var tgt := get_lock_target(from, max_range, prefer_dir)
	if tgt.is_empty():
		lock_ring.visible = false
	else:
		var tp: Vector3 = tgt["pos"]
		lock_ring.visible = true
		lock_ring.position = Vector3(tp.x, tp.y + 0.08, tp.z)
		lock_ring.rotation.y += 0.06

func get_alive_positions_xz() -> Array[Vector2]:
	var pts: Array[Vector2] = []
	for e in enemies:
		if not e["dead"]:
			pts.append(Vector2(e["pos"].x, e["pos"].z))
	return pts

func get_minimap_markers() -> Array[Dictionary]:
	var markers: Array[Dictionary] = []
	for e in enemies:
		if not e["dead"]:
			markers.append({
				"pos": Vector2(e["pos"].x, e["pos"].z),
				"y": float(e["pos"].y),
				"is_boss": bool(e.get("is_boss", false)),
				"phase2": bool(e.get("phase2", false)),
				"title": str(e.get("boss_title", "")),
			})
	return markers
