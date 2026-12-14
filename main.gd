extends Node3D
## Millbrook hero v12 playable — sculpted 3D masses (Blender GLB), grass
## tufts, warm long shadows, tilt-shift. WASD/arrows to wander, ladder at
## x=-3.6 climbs between the mid and bottom tiers. Same scene exports to Web.

var rng := RandomNumberGenerator.new()
var player: Sprite3D
var player_pos := Vector3(-4.05, 5.2, 1.35)
var cam: Camera3D
var cam_target := Vector3(-4.05, 5.2, 1.35)
var walk_phase := 0.0
var touch_vec := Vector2.ZERO
var touch_id := -1
var touch_origin := Vector2.ZERO
var autotest := false
var test_t := 0.0
var test_log: Array = []

const LADDER_X := -3.6
const LADDER_Z_TOP := 1.9
const LADDER_Z_BOT := 4.4

func _ready() -> void:
	rng.seed = 20261214
	_build_environment()
	_load_glb()
	_build_grass()
	_build_shadow_pools()
	_build_fall_sheets()
	_build_mist()
	_build_character()
	_build_overlay()
	_build_hud()
	autotest = OS.get_environment("HERO_AUTOTEST") == "1"
	if not autotest:
		_capture()

func _read_bytes(res_path: String) -> PackedByteArray:
	for cand in [res_path, res_path + ".dat"]:
		if FileAccess.file_exists(cand):
			return FileAccess.get_file_as_bytes(cand)
	push_error("missing asset: " + res_path)
	return PackedByteArray()

func _load_image(res_path: String) -> Image:
	var img := Image.new()
	var err := img.load_png_from_buffer(_read_bytes(res_path))
	if err != OK:
		push_error("image load failed %s: %s" % [res_path, err])
	img.srgb_to_linear()
	img.generate_mipmaps()
	return img

func _load_glb() -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_buffer(_read_bytes("res://models/hero12.glb"),
		"res://models/", state)
	if err != OK:
		push_error("hero12.glb load failed: %s" % err)
		return
	add_child(doc.generate_scene(state))

func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.65, 0.5)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.52, 0.66, 0.78)
	env.ambient_light_energy = 0.36
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.00
	env.adjustment_saturation = 0.96
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.85, 0.88, 0.78)
	env.fog_depth_begin = 48.0
	env.fog_depth_end = 100.0
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-18, -62, 0)  # low warm sun, long shadows
	sun.light_color = Color(1.0, 0.90, 0.74)
	sun.light_energy = 0.92
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.84
	sun.shadow_blur = 6.0
	sun.light_angular_distance = 3.5
	sun.directional_shadow_max_distance = 80.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-38, 55, 0)
	fill.light_color = Color(0.72, 0.84, 0.96)
	fill.light_energy = 0.16
	add_child(fill)

	cam = Camera3D.new()
	cam.fov = 33.0
	cam.position = cam_target + Vector3(0, 14.5, 23.5)
	add_child(cam)
	cam.look_at(cam_target + Vector3(0, 0.6, -2.0), Vector3.UP)
	cam.current = true

func _build_grass() -> void:
	var img := _load_image("res://textures_v12/tuft_blades.png")
	var mat := ShaderMaterial.new()
	mat.shader = load("res://grass_tuft.gdshader")
	mat.set_shader_parameter("albedo_tex", ImageTexture.create_from_image(img))
	var quad := _cross_quad_mesh(mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	var path_mid := [Vector2(-6.6, -11), Vector2(-6.2, -7.5), Vector2(-5.4, -4),
		Vector2(-4.4, -0.5), Vector2(-3.6, 3)]
	var path_bot := [Vector2(-3.6, 3), Vector2(-3.4, 6), Vector2(-4.0, 9.5), Vector2(-3.7, 14)]
	var spots: Array = []
	var guard := 0
	while spots.size() < 17000 and guard < 400000:
		guard += 1
		var zone := rng.randf()
		var p: Vector3
		var path: Array
		if zone < 0.48:
			p = Vector3(rng.randf_range(-16.6, 6.9), 5.24, rng.randf_range(-10.7, 2.6))
			path = path_mid
		elif zone < 0.88:
			p = Vector3(rng.randf_range(-16.6, 6.9), 0.04, rng.randf_range(3.6, 14.2))
			path = path_bot
		elif zone < 0.94:
			p = Vector3(rng.randf_range(14.6, 17.5), 5.24, rng.randf_range(-9.5, 2.4))
			path = []
		else:
			p = Vector3(rng.randf_range(-16, 6.5), 10.44, rng.randf_range(-17, -11.8))
			path = []
		var ok := true
		for i in path.size() - 1:
			var a: Vector2 = path[i]
			var b: Vector2 = path[i + 1]
			var pa := Vector2(p.x, p.z) - a
			var ba := b - a
			var t := clampf(pa.dot(ba) / ba.length_squared(), 0.0, 1.0)
			if (pa - ba * t).length() < 1.30:
				ok = false
				break
		var clump := 0.5 + 0.5 * sin(p.x * 0.85 + p.z * 1.15) * sin(p.x * 0.5 - p.z * 0.75 + 2.1)
		var clump2 := 0.5 + 0.5 * sin(p.x * 2.3 - p.z * 1.7 + 4.0) * sin(p.x * 1.1 + p.z * 2.6)
		# sparse near cliff lips so the grass edge reads irregular, not a straight line
		var lip := 1.0
		if absf(p.z - 2.6) < 0.9 or absf(p.z + 10.7) < 0.9:
			lip = 0.35 + 0.65 * clump2
		if ok and rng.randf() < (0.18 + clump * 0.62 + clump2 * 0.45) * lip:
			spots.append(p)
	mm.instance_count = spots.size()
	for i in spots.size():
		var p: Vector3 = spots[i]
		# bigger tufts in foreground, smaller far away
		var depth_t := clampf((p.z + 11.0) / 25.0, 0.0, 1.0)
		var s := rng.randf_range(0.20, 0.62) * lerpf(0.55, 1.30, depth_t)
		var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(
			Vector3(s, s * rng.randf_range(0.75, 1.2), s))
		mm.set_instance_transform(i, Transform3D(basis, p))
		# sun/shade pools: low-freq patch noise -> olive shade to warm yellow-green
		var patch := 0.5 + 0.5 * sin(p.x * 0.42 + p.z * 0.55) * sin(p.x * 0.23 - p.z * 0.38 + 1.7)
		var patch2 := 0.5 + 0.5 * sin(p.x * 0.16 - p.z * 0.21 + 5.2)
		var t := clampf(patch * 0.55 + patch2 * 0.45 + rng.randf() * 0.4 - 0.12, 0.0, 1.0)
		# shade = blue-green, sun = pale warm yellow-green (reference meadow)
		mm.set_instance_color(i, Color(lerpf(0.62, 1.18, t),
			lerpf(0.78, 1.12, t), lerpf(0.58, 0.66, t)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _cross_quad_mesh(mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	for yaw in [0.0, PI / 2.0]:
		var dir := Vector3(sin(yaw), 0, cos(yaw)) * 0.31
		var a := -dir
		var b := dir
		var c := dir + Vector3(0, 0.55, 0)
		var d := -dir + Vector3(0, 0.55, 0)
		st.set_uv(Vector2(0, 1)); st.add_vertex(a)
		st.set_uv(Vector2(1, 1)); st.add_vertex(b)
		st.set_uv(Vector2(1, 0)); st.add_vertex(c)
		st.set_uv(Vector2(0, 1)); st.add_vertex(a)
		st.set_uv(Vector2(1, 0)); st.add_vertex(c)
		st.set_uv(Vector2(0, 0)); st.add_vertex(d)
	return st.commit()

func _build_mist() -> void:
	# soft spray billboards at both fall feet
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.38))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256; tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	for spec in [[Vector3(10.65, 1.15, 0.9), 0.030], [Vector3(8.6, 0.8, 0.6), 0.022],
			[Vector3(12.7, 0.85, 0.7), 0.024], [Vector3(10.55, 6.1, -9.6), 0.020]]:
		var spr := Sprite3D.new()
		spr.texture = tex
		spr.pixel_size = spec[1]
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.shaded = false
		spr.modulate = Color(0.94, 0.98, 1.0, 0.36)
		spr.position = spec[0]
		add_child(spr)

func _build_shadow_pools() -> void:
	# soft blue-green tree-shadow pools dappled on the grass, offset
	# away from the low sun, like the reference painting
	var grad := Gradient.new()
	grad.set_color(0, Color(0.20, 0.34, 0.36, 0.20))
	grad.set_color(1, Color(0.16, 0.30, 0.34, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256; tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = false
	# (x, y, z, radius) under main trees/bushes, shifted +x/+z from trunks
	var pools = [
		[-13.6, 5.30, -5.2, 3.4], [-10.6, 5.30, -7.4, 3.6], [-14.8, 5.30, -0.9, 3.2],
		[-11.4, 5.30, -3.4, 3.0], [-8.4, 5.30, -7.0, 3.0], [-8.0, 5.30, -0.3, 2.4],
		[-15.0, 10.50, -12.4, 3.4], [-10.8, 10.50, -13.4, 3.2],
		[-14.2, 0.10, 7.6, 3.6], [-10.5, 0.10, 10.6, 3.2], [-15.6, 0.10, 12.4, 3.4],
		[3.2, 5.30, -6.4, 2.8], [4.6, 0.10, 6.8, 3.0], [-6.2, 0.10, 12.8, 2.8],
		[15.9, 5.30, -4.2, 2.4], [-2.2, 5.30, -8.8, 2.6]]
	for spec in pools:
		for k in 3:
			var mi := MeshInstance3D.new()
			var q := QuadMesh.new()
			var r: float = spec[3] * rng.randf_range(0.55, 1.0)
			q.size = Vector2(r * 2.0, r * 1.35)
			q.orientation = PlaneMesh.FACE_Y
			mi.mesh = q
			mi.material_override = mat
			mi.position = Vector3(spec[0] + rng.randf_range(-1.1, 1.1),
				spec[1] + 0.012 * k, spec[2] + rng.randf_range(-0.8, 0.8))
			mi.rotation.y = rng.randf_range(0, TAU)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)

func _build_fall_sheets() -> void:
	# curved flowing sheets just in front of the GLB falls, shader-scrolled
	var img := _load_image("res://textures_v12/waterfall.png")
	var tex := ImageTexture.create_from_image(img)
	# cx, width, y_top, y_bot, z_face, speed, opacity
	for spec in [[10.65, 7.3, 5.45, 0.12, -0.42, 0.55, 0.94],
			[10.65, 5.6, 5.45, 0.16, -0.10, 0.72, 0.55],
			[10.55, 4.1, 10.5, 5.24, -10.32, 0.48, 0.94],
			[10.55, 3.1, 10.5, 5.28, -10.05, 0.64, 0.5]]:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://waterfall_flow.gdshader")
		mat.set_shader_parameter("fall_tex", tex)
		mat.set_shader_parameter("speed", spec[5])
		mat.set_shader_parameter("opacity", spec[6])
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mat)
		var cols := 22
		var rows := 18
		var grid: Array = []
		for j in rows + 1:
			var v := float(j) / rows
			var y: float = lerpf(spec[2], spec[3], v)
			var z: float = spec[4] - 0.62 * pow(1.0 - v, 2.0) \
				+ 0.48 * sin(v * PI) + 0.22 * pow(v, 3.0)
			var row: Array = []
			for i in cols + 1:
				var t := float(i) / cols * 2.0 - 1.0
				var x: float = spec[0] + t * spec[1] / 2.0 \
					* (1.0 - 0.05 * sin(v * 7.0 + t * 2.0)) + 0.10 * sin(v * 5.3)
				var zz: float = z + 0.42 * (1.0 - t * t) + 0.04 * sin(t * 7.0 + v * 5.0)
				row.append(Vector3(x, y, zz))
			grid.append(row)
		for j in rows:
			for i in cols:
				var a: Vector3 = grid[j][i]
				var b: Vector3 = grid[j][i + 1]
				var c: Vector3 = grid[j + 1][i + 1]
				var d: Vector3 = grid[j + 1][i]
				var u0 := float(i) / cols
				var u1 := float(i + 1) / cols
				var v0 := 1.0 - float(j) / rows
				var v1 := 1.0 - float(j + 1) / rows
				st.set_uv(Vector2(u0, v0)); st.add_vertex(a)
				st.set_uv(Vector2(u1, v0)); st.add_vertex(b)
				st.set_uv(Vector2(u1, v1)); st.add_vertex(c)
				st.set_uv(Vector2(u0, v0)); st.add_vertex(a)
				st.set_uv(Vector2(u1, v1)); st.add_vertex(c)
				st.set_uv(Vector2(u0, v1)); st.add_vertex(d)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _build_character() -> void:
	var img := _load_image("res://textures_v2/character.png")
	var spr := Sprite3D.new()
	player = spr
	spr.texture = ImageTexture.create_from_image(img)
	spr.pixel_size = 0.0035
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.shaded = true
	spr.position = player_pos + Vector3(0, 0.66, 0)
	add_child(spr)
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.21; s.height = 0.42; s.radial_segments = 16; s.rings = 8
	mi.mesh = s
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.42, 0.34, 0.62)
	pm.roughness = 0.9
	mi.material_override = pm
	mi.position = Vector3(-4.55, 5.42, 0.55)
	mi.scale = Vector3(1, 0.82, 1.25)
	add_child(mi)

func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://tilt_shift.gdshader")
	rect.material = sm
	layer.add_child(rect)
	add_child(layer)

func _capture() -> void:
	var out := OS.get_environment("HERO_OUT")
	if out == "":
		return
	for i in 25:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out)
	print("HERO_SAVED ", out, " ", img.get_size())
	get_tree().quit()


# ---------------- playable layer ----------------

func _sstep(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func _ground_h(x: float, z: float) -> float:
	# simplified replica of terrain_h() tiers in tools/build_v12_blender.py
	var b_low := 3.0 + 0.55 * sin(x * 0.35) + 0.3 * sin(x * 0.9 + 1.0)
	var b_back := -11.0 + 0.5 * sin(x * 0.3 + 2.0) + 0.25 * sin(x * 1.1)
	var h: float
	if x < 7.6:
		h = 5.2 * (1.0 - _sstep(b_low - 0.45, b_low + 0.45, z))
	else:
		h = 5.2 * (1.0 - _sstep(2.2, 3.4, z))
	h += 5.2 * (1.0 - _sstep(b_back - 0.45, b_back + 0.45, z))
	return h

func _in_water(x: float, z: float) -> bool:
	# stream (upper, z -11.4..-1) + pool (z -0.9..16.5) ribbons, with margin
	if z > -11.6 and z < -0.8:
		var cx := 10.8 + 0.45 * sin(z * 0.32)
		if absf(x - cx) < 3.35 + 0.3 * sin(z * 0.55 + 1.3):
			return true
	if z >= -1.2:
		var cx2 := 10.9 + 0.5 * sin(z * 0.22)
		var hw := 3.5 + 0.5 * sin(z * 0.4) + maxf(0.0, z - 6.0) * 0.06
		if absf(x - cx2) < hw + 0.25:
			return true
	return false

func _near_ladder(x: float, z: float) -> bool:
	return absf(x - LADDER_X) < 1.0 and z > LADDER_Z_TOP - 0.5 and z < LADDER_Z_BOT + 0.5

func _try_move(delta_pos: Vector3) -> void:
	var cand := player_pos + delta_pos
	cand.x = clampf(cand.x, -17.5, 18.5)
	cand.z = clampf(cand.z, -16.5, 14.8)
	if _in_water(cand.x, cand.z):
		return
	var h := _ground_h(cand.x, cand.z)
	if _near_ladder(cand.x, cand.z) and cand.z > LADDER_Z_TOP and cand.z < LADDER_Z_BOT:
		# on the ladder: height follows z between the two tiers
		var t := (cand.z - LADDER_Z_TOP) / (LADDER_Z_BOT - LADDER_Z_TOP)
		cand.y = lerpf(5.2, 0.0, clampf(t, 0.0, 1.0))
		player_pos = cand
		return
	if absf(h - player_pos.y) > 1.1:
		return  # cliff face: no direct climb/drop
	cand.y = h
	player_pos = cand

func _input_dir() -> Vector2:
	var d := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		d.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		d.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		d.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		d.y += 1.0
	if d == Vector2.ZERO:
		d = touch_vec
	return d.limit_length(1.0)

func _unhandled_input(event: InputEvent) -> void:
	# simple touch drag joystick (web/mobile): drag anywhere to walk
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and touch_id == -1:
			touch_id = t.index
			touch_origin = t.position
		elif not t.pressed and t.index == touch_id:
			touch_id = -1
			touch_vec = Vector2.ZERO
	elif event is InputEventScreenDrag:
		var dr := event as InputEventScreenDrag
		if dr.index == touch_id:
			touch_vec = ((dr.position - touch_origin) / 90.0).limit_length(1.0)

func _process(delta: float) -> void:
	var dir := Vector2.ZERO
	if autotest:
		dir = _autotest_dir(delta)
	else:
		dir = _input_dir()
	if dir != Vector2.ZERO:
		var step := Vector3(dir.x, 0, dir.y) * 4.4 * delta
		# axis-separated so sliding along cliffs/water edges still works
		_try_move(Vector3(step.x, 0, 0))
		_try_move(Vector3(0, 0, step.z))
		walk_phase += delta * 9.0
	var bob := absf(sin(walk_phase)) * 0.07 if dir != Vector2.ZERO else 0.0
	if player:
		player.position = player_pos + Vector3(0, 0.66 + bob, 0)
		if dir.x != 0.0:
			player.flip_h = dir.x < 0.0
	cam_target = cam_target.lerp(player_pos, clampf(delta * 3.2, 0.0, 1.0))
	if cam:
		cam.position = cam_target + Vector3(0, 14.5, 23.5)
		cam.look_at(cam_target + Vector3(0, 0.6, -2.0), Vector3.UP)

func _autotest_dir(delta: float) -> Vector2:
	# scripted walk: east on mid tier, back to ladder, climb down, walk
	# east on bottom tier toward the pool (must be blocked by water),
	# return and climb back up. Logs positions for verification.
	test_t += delta
	var sec := int(test_t)
	if not _test_marks.has(sec):
		_test_marks[sec] = true
		print("AUTOTEST t=", sec, " pos=", player_pos)
	var plan := [
		[0.9, Vector2(1, 0), "east-mid"],
		[1.8, Vector2(-1, 0), "west-mid"],
		[2.3, Vector2(0.3, 1), "to-ladder"],
		[3.4, Vector2(0, 1), "climb-down"],
		[3.8, Vector2(0, 1), "bottom"],
		[6.0, Vector2(1, 0), "east-to-pool"],
		[8.2, Vector2(-1, 0), "west-bottom"],
		[9.0, Vector2(-0.15, -1), "to-ladder2"],
		[10.4, Vector2(0, -1), "climb-up"],
		[11.0, Vector2(0, -1), "mid-again"],
	]
	for row in plan:
		if test_t < row[0]:
			return row[1]
	if test_log.is_empty():
		test_log.append("done")
		print("AUTOTEST final pos ", player_pos)
		_finish_autotest()
	return Vector2.ZERO

var _test_marks := {}
func _finish_autotest() -> void:
	var out := OS.get_environment("HERO_OUT")
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if out != "":
		var img := get_viewport().get_texture().get_image()
		img.save_png(out)
		print("HERO_SAVED ", out, " ", img.get_size())
	print("AUTOTEST_DONE pos=", player_pos)
	get_tree().quit()

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var hearts := Label.new()
	hearts.text = "♥♥♥"
	hearts.add_theme_font_size_override("font_size", 34)
	hearts.add_theme_color_override("font_color", Color(0.92, 0.25, 0.28))
	hearts.position = Vector2(22, 10)
	layer.add_child(hearts)
	var title := Label.new()
	title.text = "MILLBROOK MERE"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	title.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	title.position = Vector2(-300, 14)
	title.size = Vector2(280, 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	layer.add_child(title)
	var hint := Label.new()
	hint.text = "WASD / phím mũi tên để dạo chơi · thang gỗ ở đường đất"
	hint.add_theme_font_size_override("font_size", 17)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.position = Vector2(-260, -38)
	hint.size = Vector2(520, 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(hint)
	for i in 4:
		var slot := Panel.new()
		slot.position = Vector2(22 + i * 58, -74)
		slot.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		slot.position = Vector2(22 + i * 58, -74)
		slot.size = Vector2(50, 50)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.10, 0.10, 0.62)
		sb.border_color = Color(1, 1, 1, 0.35)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		slot.add_theme_stylebox_override("panel", sb)
		layer.add_child(slot)
