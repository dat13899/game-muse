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
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.visible = false
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(canvas)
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

func toggle() -> void:
	open = not open
	canvas.visible = open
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
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color(0.05, 0.06, 0.12, 0.96))
	info.text = "CÂY KỸ NĂNG VŨ TRỤ — Điểm: %d | Đã mở: %d/360 | Kéo chuột di chuyển, lăn chuột phóng, K đóng" % [points, spent.size()]
	for tier in 5:
		var y := _screen(Vector2(0, (float(tier * 6) - 15.0) * 34.0)).y
		canvas.draw_line(Vector2(60, y), Vector2(canvas.size.x - 60, y), Color(1, 1, 1, 0.14), 1.5)
		canvas.draw_string(ThemeDB.fallback_font, Vector2(66, y + 20), "Tầng %d" % (tier + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.75, 0.8, 0.9))
	for b in 12:
		for i in 29:
			canvas.draw_line(_screen(nodes[b * 30 + i]["pos"]), _screen(nodes[b * 30 + i + 1]["pos"]), Color(BRANCHES[b][1], 0.35), 2.0)
	for node in nodes:
		var p := _screen(node["pos"])
		if p.x < -30 or p.y < -30 or p.x > canvas.size.x + 30 or p.y > canvas.size.y + 30:
			continue
		var col: Color = BRANCHES[node["branch"]][1]
		var owned: bool = spent.has(node["id"])
		var r := (13.0 if int(node["tier"]) == 4 else 8.0) * clampf(zoom + 0.45, 0.6, 1.6)
		canvas.draw_circle(p, r + 2.5, Color(1, 1, 1, 0.9) if owned else Color(0.35, 0.38, 0.48))
		canvas.draw_circle(p, r, col if owned or can_buy(node) else col.darkened(0.65))
	for b in 12:
		var p := _screen(Vector2((float(b) - 5.5) * 150.0, -545.0))
		canvas.draw_string(ThemeDB.fallback_font, p + Vector2(-44, 0), BRANCHES[b][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, BRANCHES[b][1])
		canvas.draw_string(ThemeDB.fallback_font, p + Vector2(-44, 22), "%d/30" % branch_spent(b), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.8, 0.85, 0.95))

func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			zoom = clampf(zoom * 1.12, 0.25, 1.8)
			canvas.queue_redraw()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			zoom = clampf(zoom / 1.12, 0.25, 1.8)
			canvas.queue_redraw()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var best := -1
				var best_d := 22.0
				for node in nodes:
					var d := _screen(node["pos"]).distance_to(mb.position)
					if d < best_d:
						best_d = d
						best = node["id"]
				if best >= 0:
					buy(best)
				dragging = true
				drag_last = mb.position
			else:
				dragging = false
	elif event is InputEventMouseMotion and not dragging:
		var mm2 := event as InputEventMouseMotion
		hover = -1
		var best_d := 24.0
		for node in nodes:
			var d := _screen(node["pos"]).distance_to(mm2.position)
			if d < best_d:
				best_d = d
				hover = node["id"]
		if hover >= 0:
			var n: Dictionary = nodes[hover]
			tip.text = "%s [%s — Tầng %d]  %s%s" % [n["name"], BRANCHES[n["branch"]][0], int(n["tier"]) + 1, n["desc"], "  ✓ ĐÃ MỞ" if spent.has(hover) else ("  (bấm để mở)" if can_buy(n) else "  (chưa đủ điều kiện)")]
		else:
			tip.text = "DMG +%d%% HP +%d CK +%d Tốc +%d%% Chí mạng +%d%% Giáp +%d%% Hồi chiêu %d%% EXP +%d%% Kurama +%d%% Dash %d%% Điểm +%d%% Hồi máu +%.1f/s" % [stat("dmg"), stat("hp"), stat("ck"), stat("speed"), stat("crit"), stat("armor"), stat("cdr"), stat("exp"), stat("bijuu"), stat("dash"), stat("score"), stat("regen")]
	elif event is InputEventMouseMotion and dragging:
		var mm := event as InputEventMouseMotion
		pan += mm.position - drag_last
		drag_last = mm.position
		canvas.queue_redraw()
