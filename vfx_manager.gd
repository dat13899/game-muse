extends Node
## Lightweight combat VFX: Taijutsu slash arcs, Rasengan shockwaves, water ripples, and floating damage numbers.

var fx_items: Array = []   # { "node": Node3D, "life": float, "max_life": float, "type": String, "vel": Vector3, "end_scale": float, "spin": float }

func spawn_slash(origin: Vector3, facing: Vector2, step_idx: int) -> void:
	var m := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.95; tm.outer_radius = 1.22; tm.rings = 16; tm.ring_segments = 6
	var mat := StandardMaterial3D.new()
	var col := Color(1.0, 0.72, 0.22, 0.85) if step_idx != 2 else Color(1.0, 0.38, 0.16, 0.92)
	mat.albedo_color = col
	mat.emission_enabled = true; mat.emission = col; mat.emission_energy_multiplier = 2.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.material = mat
	m.mesh = tm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var yaw := atan2(-facing.x, -facing.y)
	m.position = origin + Vector3(facing.x * 0.65, 1.05, facing.y * 0.65)
	var tilt := -0.35 if step_idx == 0 else (0.35 if step_idx == 1 else 0.0)
	m.rotation = Vector3(tilt, yaw, 0.25 if step_idx == 0 else (-0.25 if step_idx == 1 else 0.0))
	m.scale = Vector3(0.75, 0.32, 0.85)
	get_parent().add_child(m)
	fx_items.append({
		"node": m, "mat": mat, "life": 0.20, "max_life": 0.20,
		"type": "slash", "vel": Vector3(facing.x * 1.8, 0.0, facing.y * 1.8),
		"end_scale": 1.35, "spin": 10.0 if step_idx != 1 else -10.0
	})

func spawn_shockwave(pos: Vector3, col: Color, end_scale: float = 3.4, dur: float = 0.42) -> void:
	var m := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.82; tm.outer_radius = 1.02; tm.rings = 24; tm.ring_segments = 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.85)
	mat.emission_enabled = true; mat.emission = col; mat.emission_energy_multiplier = 2.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.material = mat
	m.mesh = tm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(pos.x, pos.y + 0.10, pos.z)
	m.scale = Vector3(0.3, 0.3, 0.3)
	get_parent().add_child(m)
	fx_items.append({
		"node": m, "mat": mat, "life": dur, "max_life": dur,
		"type": "ring", "vel": Vector3.ZERO, "end_scale": end_scale, "spin": 0.0
	})

func spawn_damage_num(pos: Vector3, text_str: String, col: Color, scale_mult: float = 1.0) -> void:
	var lbl := Label3D.new()
	lbl.text = text_str
	lbl.font_size = int(34 * scale_mult)
	lbl.pixel_size = 0.015
	lbl.modulate = col
	lbl.outline_modulate = Color(0.08, 0.05, 0.10)
	lbl.outline_size = 8
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = pos + Vector3(randf_range(-0.35, 0.35), 1.65, randf_range(-0.25, 0.25))
	get_parent().add_child(lbl)
	fx_items.append({
		"node": lbl, "mat": null, "life": 0.72, "max_life": 0.72,
		"type": "text", "vel": Vector3(0.0, 1.85, 0.0), "end_scale": 1.0, "spin": 0.0
	})

func _process(delta: float) -> void:
	for i in range(fx_items.size() - 1, -1, -1):
		var it: Dictionary = fx_items[i]
		var n: Node3D = it["node"]
		it["life"] -= delta
		if it["life"] <= 0.0:
			n.queue_free()
			fx_items.remove_at(i)
			continue
		var u: float = 1.0 - (float(it["life"]) / float(it["max_life"]))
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
