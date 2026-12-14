extends Node3D
## Millbrook hero v10 — sculpted 3D masses (Blender GLB) with painted v2
## textures, plus grass tufts, character sprite, warm long shadows, tilt-shift.

var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 20261214
	_build_environment()
	_load_glb()
	_build_grass()
	_build_character()
	_build_overlay()
	_capture()

func _load_glb() -> void:
	var path := ProjectSettings.globalize_path("res://models/hero10.glb")
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(path, state)
	if err != OK:
		push_error("hero10.glb load failed: %s" % err)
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

	var cam := Camera3D.new()
	cam.fov = 33.0
	cam.position = Vector3(-0.3, 19.0, 27.5)
	add_child(cam)
	cam.look_at(Vector3(-0.3, 1.0, -5.1), Vector3.UP)
	cam.current = true

func _build_grass() -> void:
	var img := Image.load_from_file(
		ProjectSettings.globalize_path("res://textures_v2/tuft1.png"))
	img.srgb_to_linear()
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.3
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var quad := QuadMesh.new()
	quad.size = Vector2(0.62, 0.55)
	quad.center_offset = Vector3(0, 0.26, 0)
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	var path_mid := [Vector2(-6.6, -11), Vector2(-6.2, -7.5), Vector2(-5.4, -4),
		Vector2(-4.4, -0.5), Vector2(-3.6, 3)]
	var path_bot := [Vector2(-3.6, 3), Vector2(-3.4, 6), Vector2(-4.0, 9.5), Vector2(-3.7, 14)]
	var spots: Array = []
	var guard := 0
	while spots.size() < 4600 and guard < 80000:
		guard += 1
		var zone := rng.randf()
		var p: Vector3
		var path: Array
		if zone < 0.55:
			p = Vector3(rng.randf_range(-16.6, 7.1), 5.24, rng.randf_range(-10.7, 2.6))
			path = path_mid
		elif zone < 0.9:
			p = Vector3(rng.randf_range(-16.6, 7.1), 0.04, rng.randf_range(3.6, 14.2))
			path = path_bot
		else:
			p = Vector3(rng.randf_range(-16, 16), 10.44, rng.randf_range(-17, -11.8))
			path = []
		var ok := true
		for i in path.size() - 1:
			var a: Vector2 = path[i]
			var b: Vector2 = path[i + 1]
			var pa := Vector2(p.x, p.z) - a
			var ba := b - a
			var t := clampf(pa.dot(ba) / ba.length_squared(), 0.0, 1.0)
			if (pa - ba * t).length() < 1.55:
				ok = false
				break
		if ok:
			spots.append(p)
	mm.instance_count = spots.size()
	for i in spots.size():
		var s := rng.randf_range(0.07, 0.15)
		var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(
			Vector3(s, s * rng.randf_range(0.8, 1.25), s))
		mm.set_instance_transform(i, Transform3D(basis, spots[i]))
		var t := rng.randf()
		mm.set_instance_color(i, Color(lerpf(0.58, 0.84, t),
			lerpf(0.66, 0.86, t), lerpf(0.36, 0.50, t)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)

func _build_character() -> void:
	var img := Image.load_from_file(
		ProjectSettings.globalize_path("res://textures_v2/character.png"))
	img.srgb_to_linear()
	img.generate_mipmaps()
	var spr := Sprite3D.new()
	spr.texture = ImageTexture.create_from_image(img)
	spr.pixel_size = 0.0035
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.shaded = true
	spr.position = Vector3(-4.05, 5.2 + 0.66, 1.35)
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
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out)
	print("HERO_SAVED ", out, " ", img.get_size())
	get_tree().quit()
