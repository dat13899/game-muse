extends CanvasLayer
## Sprint 120: Universe Skill Tree framework — 12 branches x 30 nodes = 360 nodes.
## Points, tier gates, save/load progress, pan/zoom UI (K). Effects land in later sprints.
var m: Node
var points := 3
var spent: Dictionary = {}
var nodes: Array = []
var open := false
var pan := Vector2(0, 34)
var zoom := 0.58
var dragging := false
var drag_last := Vector2.ZERO
var canvas: Control
var info: Label
var tip: Label
var hover := -1
var sel_branch := 0
var vp: SubViewport
var root3d: Node3D
var cam3d: Camera3D
const Data = preload("res://skill_data.gd")
const BRANCHES := [
	["Thể Thuật", Color(0.95, 0.45, 0.25)], ["Nhẫn Thuật", Color(0.30, 0.60, 1.0)],
	["Ảo Thuật", Color(0.75, 0.40, 1.0)], ["Phong Ấn", Color(0.95, 0.85, 0.30)],
	["Vĩ Thú", Color(1.0, 0.55, 0.12)], ["Y Thuật", Color(0.40, 0.95, 0.55)],
	["Triệu Hồi", Color(0.30, 0.85, 0.80)], ["Binh Khí", Color(0.85, 0.85, 0.90)],
	["Thời Không", Color(0.55, 0.75, 1.0)], ["Nguyên Tố", Color(0.45, 0.90, 0.95)],
	["Ám Sát", Color(0.55, 0.50, 0.75)], ["Chỉ Huy", Color(0.98, 0.75, 0.35)],
]
const APEX := ["Bát Môn Độn Giáp", "Rasenshuriken", "Tsukuyomi", "Phong Ấn Thi Quỷ", "Chế Độ Lục Đạo", "Bách Hào Thuật", "Tam Đại Linh Thú", "Vạn Kiếm Quy Tông", "Hiraishin Cấp 2", "Ngũ Hành Hợp Nhất", "Ám Sát Tuyệt Đối", "Quân Đoàn Làng Lá"]

func _init(main_ref: Node) -> void:
	m = main_ref
	layer = 40
	for b in 12:
		for i in 30:
			var tier := i / 6
			var ang := 0.0
			var rad := 0.0
			var spread := 0.0
			nodes.append({
				"id": b * 30 + i, "branch": b, "tier": tier,
				"name": Data.NODES[b * 30 + i]["name"],
				"desc": Data.NODES[b * 30 + i]["desc"],
				"pos": Vector2((float(b) - 5.5) * 150.0, (float(i) - 14.5) * 34.0),
			})
	_load()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	vp = SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.transparent_bg = false
	add_child(vp)
	canvas = Control.new()
	canvas.size = Vector2(1280, 720)
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	vp.add_child(canvas)
	_build_3d()
	canvas.draw.connect(_draw_tree)
	canvas.gui_input.connect(_on_input)
	info = Label.new()
	info.position = Vector2(24, 6)
	info.add_theme_font_size_override("font_size", 19)
	canvas.add_child(info)
	tip = Label.new()
	tip.add_theme_font_size_override("font_size", 20)
	tip.position = Vector2(24, 640)
	canvas.add_child(tip)

func stat(key: String) -> float:
	var total := 0.0
	for id in spent:
		var d: Dictionary = Data.NODES[int(id)]
		if d["stat"] == key:
			total += float(d["val"])
		if d["stat2"] == key:
			total += float(d["val2"])
	return total

func branch_spent(b: int) -> int:
	var n := 0
	for id in spent:
		if int(id) / 30 == b:
			n += 1
	return n

func can_buy(node: Dictionary) -> bool:
	if points <= 0 or spent.has(node["id"]):
		return false
	return branch_spent(node["branch"]) >= int(node["tier"]) * 6

func buy(id: int) -> bool:
	var node: Dictionary = nodes[id]
	if not can_buy(node):
		return false
	points -= 1
	spent[id] = true
	var d: Dictionary = Data.NODES[id]
	for pair in [[d["stat"], d["val"]], [d["stat2"], d["val2"]]]:
		if pair[0] == "hp":
			m.max_hp += float(pair[1]); m.hp += float(pair[1])
		elif pair[0] == "ck":
			m.max_ck += float(pair[1]); m.ck += float(pair[1])
	_save()
	canvas.queue_redraw()
	return true

func grant(n: int) -> void:
	points += n
	_save()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_K and open:
		toggle()
		get_viewport().set_input_as_handled()
	elif open and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var from := cam3d.project_ray_origin(event.position)
		var dir := cam3d.project_ray_normal(event.position)
		var t := 11.5
		for i in 24:
			var p := from + dir * t
			var surf_z := -1.05 * pow(clampf(absf(p.x) / 5.6, 0.0, 1.4), 2.2)
			t += (surf_z - p.z) / dir.z
		var p := from + dir * t
		if absf(p.x) <= 5.6 and absf(p.y) <= 3.15:
			var uv := Vector2((p.x + 5.6) / 11.2, (3.15 - p.y) / 6.3)
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = true
			ev.position = uv * Vector2(1280, 720)
			vp.push_input(ev)
			canvas.queue_redraw()

func _build_3d() -> void:
	root3d = Node3D.new()
	root3d.visible = false
	root3d.process_mode = Node.PROCESS_MODE_ALWAYS
	root3d.position = Vector3(0, 600, 0)
	add_child(root3d)
	cam3d = Camera3D.new()
	cam3d.position = Vector3(0, 0.4, 11.5)
	cam3d.fov = 42.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.04, 0.08)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.85, 0.8)
	env.ambient_light_energy = 0.85
	cam3d.environment = env
	root3d.add_child(cam3d)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -25, 0)
	sun.light_energy = 0.7
	root3d.add_child(sun)
	# curved parchment mesh with UI texture
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg_x := 40
	var seg_y := 8
	for ix in seg_x:
		for iy in seg_y:
			var quad: Array = []
			for d in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var fx := float(ix + d[0]) / seg_x
				var fy := float(iy + d[1]) / seg_y
				var x := lerpf(-5.6, 5.6, fx)
				var y := lerpf(3.15, -3.15, fy)
				var z := -1.05 * pow(absf(x) / 5.6, 2.2)
				quad.append([Vector3(x, y, z), Vector2(fx, fy)])
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_uv(quad[idx][1])
				st.set_normal(Vector3(0, 0, 1))
				st.add_vertex(quad[idx][0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = vp.get_texture()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	root3d.add_child(mi)
	# ornate rollers: lacquer body, gold bands, spiral rings, layered caps, tassels
	var red_mat := StandardMaterial3D.new()
	red_mat.albedo_color = Color(0.52, 0.10, 0.09); red_mat.roughness = 0.32; red_mat.metallic = 0.15
	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.30, 0.05, 0.05); dark_mat.roughness = 0.4
	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(0.95, 0.70, 0.26); gold_mat.metallic = 0.85; gold_mat.roughness = 0.22
	for sx in [-5.85, 5.85]:
		var cyl := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.32; cm.bottom_radius = 0.32; cm.height = 7.3; cm.radial_segments = 48
		cyl.mesh = cm
		cyl.position = Vector3(sx, 0, -1.12)
		cyl.material_override = red_mat
		root3d.add_child(cyl)
		# spiral groove rings
		for i in 28:
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.315; tm.outer_radius = 0.345; tm.rings = 32; tm.ring_segments = 8
			ring.mesh = tm
			ring.position = Vector3(sx, -3.45 + i * 0.255, -1.12)
			ring.rotation_degrees = Vector3(90, 0, 0)
			ring.material_override = dark_mat
			root3d.add_child(ring)
		# gold bands
		for by in [-3.55, -1.8, 0.0, 1.8, 3.55]:
			var band := MeshInstance3D.new()
			var bm := CylinderMesh.new()
			bm.top_radius = 0.37; bm.bottom_radius = 0.37; bm.height = 0.16; bm.radial_segments = 48
			band.mesh = bm
			band.position = Vector3(sx, by, -1.12)
			band.material_override = gold_mat
			root3d.add_child(band)
		# layered caps + finial + tassel
		for sy in [-1.0, 1.0]:
			var collar := MeshInstance3D.new()
			var com := CylinderMesh.new()
			com.top_radius = 0.46; com.bottom_radius = 0.38; com.height = 0.34; com.radial_segments = 48
			collar.mesh = com
			collar.position = Vector3(sx, sy * 3.82, -1.12)
			collar.material_override = gold_mat
			root3d.add_child(collar)
			var orb := MeshInstance3D.new()
			var om := SphereMesh.new()
			om.radius = 0.44; om.height = 0.88; om.radial_segments = 40; om.rings = 24
			orb.mesh = om
			orb.position = Vector3(sx, sy * 4.28, -1.12)
			orb.material_override = gold_mat
			root3d.add_child(orb)
			var tip := MeshInstance3D.new()
			var tim := CylinderMesh.new()
			tim.top_radius = 0.02; tim.bottom_radius = 0.20; tim.height = 0.55; tim.radial_segments = 32
			tip.mesh = tim
			tip.position = Vector3(sx, sy * 4.92, -1.12)
			if sy < 0.0:
				tip.rotation_degrees = Vector3(180, 0, 0)
			tip.material_override = red_mat
			root3d.add_child(tip)
	# Golden dragons coiling the rollers: tube body, dorsal spikes, head with horns
	var dragon_mat := StandardMaterial3D.new()
	dragon_mat.albedo_color = Color(0.92, 0.62, 0.18); dragon_mat.metallic = 0.55; dragon_mat.roughness = 0.35
	var belly_mat := StandardMaterial3D.new()
	belly_mat.albedo_color = Color(0.98, 0.85, 0.55); belly_mat.roughness = 0.5
	for sx in [-5.85, 5.85]:
		var prev := Vector3.ZERO
		for i in 110:
			var t := float(i) / 109.0
			var ang := t * TAU * 5.0
			var pos := Vector3(sx + cos(ang) * 0.46, lerpf(-3.55, 3.55, t), -1.12 + sin(ang) * 0.46)
			if i > 0:
				var seg := MeshInstance3D.new()
				var cm2 := CylinderMesh.new()
				var rad := lerpf(0.05, 0.16, sin(t * PI))
				cm2.top_radius = rad; cm2.bottom_radius = rad; cm2.height = prev.distance_to(pos) * 1.15; cm2.radial_segments = 14
				seg.mesh = cm2
				seg.position = (prev + pos) * 0.5
				seg.look_at_from_position(seg.position, pos, Vector3.RIGHT)
				seg.rotate_object_local(Vector3.RIGHT, PI / 2.0)
				seg.material_override = dragon_mat
				root3d.add_child(seg)
				if i % 3 == 0:
					var spike := MeshInstance3D.new()
					var spm := CylinderMesh.new()
					spm.top_radius = 0.01; spm.bottom_radius = 0.07; spm.height = 0.30; spm.radial_segments = 8
					spike.mesh = spm
					var out := Vector3(cos(ang), 0.35, sin(ang)).normalized()
					spike.position = pos + out * 0.18
					spike.look_at_from_position(spike.position, spike.position + out, Vector3.UP)
					spike.rotate_object_local(Vector3.RIGHT, PI / 2.0)
					spike.material_override = belly_mat
					root3d.add_child(spike)
			prev = pos
		# dragon head at top of coil
		var head := Node3D.new()
		head.position = Vector3(sx + (0.55 if sx < 0 else -0.55), 3.85, -0.75)
		head.scale = Vector3.ONE * 1.55
		head.rotation_degrees = Vector3(0, 28 if sx < 0 else -28, 0)
		root3d.add_child(head)
		var skull := MeshInstance3D.new()
		var skm := SphereMesh.new(); skm.radius = 0.30; skm.height = 0.60; skm.radial_segments = 24; skm.rings = 16
		skull.mesh = skm; skull.scale = Vector3(1.0, 0.85, 1.25); skull.material_override = dragon_mat
		head.add_child(skull)
		var snout := MeshInstance3D.new()
		var snm := BoxMesh.new(); snm.size = Vector3(0.34, 0.24, 0.55)
		snout.mesh = snm; snout.position = Vector3(0, -0.06, 0.42); snout.material_override = dragon_mat
		head.add_child(snout)
		var jaw := MeshInstance3D.new()
		var jm := BoxMesh.new(); jm.size = Vector3(0.28, 0.10, 0.48)
		jaw.mesh = jm; jaw.position = Vector3(0, -0.24, 0.38); jaw.rotation_degrees = Vector3(14, 0, 0); jaw.material_override = belly_mat
		head.add_child(jaw)
		for ex in [-0.16, 0.16]:
			var eye := MeshInstance3D.new()
			var em := SphereMesh.new(); em.radius = 0.075; em.height = 0.15
			eye.mesh = em; eye.position = Vector3(ex, 0.12, 0.24)
			var emat := StandardMaterial3D.new()
			emat.albedo_color = Color(1.0, 0.2, 0.1); emat.emission_enabled = true; emat.emission = Color(1.0, 0.15, 0.05); emat.emission_energy_multiplier = 2.2
			eye.material_override = emat
			head.add_child(eye)
			var horn := MeshInstance3D.new()
			var hm2 := CylinderMesh.new(); hm2.top_radius = 0.01; hm2.bottom_radius = 0.07; hm2.height = 0.62; hm2.radial_segments = 10
			horn.mesh = hm2; horn.position = Vector3(ex * 1.3, 0.42, -0.18); horn.rotation_degrees = Vector3(-38, 0, -ex * 60.0)
			horn.material_override = belly_mat
			head.add_child(horn)
			var whisker := MeshInstance3D.new()
			var wm := CylinderMesh.new(); wm.top_radius = 0.008; wm.bottom_radius = 0.03; wm.height = 0.85; wm.radial_segments = 6
			whisker.mesh = wm; whisker.position = Vector3(ex * 2.4, -0.10, 0.55); whisker.rotation_degrees = Vector3(72, 0, ex * 260.0)
			whisker.material_override = belly_mat
			head.add_child(whisker)
		for ti in 6:
			var tooth := MeshInstance3D.new()
			var tm2 := CylinderMesh.new(); tm2.top_radius = 0.005; tm2.bottom_radius = 0.035; tm2.height = 0.16; tm2.radial_segments = 6
			tooth.mesh = tm2
			tooth.position = Vector3(-0.13 + ti * 0.052, -0.20, 0.62)
			tooth.rotation_degrees = Vector3(180, 0, 0)
			tooth.material_override = belly_mat
			head.add_child(tooth)

func toggle() -> void:
	open = not open
	root3d.visible = open
	cam3d.current = open
	if m.rpg_hud: m.rpg_hud.visible = not open
	get_tree().paused = open
	if open:
		canvas.queue_redraw()

func _save() -> void:
	var f := FileAccess.open("user://skill_tree.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"points": points, "spent": spent.keys(), "lv": m.lv, "exp": m.exp_cur}))

func _load() -> void:
	if not FileAccess.file_exists("user://skill_tree.json"):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://skill_tree.json"))
	if d is Dictionary:
		points = int(d.get("points", 3))
		for id in d.get("spent", []):
			spent[int(id)] = true

func _screen(p: Vector2) -> Vector2:
	return canvas.size * 0.5 + pan + p * zoom

func _draw_tree() -> void:
	# Plain parchment only; the 3D mesh provides rollers/curve (no nested scroll)
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color(0.93, 0.85, 0.68))
	info.position = Vector2(100, 40)
	info.add_theme_color_override("font_color", Color(0.25, 0.14, 0.06))
	info.text = "CUỘN BÍ KÍP — Điểm: %d | Đã mở: %d/360 | K đóng" % [points, spent.size()]
	var tw := (canvas.size.x - 200.0) / 12.0
	for b in 12:
		var r := Rect2(100 + b * tw + 2, 74, tw - 4, 46)
		canvas.draw_rect(r, Color(BRANCHES[b][1], 0.95) if b == sel_branch else Color(0.85, 0.76, 0.58))
		canvas.draw_rect(r, Color(0.45, 0.30, 0.15), false, 1.5)
		var tfs := 15
		while tfs > 9 and ThemeDB.fallback_font.get_string_size(BRANCHES[b][0], HORIZONTAL_ALIGNMENT_LEFT, -1, tfs).x > r.size.x - 8:
			tfs -= 1
		canvas.draw_string(ThemeDB.fallback_font, r.position + Vector2(6, 20), BRANCHES[b][0], HORIZONTAL_ALIGNMENT_LEFT, -1, tfs, Color(0.12, 0.08, 0.04))
		canvas.draw_string(ThemeDB.fallback_font, r.position + Vector2(6, 39), "%d/30" % branch_spent(b), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.35, 0.22, 0.10))
	for tier in 5:
		var y := 138.0 + tier * 104.0
		canvas.draw_string(ThemeDB.fallback_font, Vector2(96, y + 40), "Tầng %d" % (tier + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.45, 0.25, 0.10))
		for i in 6:
			var id := sel_branch * 30 + tier * 6 + i
			var node: Dictionary = nodes[id]
			var r := Rect2(168 + i * 178, y, 170, 94)
			var owned: bool = spent.has(id)
			var avail := can_buy(node)
			canvas.draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0.45, 0.32, 0.16, 0.35))
			canvas.draw_rect(r, Color(0.98, 0.92, 0.78) if avail or owned else Color(0.87, 0.79, 0.61))
			canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), Color(BRANCHES[sel_branch][1], 0.9) if avail or owned else Color(0.62, 0.52, 0.36))
			canvas.draw_rect(r, Color(0.62, 0.16, 0.14) if owned else Color(0.55, 0.38, 0.20), false, 2.5 if owned else 1.5)
			var seal := r.position + Vector2(24, 26)
			canvas.draw_circle(seal, 18, Color(0.75, 0.18, 0.14) if owned else (Color(0.25, 0.20, 0.16) if avail else Color(0.62, 0.55, 0.42)))
			canvas.draw_string(ThemeDB.fallback_font, seal + Vector2(-7, 7), "忍", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.97, 0.92, 0.80))
			var nfs := 15
			while nfs > 10 and ThemeDB.fallback_font.get_string_size(node["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, nfs).x > 116:
				nfs -= 1
			canvas.draw_string(ThemeDB.fallback_font, r.position + Vector2(48, 32), node["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, nfs, Color(0.18, 0.10, 0.04))
			var parts: PackedStringArray = node["desc"].split(", ")
			for pi in parts.size():
				canvas.draw_string(ThemeDB.fallback_font, r.position + Vector2(10, 58 + pi * 17), parts[pi], HORIZONTAL_ALIGNMENT_LEFT, 152, 13, Color(0.32, 0.20, 0.08))
			canvas.draw_string(ThemeDB.fallback_font, r.position + Vector2(112, 88), "ĐÃ MỞ" if owned else ("Mở" if avail else "Khóa"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.75, 0.18, 0.14) if owned else (Color(0.15, 0.45, 0.20) if avail else Color(0.55, 0.45, 0.30)))

func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var tw := (canvas.size.x - 200.0) / 12.0
			if mb.position.y >= 74 and mb.position.y <= 120:
				sel_branch = clampi(int((mb.position.x - 100.0) / tw), 0, 11)
				canvas.queue_redraw()
				return
			for tier in 5:
				for i in 6:
					var r := Rect2(168 + i * 178, 138.0 + tier * 104.0, 170, 94)
					if r.has_point(mb.position):
						buy(sel_branch * 30 + tier * 6 + i)
						canvas.queue_redraw()
						return
