extends Node
## Bottom-left Hokage RPG Status & Skill Bar + Collapsible [F1] Help Overlay.

const EnemyManager = preload("res://enemy_manager.gd")
const CK_BASE_COLOR := Color(0.18, 0.78, 0.98)
const CK_SURGE_COLOR := Color(0.62, 0.96, 1.0)
const SLOT_BASE_BG := Color(0.08, 0.10, 0.16, 0.85)
const SLOT_SURGE_BG := Color(0.18, 0.48, 0.62, 0.95)

var top_root: Control
var bl_root: Control
var hp_bar: ProgressBar
var hp_label: Label
var ck_bar: ProgressBar
var bijuu_bar: ProgressBar
var bijuu_label: Label
var ck_label: Label
var lv_label: Label
var score_label: Label
var combo_bar: ProgressBar
var _combo_fill: StyleBoxFlat
var badge_row: HBoxContainer
var parry_badge: PanelContainer
var parry_label: Label
var ramen_badge: PanelContainer
var ramen_label: Label
var glide_badge: PanelContainer
var glide_label: Label
var loc_menu: Node = null
var visible: bool = true
var fps_visible: bool = true
var fps_panel: Control = null
var fps_label: Label = null
var boss_panel: PanelContainer
var boss_name: Label
var boss_bar: ProgressBar
var boss_stance_bar: ProgressBar
var boss_stance_label: Label
var skill_slots: Dictionary = {}   # key_id -> { "panel": PanelContainer, "cd": Label, "top": Label, ... }
var help_panel: PanelContainer
var help_hint: Label
var help_label: Label
var help_visible := false
var lang_code := "vi"
var _place_init := ""
var _last_stats: Array = []
var _ck_flash_t: float = 0.0
var _ck_flash_dur: float = 0.4
var _shaved_slots: Array = []
var _wind_dash_cue: bool = false

func setup(hud: CanvasLayer, place_init: String) -> void:
	_place_init = place_init
	# Top-left compact toggle bar + optional full [F1] help panel
	var top_box := VBoxContainer.new()
	top_box.position = Vector2(14, 12)
	top_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(top_box)
	top_root = top_box

	var hint_panel := _make_box(Color(0.07, 0.09, 0.14, 0.76), Color(0.95, 0.62, 0.22, 0.45), 6)
	help_hint = Label.new()
	help_hint.add_theme_font_size_override("font_size", 13)
	hint_panel.add_child(help_hint)
	top_box.add_child(hint_panel)

	help_panel = _make_box(Color(0.06, 0.08, 0.13, 0.86), Color(0.95, 0.62, 0.22, 0.55), 8)
	help_panel.visible = false
	help_label = Label.new()
	help_label.add_theme_font_size_override("font_size", 13)
	help_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_label.custom_minimum_size = Vector2(880, 0)
	help_panel.add_child(help_label)
	top_box.add_child(help_panel)

	# Bottom-left RPG HP / Chakra + Skill Hotbar
	var bl := VBoxContainer.new()
	bl.anchor_left = 0.0; bl.anchor_top = 1.0
	bl.anchor_right = 0.0; bl.anchor_bottom = 1.0
	bl.offset_left = 14.0; bl.offset_right = 338.0
	bl.offset_top = -156.0; bl.offset_bottom = -14.0
	bl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bl.add_theme_constant_override("separation", 6)
	bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(bl)
	bl_root = bl

	var stat_box := _make_box(Color(0.07, 0.09, 0.14, 0.82), Color(0.95, 0.62, 0.22, 0.55), 8)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 4)
	stat_box.add_child(sv)

	lv_label = Label.new()
	lv_label.add_theme_font_size_override("font_size", 11)
	lv_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	lv_label.text = "HOKAGE LV.1  |  EXP: 0 / 100"
	sv.add_child(lv_label)

	var score_row := HBoxContainer.new()
	score_row.add_theme_constant_override("separation", 8)
	sv.add_child(score_row)

	score_label = Label.new()
	score_label.add_theme_font_size_override("font_size", 11)
	score_label.add_theme_color_override("font_color", Color(0.68, 0.94, 1.0))
	score_label.text = "Điểm: 0  |  Kỷ lục: 0 (-)"
	score_row.add_child(score_label)

	combo_bar = ProgressBar.new()
	combo_bar.custom_minimum_size = Vector2(0, 4)
	combo_bar.max_value = 100.0
	combo_bar.value = 100.0
	combo_bar.show_percentage = false
	combo_bar.visible = false
	var cb_bg := StyleBoxFlat.new(); cb_bg.bg_color = Color(0.18, 0.14, 0.06, 0.85); cb_bg.set_corner_radius_all(2)
	_combo_fill = StyleBoxFlat.new(); _combo_fill.bg_color = Color(1.0, 0.84, 0.22); _combo_fill.set_corner_radius_all(2)
	combo_bar.add_theme_stylebox_override("background", cb_bg)
	combo_bar.add_theme_stylebox_override("fill", _combo_fill)
	sv.add_child(combo_bar)

	badge_row = HBoxContainer.new()
	badge_row.add_theme_constant_override("separation", 6)
	badge_row.visible = false
	sv.add_child(badge_row)

	var p_pill := _make_pill_badge(Color(0.24, 0.16, 0.04, 0.92), Color(1.0, 0.82, 0.25, 0.90), Color(1.0, 0.90, 0.36))
	parry_badge = p_pill["panel"]; parry_label = p_pill["lbl"]
	badge_row.add_child(parry_badge)

	var r_pill := _make_pill_badge(Color(0.30, 0.14, 0.03, 0.94), Color(1.0, 0.60, 0.18, 0.94), Color(1.0, 0.84, 0.32))
	ramen_badge = r_pill["panel"]; ramen_label = r_pill["lbl"]
	badge_row.add_child(ramen_badge)

	var g_pill := _make_pill_badge(Color(0.06, 0.24, 0.34, 0.94), Color(0.28, 0.92, 1.0, 0.94), Color(0.56, 0.98, 1.0))
	glide_badge = g_pill["panel"]; glide_label = g_pill["lbl"]
	badge_row.add_child(glide_badge)

	var hp_row := _make_stat_bar("HP", Color(0.92, 0.26, 0.28), Color(0.24, 0.08, 0.10))
	hp_bar = hp_row["bar"]; hp_label = hp_row["lbl"]
	sv.add_child(hp_row["root"])

	var ck_row := _make_stat_bar("CK", CK_BASE_COLOR, Color(0.07, 0.18, 0.28))
	ck_bar = ck_row["bar"]; ck_label = ck_row["lbl"]
	sv.add_child(ck_row["root"])
	var bj_row := _make_stat_bar("KURAMA", Color(1.0, 0.52, 0.10), Color(0.28, 0.12, 0.03))
	bijuu_bar = bj_row["bar"]; bijuu_label = bj_row["lbl"]
	sv.add_child(bj_row["root"])
	bl.add_child(stat_box)

	var hotbar := HBoxContainer.new()
	hotbar.add_theme_constant_override("separation", 6)
	bl.add_child(hotbar)

	var specs := [
		["Click", "Đánh", "Attack", Color(0.96, 0.66, 0.28), 0, "melee"],
		["E", "Rasengan", "Rasengan", Color(0.25, 0.82, 1.0), 30, "rasengan"],
		["Q", "Kunai/TP", "Kunai/TP", Color(0.82, 0.88, 0.96), 8, "kunai"],
		["R", "Phân thân", "Clones", Color(1.0, 0.56, 0.22), 35, "clones"],
		["4", "Chidori", "Chidori", Color(0.45, 0.92, 1.0), 45, "chidori"],
		["Shift", "Lướt", "Dash", Color(0.56, 0.94, 0.66), 0, "dash"],
		["5", "Vĩ Thú", "Bijuu", Color(1.0, 0.52, 0.10), 0, "bijuu"],
		["6", "Amaterasu", "Amaterasu", Color(0.45, 0.20, 0.75), 50, "amaterasu"],
		["7", "Susanoo", "Susanoo", Color(0.62, 0.38, 1.0), 60, "susanoo"],
	]
	for sp in specs:
		var slot := _make_skill_slot(sp[0], sp[1], sp[2], sp[3], sp[4])
		hotbar.add_child(slot["panel"])
		skill_slots[sp[5]] = slot
	_apply_static_texts()

	# Top-center Boss HP + Stance Bar (shown when fighting Thủ Lĩnh Lưu Vong)
	boss_panel = _make_box(Color(0.10, 0.05, 0.08, 0.88), Color(0.94, 0.26, 0.36, 0.85), 8)
	boss_panel.anchor_left = 0.5; boss_panel.anchor_right = 0.5
	boss_panel.offset_left = -200.0; boss_panel.offset_right = 200.0
	boss_panel.offset_top = 48.0; boss_panel.offset_bottom = 114.0
	boss_panel.visible = false
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 3)
	boss_panel.add_child(bv)
	boss_name = Label.new()
	boss_name.add_theme_font_size_override("font_size", 12)
	boss_name.add_theme_color_override("font_color", Color(1.0, 0.72, 0.90))
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(boss_name)
	boss_bar = _make_boss_progress(Vector2(360, 12), Color(0.88, 0.22, 0.58), Color(0.22, 0.08, 0.12))
	bv.add_child(boss_bar)
	boss_stance_bar = _make_boss_progress(Vector2(360, 6), Color(1.0, 0.82, 0.18), Color(0.18, 0.14, 0.06))
	bv.add_child(boss_stance_bar)
	boss_stance_label = Label.new()
	boss_stance_label.add_theme_font_size_override("font_size", 10)
	boss_stance_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
	boss_stance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(boss_stance_label)
	hud.add_child(boss_panel)

func set_language(code: String) -> void:
	lang_code = "en" if code == "en" else "vi"
	_apply_static_texts()
	if not _last_stats.is_empty():
		callv("update_stats", _last_stats)

func _apply_static_texts() -> void:
	var en := lang_code == "en"
	if help_hint and _last_stats.is_empty():
		help_hint.text = ("%s  •  [Mid Mouse] Free Mouse Look  |  [F1] Controls  |  [Tab] Fly" if en else "%s  •  [Chuột giữa] Xoay chuột tự do  |  [F1] Phím tắt  |  [Tab] Bay") % _place_init
	if help_label:
		if en:
			help_label.text = (
				"MOVE: WASD (Run)  |  Space x2 (Jump/Double Jump)  |  Run+Jump at wall: Auto Wall-Climb  |  Shift/F (Dash)  |  C (Slide)\n" +
				"COMBAT (Soft Lock-On): Left Click / J (Attack)  |  E / 1 (Rasengan)  |  Q / 2 (Kunai, Qx2: Hiraishin)  |  R / 3 (Clones)  |  4 (Chidori Lv.2+)  |  5/T (Bijuu Lv.3+)  |  6 (Amaterasu Lv.4+)  |  7 (Susanoo Lv.5+)  |  Ctrl/B (Block)\n" +
				"CAMERA: Drag Right Mouse or Mid Mouse (Look)  |  Wheel (Zoom)  |  Tab (Fly: WASD + E/Q Alt)  |  F5 (Reset)  |  H (Hide HUD)  |  P (Freeze)\nPHOTO: [T] Grid · [O] DoF · [K] Filter · [-/=] EV · [L] Bars · [V] Vignette · [J] Look · [1-3] Angle · [Y] Pose · [Q/E] Turn · [Arrows] Pan · [,/.] Sun · [;/'] Elev · [U] Mood  |  [Z/X] Tilt · [C] Level · [/] FOV  |  F12 (Screenshot)\n" +
				"MAP: N (Minimap 210/420m)  |  V (Radar Focus)  |  G / Shift+G, RMB/Mid Map, Alt+Click (WP)  |  Alt+G / Alt+Click Card (Drone)"
			)
		else:
			help_label.text = (
				"DI CHUYỂN: WASD (Chạy)  |  Space x2 (Nhảy/Nhảy đôi)  |  Chạy+Nhảy vào tường: Tự leo nóc  |  Shift/F (Lướt né)  |  C (Trượt)\n" +
				"CHIẾN ĐẤU (Tự khóa mục tiêu): Chuột trái / J (Đánh)  |  E / 1 (Rasengan)  |  Q / 2 (Kunai, Qx2: Hiraishin)  |  R / 3 (Phân thân)  |  4 (Chidori Lv.2+)  |  5/T (Vĩ Thú Lv.3+)  |  6 (Amaterasu Lv.4+)  |  7 (Susanoo Lv.5+)  |  Ctrl/B (Đỡ)\n" +
				"CAMERA: Kéo Chuột phải hoặc Chuột giữa (Xoay)  |  Lăn chuột (Zoom)  |  Tab (Bay: WASD + E/Q Cao độ)  |  F5 (Reset)  |  H (Ẩn HUD)  |  P (Đóng băng)\nẢNH: [T] Lưới · [O] DoF · [K] Màu · [-/=] EV · [L] Khung · [V] Tối góc · [J] Mẫu · [1-3] Góc · [Y] Dáng · [Q/E] Xoay · [Mũi tên] Dịch · [,/.] Nắng · [;/'] Cao nắng · [U] Ánh sáng  |  [Z/X] Nghiêng · [C] Cân · [/] FOV  |  F12 (Chụp ảnh)\n" +
				"BẢN ĐỒ: N (Minimap 210/420m)  |  V (Lọc Radar)  |  G / Shift+G, Chuột P/Giữa Map, Alt+Click (Hẹn)  |  Alt+G / Alt+Click Thẻ (Bay tới)"
			)
	if score_label and _last_stats.is_empty():
		score_label.text = "Score: 0  |  Best: 0 (-)" if en else "Điểm: 0  |  Kỷ lục: 0 (-)"
	for k in skill_slots:
		var sl: Dictionary = skill_slots[k]
		sl["top"].text = "[%s] %s" % [sl["key"], sl["en"] if en else sl["vi"]]
		if sl["cd"].text in ["Sẵn", "Ready"]:
			sl["cd"].text = "Ready" if en else "Sẵn"
		elif sl["cd"].text in ["Thiếu", "Low CK"]:
			sl["cd"].text = "Low CK" if en else "Thiếu"

func toggle_help() -> void:
	help_visible = not help_visible
	if help_panel:
		help_panel.visible = help_visible

func update_stats(place: String, cam_mode: int, area_km2: float, muted: bool, hp: float, max_hp: float, ck: float, max_ck: float, cds: Dictionary, lv: int = 1, exp_cur: int = 0, exp_next: int = 100, boss_info: Dictionary = {}, score: int = 0, combo: int = 0, best_score: int = 0, best_rank: String = "-", parry_streak: int = 0, parry_streak_t: float = 0.0, ramen_buff_t: float = 0.0, combo_ratio: float = 1.0, combo_sec_left: float = 0.0, updraft_glide_t: float = 0.0, wind_dash_ready: bool = false, bijuu_gauge: float = 0.0, bijuu_t: float = 0.0) -> void:
	_last_stats = [place, cam_mode, area_km2, muted, hp, max_hp, ck, max_ck, cds, lv, exp_cur, exp_next, boss_info, score, combo, best_score, best_rank, parry_streak, parry_streak_t, ramen_buff_t, combo_ratio, combo_sec_left, updraft_glide_t, wind_dash_ready, bijuu_gauge, bijuu_t]
	var en := lang_code == "en"
	if help_hint:
		var m_str := ("OFF" if muted else "ON") if en else ("Tắt" if muted else "Bật")
		var mode_tag := "Hokage" if cam_mode == 0 else (("F4Map Fly %.1f km²" if en else "Bay F4Map %.1f km²") % area_km2)
		help_hint.text = ("%s (%s)  •  [F1] Controls  |  [M] Audio: %s" if en else "%s (%s)  •  [F1] Phím tắt  |  [M] Tiếng: %s") % [place, mode_tag, m_str]
	if lv_label:
		var seal_tag := (" [Hokage Seal]" if en else " [Ấn Ký Hokage]") if lv >= 3 else ""
		lv_label.text = "HOKAGE LV.%d%s  |  EXP: %d / %d" % [lv, seal_tag, exp_cur, exp_next]
	if score_label:
		var cb_str := ("  |  Combo x%d" % combo) if combo >= 2 else ""
		score_label.text = ("Score: %d%s  |  Best: %d (%s)" if en else "Điểm: %d%s  |  Kỷ lục: %d (%s)") % [score, cb_str, best_score, best_rank]
	if combo_bar:
		var show_cb := combo >= 2 and combo_ratio > 0.0
		combo_bar.visible = show_cb
		if show_cb:
			combo_bar.value = clampf(combo_ratio, 0.0, 1.0) * 100.0
			var urgent := combo_sec_left > 0.0 and combo_sec_left < 1.2
			if _combo_fill:
				_combo_fill.bg_color = Color(1.0, 0.34, 0.16) if urgent else Color(1.0, 0.84, 0.22)
			var pulse := 0.72 + 0.28 * absf(sin(float(Time.get_ticks_msec()) * 0.016)) if urgent else 1.0
			combo_bar.modulate = Color(1.0, 1.0, 1.0, pulse)
	if parry_badge and parry_label:
		parry_badge.visible = parry_streak > 0
		if parry_badge.visible:
			parry_label.text = ("Parry x%d · %.1fs" if en else "Phản đòn x%d · %.1fs") % [parry_streak, maxf(0.0, parry_streak_t)]
	if ramen_badge and ramen_label:
		ramen_badge.visible = ramen_buff_t > 0.0
		if ramen_badge.visible:
			var r_fb := "Ramen Stamina · %.1fs" if en else "Thể lực Ramen · %.1fs"
			var r_fmt: String = loc_menu.tr_loc("HUD_RAMEN_BUFF", r_fb, lang_code) if (loc_menu and loc_menu.has_method("tr_loc")) else r_fb
			ramen_label.text = r_fmt % maxf(0.0, ramen_buff_t)
	if glide_badge and glide_label:
		glide_badge.visible = updraft_glide_t > 0.0
		if glide_badge.visible:
			glide_label.text = ("WIND GLIDE (%.1fs)" if en else "LƯỚT GIÓ (%.1fs)") % maxf(0.0, updraft_glide_t)
	if badge_row:
		badge_row.visible = (parry_badge != null and parry_badge.visible) or (ramen_badge != null and ramen_badge.visible) or (glide_badge != null and glide_badge.visible)
	if boss_panel:
		if boss_info.is_empty() or not visible:
			boss_panel.visible = false
		else:
			boss_panel.visible = true
			var is_p2 := bool(boss_info.get("phase2", false))
			var p2_tag := (" [PHASE 2]" if en else " [PHA 2]") if is_p2 else ""
			boss_name.text = "%s%s" % [str(boss_info["name"]), p2_tag]
			boss_name.add_theme_color_override("font_color", Color(1.0, 0.56, 0.26) if is_p2 else Color(1.0, 0.72, 0.90))
			boss_bar.max_value = float(boss_info["max_hp"])
			boss_bar.value = float(boss_info["hp"])
			var bb_fill := boss_bar.get_theme_stylebox("fill") as StyleBoxFlat
			if bb_fill:
				bb_fill.bg_color = Color(1.0, 0.34, 0.12) if is_p2 else Color(0.88, 0.22, 0.58)
			var st_val := float(boss_info.get("stance", 0.0))
			var st_max := maxf(1.0, float(boss_info.get("max_stance", 100.0)))
			var broken_t := float(boss_info.get("broken_t", 0.0))
			var grace_t := float(boss_info.get("stance_grace_t", 0.0))
			var flash_t := float(boss_info.get("stance_flash_t", 0.0))
			boss_stance_bar.max_value = st_max
			boss_stance_bar.value = st_val
			var bs_fill := boss_stance_bar.get_theme_stylebox("fill") as StyleBoxFlat
			var bp_style := boss_panel.get_theme_stylebox("panel") as StyleBoxFlat
			if broken_t > 0.0:
				var is_deep := bool(boss_info.get("deep_broken", false))
				if bs_fill:
					bs_fill.bg_color = EnemyManager.BOSS_STANCE_MAX_LOCK_COLOR if is_deep else Color(1.0, 0.82, 0.18)
				if bp_style:
					bp_style.border_color = Color(0.55, 0.90, 1.0, 0.98) if is_deep else Color(1.0, 0.86, 0.22, 0.95)
				boss_stance_label.text = (("DEEP BREAK · PUNISH! (%.1fs)" if is_deep else "STAGGERED · PUNISH! (%.1fs)") if en else ("PHÁ SÂU · KẾT LIỄU! (%.1fs)" if is_deep else "CHOÁNG · KẾT LIỄU! (%.1fs)")) % broken_t
				boss_stance_label.add_theme_color_override("font_color", Color(0.62, 0.96, 1.0) if is_deep else Color(1.0, 0.90, 0.28))
			elif grace_t > 0.0:
				var g_col := EnemyManager.compute_grace_bar_color(grace_t, 0.0)
				if bs_fill:
					bs_fill.bg_color = g_col
				if bp_style:
					bp_style.border_color = Color(g_col.r, g_col.g, g_col.b, 0.92)
				var st_fmt := ("GRACE (%.1fs) · Stance: %d / %d" if en else "MIỄN NHIỄM (%.1fs) · Thủ thế: %d / %d") % [grace_t, int(ceilf(st_val)), int(st_max)]
				boss_stance_label.text = (("ENRAGE · " if en else "CUỒNG NỘ · ") + st_fmt) if is_p2 else st_fmt
				var cue_w := clampf(1.0 - (grace_t / EnemyManager.BOSS_STANCE_GRACE_CUE_WIN), 0.0, 1.0) if grace_t <= EnemyManager.BOSS_STANCE_GRACE_CUE_WIN else 0.0
				boss_stance_label.add_theme_color_override("font_color", Color(0.82, 0.88, 0.96).lerp(Color(1.0, 0.94, 0.45), cue_w))
			else:
				var regen_active := bool(boss_info.get("stance_regen_active", false))
				var regen_delay := float(boss_info.get("stance_regen_delay", 0.0))
				var regen_stalled := is_p2 and flash_t <= 0.0 and not regen_active and regen_delay > 0.0 and st_val < st_max
				var max_locked := regen_stalled and regen_delay >= EnemyManager.BOSS_STANCE_MAX_LOCK_THRESHOLD
				if bs_fill:
					if flash_t <= 0.0 and max_locked:
						bs_fill.bg_color = EnemyManager.BOSS_STANCE_MAX_LOCK_COLOR
					elif flash_t <= 0.0 and regen_active:
						bs_fill.bg_color = Color(1.0, 0.72, 0.16)
					else:
						bs_fill.bg_color = EnemyManager.compute_grace_bar_color(0.0, flash_t)
				if bp_style:
					if flash_t > 0.0:
						bp_style.border_color = Color(1.0, 0.94, 0.36, 0.98)
					else:
						bp_style.border_color = Color(1.0, 0.38, 0.16, 0.95) if is_p2 else Color(0.94, 0.26, 0.36, 0.85)
				var st_fmt := ("Stance: %d / %d" if en else "Thủ thế: %d / %d") % [int(ceilf(st_val)), int(st_max)]
				var state_prefix := ""
				if flash_t > 0.0:
					state_prefix = "VULNERABLE! · " if en else "MỞ THẾ! · "
				elif regen_active:
					state_prefix = "REGEN · " if en else "HỒI THẾ · "
				elif max_locked:
					state_prefix = ("MAX LOCK (%.1fs) · " if en else "KHÓA TỐI ĐA (%.1fs) · ") % regen_delay
				elif regen_stalled:
					state_prefix = ("STALLED (%.1fs) · " if en else "KHỰNG (%.1fs) · ") % regen_delay
				boss_stance_label.text = (("ENRAGE · " if en else "CUỒNG NỘ · ") + state_prefix + st_fmt) if is_p2 else (state_prefix + st_fmt)
				var lbl_col := Color(1.0, 0.82, 0.48)
				if flash_t > 0.0:
					lbl_col = Color(1.0, 0.96, 0.42)
				elif regen_active:
					lbl_col = Color(1.0, 0.78, 0.26)
				elif regen_stalled:
					lbl_col = Color(0.68, 0.92, 1.0)
				elif is_p2:
					lbl_col = Color(1.0, 0.56, 0.24)
				boss_stance_label.add_theme_color_override("font_color", lbl_col)
	if hp_bar:
		hp_bar.max_value = max_hp; hp_bar.value = hp
		hp_label.text = "%d / %d" % [int(ceilf(hp)), int(max_hp)]
	if ck_bar:
		ck_bar.max_value = max_ck; ck_bar.value = ck
		ck_label.text = "%d / %d" % [int(floorf(ck)), int(max_ck)]
	if bijuu_bar:
		bijuu_bar.max_value = 100.0; bijuu_bar.value = bijuu_gauge
		bijuu_label.text = ("%.0fs" % bijuu_t) if bijuu_t > 0.0 else ("%d / 100" % int(bijuu_gauge))
	for k in skill_slots:
		var sl: Dictionary = skill_slots[k]
		var cd_val: float = cds.get(k, 0.0)
		var cost: int = sl["cost"]
		var cd_lbl: Label = sl["cd"]
		var pan: PanelContainer = sl["panel"]
		if k == "amaterasu" and lv < 4:
			cd_lbl.text = "Lock Lv.4" if en else "Khóa Lv.4"
			pan.modulate = Color(0.78, 0.82, 0.92, 0.95)
		elif k == "susanoo" and lv < 5:
			cd_lbl.text = "Lock Lv.5" if en else "Khóa Lv.5"
			pan.modulate = Color(0.78, 0.82, 0.92, 0.95)
		elif k == "bijuu" and lv < 3:
			cd_lbl.text = "Lock Lv.3" if en else "Khóa Lv.3"
			pan.modulate = Color(0.78, 0.82, 0.92, 0.95)
		elif k == "bijuu" and bijuu_t > 0.0:
			cd_lbl.text = "Bijuudama!" if en else "Bom Vĩ Thú!"
			pan.modulate = Color(1.0, 0.85, 0.6, 1.0)
		elif k == "bijuu" and bijuu_gauge >= 100.0:
			cd_lbl.text = "READY!" if en else "SẴN SÀNG!"
			pan.modulate = Color(1.0, 0.9, 0.7, 1.0)
		elif k == "bijuu":
			cd_lbl.text = "%d%%" % int(bijuu_gauge)
			pan.modulate = Color(0.85, 0.8, 0.75, 0.95)
		elif k == "chidori" and lv < 2:
			cd_lbl.text = "Lock Lv.2" if en else "Khóa Lv.2"
			pan.modulate = Color(0.78, 0.82, 0.92, 0.95)
		elif cd_val > 0.01:
			cd_lbl.text = ("%.2fs" if cd_val < 1.0 else "%.1fs") % cd_val
			pan.modulate = Color(0.58, 0.58, 0.65, 0.85)
		elif cost > 0 and ck < float(cost):
			cd_lbl.text = "Low CK" if en else "Thiếu"
			pan.modulate = Color(0.52, 0.56, 0.68, 0.80)
		else:
			cd_lbl.text = ("%dCK" % cost) if cost > 0 else ("Ready" if en else "Sẵn")
			pan.modulate = Color(1, 1, 1, 1)
	_wind_dash_cue = updraft_glide_t > 0.0 and wind_dash_ready
	_sync_ck_flash()

func flash_chakra_surge(dur: float = 0.4, shaved_keys: Array = []) -> void:
	_ck_flash_dur = maxf(dur, 0.01)
	_ck_flash_t = _ck_flash_dur
	_shaved_slots = shaved_keys.duplicate()
	_sync_ck_flash()

func reset_ck_flash() -> void:
	_ck_flash_t = 0.0
	_shaved_slots.clear()
	_sync_ck_flash()

func _sync_ck_flash() -> void:
	var w := clampf(_ck_flash_t / _ck_flash_dur, 0.0, 1.0) if _ck_flash_t > 0.0 else 0.0
	if is_instance_valid(ck_bar):
		var ck_fill := ck_bar.get_theme_stylebox("fill") as StyleBoxFlat
		if ck_fill:
			ck_fill.bg_color = CK_BASE_COLOR.lerp(CK_SURGE_COLOR, w)
	for k in skill_slots:
		var sl: Dictionary = skill_slots[k]
		var pan: PanelContainer = sl.get("panel")
		if not is_instance_valid(pan):
			continue
		var sb := pan.get_theme_stylebox("panel") as StyleBoxFlat
		if sb:
			var sw := w if (k in _shaved_slots) else (1.0 if (k == "dash" and _wind_dash_cue) else 0.0)
			sb.bg_color = SLOT_BASE_BG.lerp(SLOT_SURGE_BG, sw)
			sb.border_color = (sl["base_border"] as Color).lerp(CK_SURGE_COLOR, sw)

func _process(dt: float) -> void:
	if _ck_flash_t > 0.0:
		_ck_flash_t = maxf(0.0, _ck_flash_t - dt)
		if _ck_flash_t <= 0.0:
			_shaved_slots.clear()
		_sync_ck_flash()

func _exit_tree() -> void:
	_ck_flash_t = 0.0
	_shaved_slots.clear()
	_wind_dash_cue = false
	_last_stats.clear()

func set_visible_all(vis: bool) -> void:
	visible = vis
	if top_root:
		top_root.visible = vis
	if bl_root:
		bl_root.visible = vis
	if boss_panel and not vis:
		boss_panel.visible = false
	if fps_panel:
		fps_panel.visible = vis and fps_visible
	if fps_label:
		fps_label.visible = vis and fps_visible

func set_fps_visible(on: bool) -> void:
	fps_visible = on
	var show_now := on and visible
	if fps_panel:
		fps_panel.visible = show_now
	if fps_label:
		fps_label.visible = show_now

func _make_boss_progress(min_sz: Vector2, fill_c: Color, bg_c: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = min_sz
	b.show_percentage = false
	var sbg := StyleBoxFlat.new(); sbg.bg_color = bg_c; sbg.set_corner_radius_all(3)
	var sfg := StyleBoxFlat.new(); sfg.bg_color = fill_c; sfg.set_corner_radius_all(3)
	b.add_theme_stylebox_override("background", sbg)
	b.add_theme_stylebox_override("fill", sfg)
	return b

func _make_pill_badge(bg: Color, border: Color, font_col: Color) -> Dictionary:
	var box := _make_box(bg, border, 6)
	var st := box.get_theme_stylebox("panel") as StyleBoxFlat
	st.content_margin_left = 7; st.content_margin_right = 7
	st.content_margin_top = 1; st.content_margin_bottom = 1
	box.visible = false
	var lbl := Label.new()
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", font_col)
	box.add_child(lbl)
	return {"panel": box, "lbl": lbl}

func _make_box(bg: Color, border: Color, rad: int) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = bg; s.border_color = border
	s.set_border_width_all(1); s.set_corner_radius_all(rad)
	s.content_margin_left = 10; s.content_margin_right = 10
	s.content_margin_top = 6; s.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func _make_stat_bar(tag: String, fill_c: Color, bg_c: Color) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var t_lbl := Label.new()
	t_lbl.custom_minimum_size = Vector2(24, 0)
	t_lbl.add_theme_font_size_override("font_size", 12)
	t_lbl.text = tag
	row.add_child(t_lbl)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(200, 16)
	bar.show_percentage = false
	var sb_bg := StyleBoxFlat.new(); sb_bg.bg_color = bg_c; sb_bg.set_corner_radius_all(4)
	var sb_fg := StyleBoxFlat.new(); sb_fg.bg_color = fill_c; sb_fg.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", sb_bg)
	bar.add_theme_stylebox_override("fill", sb_fg)
	row.add_child(bar)

	var v_lbl := Label.new()
	v_lbl.custom_minimum_size = Vector2(64, 0)
	v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v_lbl.add_theme_font_size_override("font_size", 11)
	row.add_child(v_lbl)
	return {"root": row, "bar": bar, "lbl": v_lbl}

func _make_skill_slot(key_txt: String, vi_txt: String, en_txt: String, col: Color, cost: int) -> Dictionary:
	var base_border := col * Color(1, 1, 1, 0.72)
	var p := _make_box(SLOT_BASE_BG, base_border, 6)
	p.custom_minimum_size = Vector2(58, 48)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	p.add_child(vb)

	var top := Label.new()
	top.text = "[%s] %s" % [key_txt, vi_txt]
	top.add_theme_font_size_override("font_size", 10)
	top.add_theme_color_override("font_color", col)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(top)

	var cd := Label.new()
	cd.text = "Sẵn"
	cd.add_theme_font_size_override("font_size", 10)
	cd.add_theme_color_override("font_color", Color(0.78, 0.84, 0.94))
	cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(cd)
	return {"panel": p, "cd": cd, "top": top, "key": key_txt, "vi": vi_txt, "en": en_txt, "cost": cost, "base_border": base_border}
