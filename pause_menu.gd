extends CanvasLayer
## Pause / Settings / Quick Map Switcher Overlay (toggled by Esc).

signal resumed
signal new_wave_requested
signal mute_toggled(muted: bool)
signal sensitivity_changed(val: float)
signal language_changed(code: String)

var panel: PanelContainer
var title_lbl: Label
var sub_lbl: Label
var resume_btn: Button
var wave_btn: Button
var mute_btn: Button
var lang_btn: Button
var lang_code := "vi"
var loc_table: Dictionary = {}
var cur_mode_str := "pause"
var status_key := ""
var status_fallback := ""
var status_arg := ""
var sens_lbl: Label
var map_hdr: Label
var quit_btn: Button
var status_lbl: Label
var is_open := false
var is_muted := false
var sens_val := 1.0

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.07, 0.62)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(410, 0)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.10, 0.15, 0.94)
	st.border_color = Color(0.96, 0.62, 0.22, 0.85)
	st.set_border_width_all(2); st.set_corner_radius_all(10)
	st.content_margin_left = 20; st.content_margin_right = 20
	st.content_margin_top = 16; st.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	title_lbl = Label.new()
	title_lbl.text = "TẠM DỪNG - HOKAGE MENU"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.34))
	vb.add_child(title_lbl)

	sub_lbl = Label.new()
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.custom_minimum_size = Vector2(368, 0)
	sub_lbl.add_theme_font_size_override("font_size", 13)
	sub_lbl.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0))
	sub_lbl.visible = false
	vb.add_child(sub_lbl)

	resume_btn = _btn("Tiếp tục chơi (Esc)")
	resume_btn.pressed.connect(func(): toggle_open(false))
	vb.add_child(resume_btn)

	wave_btn = _btn("Gọi đợt Ninja Lưu Vong mới")
	wave_btn.pressed.connect(func():
		new_wave_requested.emit()
		toggle_open(false)
	)
	vb.add_child(wave_btn)

	mute_btn = _btn("Âm thanh (BGM + SFX): BẬT")
	mute_btn.pressed.connect(func():
		var now_muted := not ("TẮT" in mute_btn.text or "OFF" in mute_btn.text)
		sync_mute(now_muted)
		mute_toggled.emit(now_muted)
	)
	vb.add_child(mute_btn)

	_load_strings()
	lang_btn = _btn("Ngôn ngữ / Language: VI")
	lang_btn.pressed.connect(func():
		set_language("en" if lang_code == "vi" else "vi")
	)
	vb.add_child(lang_btn)

	sens_lbl = Label.new()
	sens_lbl.text = "Độ nhạy xoay chuột: 1.0x"
	sens_lbl.add_theme_font_size_override("font_size", 13)
	vb.add_child(sens_lbl)

	var slider := HSlider.new()
	slider.min_value = 0.5; slider.max_value = 2.0; slider.step = 0.1; slider.value = 1.0
	slider.value_changed.connect(func(v: float):
		sens_val = v
		sens_lbl.text = "%s: %.1fx" % [tr_loc("MENU_SENS", "Độ nhạy xoay chuột"), v]
		sensitivity_changed.emit(v)
	)
	vb.add_child(slider)

	map_hdr = Label.new()
	map_hdr.text = "Đổi khu vực bản đồ OSM:"
	map_hdr.add_theme_font_size_override("font_size", 13)
	map_hdr.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	vb.add_child(map_hdr)

	var map_row := HBoxContainer.new()
	map_row.add_theme_constant_override("separation", 6)
	vb.add_child(map_row)
	for spec in [
		["Văn Miếu", "21.0322, 105.8350", "1.5", "Văn Miếu - Quốc Tử Giám"],
		["Hồ Gươm", "21.0288, 105.8525", "1.0", "Hồ Hoàn Kiếm"],
		["Lăng Bác", "21.0368, 105.8347", "1.2", "Quảng trường Ba Đình"],
	]:
		var mb := _btn(spec[0])
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.pressed.connect(_on_switch_map.bind(spec[1], spec[2], spec[3]))
		map_row.add_child(mb)

	status_lbl = Label.new()
	status_lbl.add_theme_font_size_override("font_size", 11)
	status_lbl.add_theme_color_override("font_color", Color(0.85, 0.88, 0.94))
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_lbl.visible = false
	vb.add_child(status_lbl)

	quit_btn = _btn("Thoát Game")
	quit_btn.pressed.connect(func(): get_tree().quit())
	vb.add_child(quit_btn)

func _btn(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 34)
	return b

func _load_strings() -> void:
	if FileAccess.file_exists("res://data/strings.csv"):
		var f := FileAccess.open("res://data/strings.csv", FileAccess.READ)
		if f:
			var _hdr := f.get_csv_line()
			while not f.eof_reached():
				var row := f.get_csv_line()
				if row.size() >= 3 and row[0] != "":
					loc_table[row[0]] = {"vi": row[1], "en": row[2]}
			return
	var vi_tr := load("res://data/strings.vi.translation") as Translation
	var en_tr := load("res://data/strings.en.translation") as Translation
	if vi_tr:
		for k in vi_tr.get_message_list():
			loc_table[str(k)] = {"vi": str(vi_tr.get_message(k)), "en": str(en_tr.get_message(k)) if en_tr else str(k)}

func tr_loc(key: String, fallback: String) -> String:
	if loc_table.has(key):
		return str(loc_table[key].get(lang_code, fallback))
	return fallback

func sync_mute(muted: bool) -> void:
	is_muted = muted
	if mute_btn:
		if lang_code == "en":
			mute_btn.text = "Audio (BGM + SFX): %s" % ("OFF" if muted else "ON")
		else:
			mute_btn.text = "Âm thanh (BGM + SFX): %s" % ("TẮT" if muted else "BẬT")

func set_language(code: String) -> void:
	lang_code = "en" if code == "en" else "vi"
	if lang_btn:
		lang_btn.text = ("Language / Ngôn ngữ: %s" if lang_code == "en" else "Ngôn ngữ / Language: %s") % lang_code.to_upper()
	sync_mute(is_muted)
	if sens_lbl:
		sens_lbl.text = "%s: %.1fx" % [tr_loc("MENU_SENS", "Độ nhạy xoay chuột"), sens_val]
	if map_hdr:
		map_hdr.text = tr_loc("MENU_MAP_HDR", "Đổi khu vực bản đồ OSM:")
	if quit_btn:
		quit_btn.text = tr_loc("MENU_QUIT", "Thoát Game")
	if status_key != "" and status_lbl and status_lbl.visible:
		_set_map_status(status_key, status_fallback, status_arg)
	_apply_mode_texts(cur_mode_str, sub_lbl.text if sub_lbl else "")
	language_changed.emit(lang_code)

func toggle_open(open: bool) -> void:
	is_open = open
	visible = open
	get_tree().paused = open
	if open:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		resumed.emit()

func _apply_mode_texts(mode: String, summary: String = "") -> void:
	cur_mode_str = mode
	if mode == "start":
		title_lbl.text = tr_loc("MENU_TITLE", "MILLBROOK HOKAGE 3D")
		title_lbl.add_theme_color_override("font_color", Color(1.0, 0.80, 0.30))
		resume_btn.text = tr_loc("MENU_START", "BẮT ĐẦU CHƠI")
		wave_btn.visible = false
	elif mode == "victory":
		title_lbl.text = tr_loc("MENU_VICTORY", "CHIẾN THẮNG ĐỢT!")
		title_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.62))
		resume_btn.text = "Continue Exploring" if lang_code == "en" else "Tiếp tục khám phá"
		wave_btn.visible = true
	elif mode == "defeat":
		title_lbl.text = tr_loc("MENU_DEFEAT", "BẠN ĐÃ GỤC NGÃ")
		title_lbl.add_theme_color_override("font_color", Color(1.0, 0.40, 0.38))
		resume_btn.text = "Respawn (Full HP/CK)" if lang_code == "en" else "Chơi lại (Hồi đầy HP/CK)"
		wave_btn.visible = false
	else:
		title_lbl.text = tr_loc("MENU_PAUSE", "TẠM DỪNG - HOKAGE MENU")
		title_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.34))
		resume_btn.text = "Resume (Esc)" if lang_code == "en" else "Tiếp tục chơi (Esc)"
		wave_btn.visible = true
	wave_btn.text = tr_loc("MENU_NEW_WAVE", "Gọi đợt Ninja Lưu Vong mới")
	sub_lbl.text = summary
	sub_lbl.visible = summary != ""

func show_screen(mode: String, summary: String = "") -> void:
	_apply_mode_texts(mode, summary)
	toggle_open(true)

func _set_map_status(key: String, fallback: String, arg: String = "") -> void:
	status_key = key
	status_fallback = fallback
	status_arg = arg
	if status_lbl:
		var fmt := tr_loc(key, fallback)
		status_lbl.text = (fmt % arg) if arg != "" else fmt
		status_lbl.visible = true

func _on_switch_map(coords: String, area: String, mname: String) -> void:
	var py_script := ProjectSettings.globalize_path("res://tools/fetch_osm_map.py")
	if not FileAccess.file_exists("res://tools/fetch_osm_map.py"):
		_set_map_status("MENU_MAP_NO_PY", "Không tìm thấy fetch_osm_map.py (chỉ dùng khi chạy từ source)")
		return
	_set_map_status("MENU_MAP_LOADING", "Đang tải bản đồ %s...", mname)
	await get_tree().process_frame
	var out: Array = []
	var code := OS.execute("python", [py_script, "--url", coords, "--area-km2", area, "--name", mname], out, true)
	if code == 0:
		get_tree().paused = false
		get_tree().reload_current_scene()
	else:
		_set_map_status("MENU_MAP_ERR", "Lỗi tải OSM (kiểm tra mạng hoặc dùng switch_map.bat)")
