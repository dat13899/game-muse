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
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color(0.05, 0.06, 0.12, 0.98))
	info.text = "CÂY KỸ NĂNG — Điểm: %d | Đã mở: %d/360 | Bấm tab chọn nhánh, bấm thẻ để mở, K đóng" % [points, spent.size()]
	var tw := canvas.size.x / 12.0
	for b in 12:
		var r := Rect2(b * tw + 3, 38, tw - 6, 44)
		canvas.draw_rect(r, Color(BRANCHES[b][1], 0.95) if b == sel_branch else Color(0.16, 0.18, 0.26))
		canvas.draw_string(ThemeDB.fallback_font, r.position + Vector2(8, 20), BRANCHES[b][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.05, 0.05, 0.08) if b == sel_branch else BRANCHES[b][1])
		canvas.draw_string(ThemeDB.fallback_font, r.position + Vector2(8, 38), "%d/30" % branch_spent(b), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.05, 0.05, 0.08) if b == sel_branch else Color(0.8, 0.85, 0.95))
	var col: Color = BRANCHES[sel_branch][1]
	for tier in 5:
		var y := 104.0 + tier * 108.0
		canvas.draw_string(ThemeDB.fallback_font, Vector2(18, y + 34), "Tầng\n%d" % (tier + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.85, 0.88, 0.95))
		for i in 6:
			var id := sel_branch * 30 + tier * 6 + i
			var node: Dictionary = nodes[id]
			var r := Rect2(86 + i * 196, y, 186, 96)
			var owned: bool = spent.has(id)
			var avail := can_buy(node)
			canvas.draw_rect(r, Color(col, 0.92) if owned else (Color(0.20, 0.24, 0.36) if avail else Color(0.11, 0.12, 0.18)))
			canvas.draw_rect(r, Color(1, 1, 1, 0.85) if owned else Color(col, 0.55), false, 2.0)
			var tc := Color(0.05, 0.05, 0.08) if owned else Color(0.92, 0.94, 0.98)
			canvas.draw_string(ThemeDB.fallback_font, r.position + Vector2(10, 26), node["name"], HORIZONTAL_ALIGNMENT_LEFT, 168, 18, tc)
			canvas.draw_multiline_string(ThemeDB.fallback_font, r.position + Vector2(10, 50), node["desc"], HORIZONTAL_ALIGNMENT_LEFT, 168, 14, -1, tc)
			canvas.draw_string(ThemeDB.fallback_font, r.position + Vector2(10, 88), "✓ ĐÃ MỞ" if owned else ("Bấm để mở" if avail else "Cần %d điểm nhánh" % (tier * 6)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, tc)

func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var tw := canvas.size.x / 12.0
			if mb.position.y >= 38 and mb.position.y <= 82:
				sel_branch = clampi(int(mb.position.x / tw), 0, 11)
				canvas.queue_redraw()
				return
			for tier in 5:
				for i in 6:
					var r := Rect2(86 + i * 196, 104.0 + tier * 108.0, 186, 96)
					if r.has_point(mb.position):
						buy(sel_branch * 30 + tier * 6 + i)
						canvas.queue_redraw()
						return
