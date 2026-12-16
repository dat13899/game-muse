extends Node
## Lightweight combat VFX: pooled Taijutsu slash arcs, Rasengan shockwaves, and floating damage numbers.

const MAX_POOL := 24

var fx_items: Array = []   # { "node": Node3D, "mat": StandardMaterial3D, "life": float, "max_life": float, "type": String, "vel": Vector3, "end_scale": float, "spin": float }
var damage_numbers_enabled: bool = true
var _mesh_pool: Array[MeshInstance3D] = []
var _label_pool: Array[Label3D] = []
var _burst_pool: Array[GPUParticles3D] = []
var _slash_mesh: TorusMesh
var _ring_mesh: TorusMesh
var _base_fx_mat: StandardMaterial3D

func _exit_tree() -> void:
	cleanup()

func cleanup() -> void:
	for it in fx_items:
		var n: Node3D = it.get("node")
		if is_instance_valid(n):
			n.queue_free()
	fx_items.clear()
	for m in _mesh_pool:
		if is_instance_valid(m):
			m.queue_free()
	_mesh_pool.clear()
	for lbl in _label_pool:
		if is_instance_valid(lbl):
			lbl.queue_free()
	_label_pool.clear()
	for b in _burst_pool:
		if is_instance_valid(b):
			b.queue_free()
	_burst_pool.clear()
	_slash_mesh = null
	_ring_mesh = null
	_base_fx_mat = null

func _ensure_shared_resources() -> void:
	if _slash_mesh == null:
		_slash_mesh = TorusMesh.new()
		_slash_mesh.inner_radius = 0.95; _slash_mesh.outer_radius = 1.22; _slash_mesh.rings = 16; _slash_mesh.ring_segments = 6
	if _ring_mesh == null:
		_ring_mesh = TorusMesh.new()
		_ring_mesh.inner_radius = 0.82; _ring_mesh.outer_radius = 1.02; _ring_mesh.rings = 24; _ring_mesh.ring_segments = 6
	if _base_fx_mat == null:
		_base_fx_mat = StandardMaterial3D.new()
		_base_fx_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_base_fx_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func _acquire_fx_mesh() -> MeshInstance3D:
	_ensure_shared_resources()
	while not _mesh_pool.is_empty():
		var pooled: MeshInstance3D = _mesh_pool.pop_back()
		if is_instance_valid(pooled):
			pooled.visible = true
			return pooled
	var m := MeshInstance3D.new()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override = _base_fx_mat.duplicate() as StandardMaterial3D
	get_parent().add_child(m)
	return m

func _acquire_label() -> Label3D:
	while not _label_pool.is_empty():
		var pooled: Label3D = _label_pool.pop_back()
		if is_instance_valid(pooled):
			pooled.visible = true
			return pooled
	var lbl := Label3D.new()
	lbl.pixel_size = 0.015
	lbl.outline_size = 8
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	get_parent().add_child(lbl)
	return lbl

func _recycle_node(n: Node3D, fx_type: String) -> void:
	if not is_instance_valid(n):
		return
	if fx_type == "text" and _label_pool.size() < MAX_POOL:
		n.visible = false
		_label_pool.append(n as Label3D)
	elif fx_type == "burst" and _burst_pool.size() < MAX_POOL:
		(n as GPUParticles3D).emitting = false
		n.visible = false
		_burst_pool.append(n as GPUParticles3D)
	elif fx_type != "text" and _mesh_pool.size() < MAX_POOL:
		n.visible = false
		_mesh_pool.append(n as MeshInstance3D)
	else:
		n.queue_free()

func spawn_slash(origin: Vector3, facing: Vector2, step_idx: int) -> void:
	if not get_parent():
		return
	var m := _acquire_fx_mesh()
	m.mesh = _slash_mesh
	var mat := m.material_override as StandardMaterial3D
	var col := Color(1.0, 0.72, 0.22, 0.85) if step_idx != 2 else Color(1.0, 0.38, 0.16, 0.92)
	mat.albedo_color = col
	mat.emission_enabled = true; mat.emission = col; mat.emission_energy_multiplier = 3.0
	var yaw := atan2(-facing.x, -facing.y)
	m.position = origin + Vector3(facing.x * 0.65, 1.05, facing.y * 0.65)
	var tilt := -0.35 if step_idx == 0 else (0.35 if step_idx == 1 else 0.0)
	m.rotation = Vector3(tilt, yaw, 0.25 if step_idx == 0 else (-0.25 if step_idx == 1 else 0.0))
	m.scale = Vector3(0.75, 0.32, 0.85)
	fx_items.append({
		"node": m, "mat": mat, "life": 0.20, "max_life": 0.20,
		"type": "slash", "vel": Vector3(facing.x * 1.8, 0.0, facing.y * 1.8),
		"end_scale": 1.35, "spin": 10.0 if step_idx != 1 else -10.0
	})

func spawn_shockwave(pos: Vector3, col: Color, end_scale: float = 3.4, dur: float = 0.42) -> void:
	if not get_parent():
		return
	var m := _acquire_fx_mesh()
	m.mesh = _ring_mesh
	var mat := m.material_override as StandardMaterial3D
	mat.albedo_color = Color(col.r, col.g, col.b, 0.85)
	mat.emission_enabled = true; mat.emission = col; mat.emission_energy_multiplier = 2.2
	m.position = Vector3(pos.x, pos.y + 0.10, pos.z)
	m.rotation = Vector3.ZERO
	m.scale = Vector3(0.3, 0.3, 0.3)
	fx_items.append({
		"node": m, "mat": mat, "life": dur, "max_life": dur,
		"type": "ring", "vel": Vector3.ZERO, "end_scale": end_scale, "spin": 0.0
	})

func spawn_hiraishin_flash(from_pos: Vector3, to_pos: Vector3) -> void:
	if not get_parent():
		return
	spawn_shockwave(from_pos, Color(1.0, 0.84, 0.22), 2.4, 0.32)
	spawn_shockwave(from_pos + Vector3(0.0, 0.75, 0.0), Color(1.0, 0.96, 0.62), 1.6, 0.22)
	spawn_shockwave(to_pos, Color(1.0, 0.88, 0.28), 3.2, 0.38)
	spawn_shockwave(to_pos + Vector3(0.0, 0.85, 0.0), Color(1.0, 0.98, 0.70), 2.1, 0.26)
	spawn_damage_num(to_pos + Vector3(0.0, 0.25, 0.0), "HIRAISHIN!", Color(1.0, 0.92, 0.36), 1.05)

func spawn_burst(pos: Vector3, col: Color, count: int = 18, speed: float = 4.0, life: float = 0.45, size: float = 0.06, gravity: float = -6.0, dir: Vector3 = Vector3.UP, spread: float = 180.0) -> void:
	if not get_parent():
		return
	var p: GPUParticles3D = null
	while not _burst_pool.is_empty():
		var pooled: GPUParticles3D = _burst_pool.pop_back()
		if is_instance_valid(pooled):
			p = pooled
			break
	if p == null:
		p = GPUParticles3D.new()
		p.one_shot = true
		p.explosiveness = 0.92
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.process_material = ParticleProcessMaterial.new()
		var sm := SphereMesh.new()
		sm.radial_segments = 6; sm.rings = 3
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.emission_enabled = true
		sm.material = mat
		p.draw_pass_1 = sm
		get_parent().add_child(p)
	var pm := p.process_material as ParticleProcessMaterial
	pm.direction = dir
	pm.spread = spread
	pm.initial_velocity_min = speed * 0.45
	pm.initial_velocity_max = speed
	pm.gravity = Vector3(0.0, gravity, 0.0)
	pm.scale_min = 0.6; pm.scale_max = 1.3
	pm.color = col
	var sm2 := p.draw_pass_1 as SphereMesh
	sm2.radius = size; sm2.height = size * 1.7
	var mat2 := sm2.material as StandardMaterial3D
	mat2.albedo_color = col
	mat2.emission = Color(col.r, col.g, col.b)
	mat2.emission_energy_multiplier = 2.4
	p.amount = count
	p.lifetime = life
	p.position = pos
	p.visible = true
	p.restart()
	fx_items.append({"node": p, "mat": null, "life": life + 0.05, "max_life": life + 0.05, "type": "burst", "vel": Vector3.ZERO, "end_scale": 1.0, "spin": 0.0})

func set_damage_numbers_enabled(on: bool) -> void:
	damage_numbers_enabled = on

func spawn_damage_num(pos: Vector3, text_str: String, col: Color, scale_mult: float = 1.0) -> void:
	if not damage_numbers_enabled or not get_parent():
		return
	var lbl := _acquire_label()
	lbl.text = text_str
	lbl.font_size = int(34 * scale_mult)
	lbl.modulate = col
	lbl.outline_modulate = Color(0.08, 0.05, 0.10, 1.0)
	lbl.position = pos + Vector3(randf_range(-0.35, 0.35), 1.65, randf_range(-0.25, 0.25))
	fx_items.append({
		"node": lbl, "mat": null, "life": 0.72, "max_life": 0.72,
		"type": "text", "vel": Vector3(randf_range(-1.1, 1.1), 3.1, randf_range(-0.7, 0.7)), "end_scale": 1.0, "spin": 0.0
	})

func _process(delta: float) -> void:
	for i in range(fx_items.size() - 1, -1, -1):
		var it: Dictionary = fx_items[i]
		var n: Node3D = it["node"]
		if not is_instance_valid(n):
			fx_items.remove_at(i)
			continue
		it["life"] -= delta
		if it["life"] <= 0.0:
			_recycle_node(n, str(it["type"]))
			fx_items.remove_at(i)
			continue
		var u: float = 1.0 - (float(it["life"]) / float(it["max_life"]))
		if it["type"] == "text":
			it["vel"] = (it["vel"] as Vector3) + Vector3(0.0, -6.5, 0.0) * delta
		n.position += (it["vel"] as Vector3) * delta
		if it["type"] == "ring":
			var sc: float = lerpf(0.35, float(it["end_scale"]), u)
			n.scale = Vector3(sc, 1.0, sc)
			var mat: StandardMaterial3D = it["mat"]
			mat.albedo_color.a = (1.0 - u) * 0.85
		elif it["type"] == "slash":
			n.rotate_y(float(it["spin"]) * delta)
			var sc: float = lerpf(0.85, float(it["end_scale"]), u)
			n.scale = Vector3(sc, 0.35, sc)
			var mat: StandardMaterial3D = it["mat"]
			mat.albedo_color.a = (1.0 - u) * 0.88
		elif it["type"] == "text":
			var lbl := n as Label3D
			lbl.modulate.a = 1.0 - maxf(0.0, (u - 0.35) / 0.65)
			lbl.outline_modulate.a = lbl.modulate.a
