extends Node
## Updraft pads. Extracted from main.gd; m = main scene node, state lives there.

var m: Node

func _init(main_node: Node) -> void:
	m = main_node

func _reset_updraft_glide() -> void:
	m.updraft_glide_t = 0.0
	m.updraft_wind_dash_active = false
	m.updraft_wind_dash_used = false
func _build_updraft_pads() -> void:
	_clear_updraft_pads()
	if not m.city:
		return
	var candidates: Array[Vector2] = []
	if m.missions:
		for sc in m.missions.scrolls:
			if bool(sc.get("rooftop", false)):
				var sp: Vector3 = sc["pos"]
				candidates.append(m.city.find_clear_ground(Vector2(sp.x, sp.z), 4.5, 22.0))
	candidates.append(m.city.find_clear_ground(m.city.spawn_xz + Vector2(12.0, -10.0), 3.0, 20.0))
	candidates.append(m.city.find_clear_ground(m.city.spawn_xz + Vector2(-18.0, 14.0), 3.0, 20.0))
	if m.missions:
		for lm in m.missions.landmark_goals:
			var lp: Vector3 = lm["pos"]
			candidates.append(m.city.find_clear_ground(Vector2(lp.x, lp.z), 5.0, 24.0))
	m._updraft_mesh = TorusMesh.new()
	m._updraft_mesh.inner_radius = 1.05
	m._updraft_mesh.outer_radius = 1.55
	m._updraft_mesh.rings = 24
	m._updraft_mesh.ring_segments = 12
	m._updraft_mat = StandardMaterial3D.new()
	m._updraft_mat.albedo_color = Color(0.22, 0.92, 1.0)
	m._updraft_mat.emission_enabled = true
	m._updraft_mat.emission = Color(0.18, 0.88, 1.0)
	m._updraft_mat.emission_energy_multiplier = 2.4
	m._updraft_mat.roughness = 0.2
	m._updraft_mat.metallic = 0.3
	for c_xz in candidates:
		if m._updraft_pads.size() >= 4:
			break
		var too_close = false
		for pad in m._updraft_pads:
			var p: Vector3 = pad["pos"]
			if Vector2(p.x, p.z).distance_to(c_xz) < 16.0:
				too_close = true
				break
		if too_close:
			continue
		var fy = m.city.get_floor_height(c_xz.x, c_xz.y, 0.3)
		var pos = Vector3(c_xz.x, fy + 0.14, c_xz.y)
		var mi = MeshInstance3D.new()
		mi.mesh = m._updraft_mesh
		mi.material_override = m._updraft_mat
		mi.position = pos
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var ring2 = MeshInstance3D.new()
		ring2.mesh = m._updraft_mesh
		ring2.material_override = m._updraft_mat
		ring2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring2.position = Vector3(0.0, 0.08, 0.0)
		ring2.scale = Vector3(0.92, 0.92, 0.92)
		mi.add_child(ring2)
		m._updraft_pads.append({"pos": pos, "node": mi, "ring2": ring2, "cd": 0.0, "phase": float(m._updraft_pads.size()) * 0.25})
	_sync_updraft_minimap()
func _update_updraft_pads(dt: float, check_trigger: bool = true) -> bool:
	var triggered = false
	for pad in m._updraft_pads:
		pad["cd"] = maxf(0.0, float(pad["cd"]) - dt)
		var phase = wrapf(float(pad.get("phase", 0.0)) + dt * 1.15, 0.0, 1.0)
		pad["phase"] = phase
		var nd: Variant = pad.get("node")
		if is_instance_valid(nd):
			var mi = nd as MeshInstance3D
			mi.rotation.y = wrapf(mi.rotation.y + dt * 1.8, -PI, PI)
			var r2_v: Variant = pad.get("ring2")
			if is_instance_valid(r2_v):
				var r2 = r2_v as MeshInstance3D
				r2.position.y = lerpf(0.08, 1.35, phase)
				var s2 = lerpf(0.92, 0.42, phase)
				r2.scale = Vector3(s2, s2, s2)
				r2.rotation.y = -mi.rotation.y * 1.4
		if check_trigger and not triggered and float(pad["cd"]) <= 0.0:
			var p: Vector3 = pad["pos"]
			var d_xz = Vector2(m.char_pos.x - p.x, m.char_pos.z - p.z).length()
			if d_xz <= m.UPDRAFT_RADIUS and absf(m.char_pos.y - p.y) <= m.UPDRAFT_HEIGHT_TOL:
				pad["cd"] = m.UPDRAFT_COOLDOWN
				m.char_vy = maxf(m.char_vy, m.UPDRAFT_LAUNCH_VY)
				m.is_grounded = false
				m.is_climbing = false
				m.air_jumps = 1
				m.updraft_glide_t = 1.6
				m.updraft_wind_dash_active = false
				m.updraft_wind_dash_used = false
				if m.hero:
					m.hero.trigger_jump()
				if m.vfx:
					m.vfx.spawn_shockwave(p + Vector3(0.0, 0.15, 0.0), Color(0.25, 0.95, 1.0), 4.2, 0.45)
					var lbl = "WIND UPDRAFT!" if m.lang_code == "en" else "LUỒNG PHONG ĐỘN!"
					m.vfx.spawn_damage_num(m.char_pos + Vector3(0.0, 1.4, 0.0), lbl, Color(0.35, 0.95, 1.0), 1.05)
				if m.sfx:
					m.sfx.play("jump", 0.06, -5.0, 1.35)
				if m.missions:
					m.missions.clear_waypoint_if_near(p, 2.5)
				triggered = true
	return triggered
func _clear_updraft_pads() -> void:
	for pad in m._updraft_pads:
		var nd: Variant = pad.get("node")
		if is_instance_valid(nd):
			(nd as Node).queue_free()
	m._updraft_pads.clear()
	m._updraft_mesh = null
	m._updraft_mat = null
func _sync_updraft_minimap() -> void:
	if not m.missions:
		return
	var pts: Array[Vector3] = []
	for pad in m._updraft_pads:
		pts.append(pad["pos"] as Vector3)
	m.missions.set_updraft_positions(pts)
