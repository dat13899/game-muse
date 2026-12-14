extends Control

const MINIMAP_ZOOM_TACTICAL := 210.0
const MINIMAP_ZOOM_DISTRICT := 420.0
## Extracted from mission_system.gd (MinimapCanvas).

signal ping_requested(local_pos: Vector2)

var tex: Texture2D
var half_extent := 600.0
var p_xz := Vector2.ZERO
var p_dir := Vector2(0.0, -1.0)
var view_radius_m := 210.0
var scrolls_ref: Array = []
var landmarks_ref: Array = []
var enemies_ref: Array[Vector2] = []
var enemy_markers_ref: Array[Dictionary] = []
var updraft_positions_ref: Array[Vector3] = []
var ramen_pos := Vector3.ZERO
var has_ramen := false
var waypoint_pos := Vector3.ZERO
var has_waypoint := false
var p_y := 0.0
var owner_ms: Node = null
var nearest_label := ""
var radar_pings: Array[Dictionary] = []
var hover_active := false
var hover_local := Vector2.ZERO
var zoom_badge_hovered := false
var lang_code := "vi"
var loc_menu: Node = null
var radar_filter := "all"
const MAX_RADAR_PINGS := 8
const HOVER_SNAP_RADIUS_PX := 12.0
const ROOF_Y_THRESHOLD := 3.5
const RADAR_DIM_ALPHA := 0.28
const ZOOM_BADGE_RECT := Rect2(5.0, 5.0, 38.0, 16.0)

func _ready() -> void:
	mouse_exited.connect(clear_hover)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_VISIBILITY_CHANGED:
		if not is_visible_in_tree() or (is_inside_tree() and get_tree().paused):
			clear_hover()

func clear_hover() -> void:
	if not hover_active and not zoom_badge_hovered:
		return
	hover_active = false
	zoom_badge_hovered = false
	queue_redraw()

func _tr_snap(key: String, fb: String) -> String:
	if loc_menu and is_instance_valid(loc_menu) and loc_menu.has_method("tr_loc"):
		return str(loc_menu.tr_loc(key, fb, lang_code))
	return fb

func get_marker_alpha(cat: String) -> float:
	if radar_filter == "all" or cat == radar_filter:
		return 1.0
	return RADAR_DIM_ALPHA

func is_marker_highlighted(cat: String) -> bool:
	return radar_filter != "all" and cat == radar_filter

func _str_w(txt: String, font: Font) -> float:
	return font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x if font else float(txt.length()) * 6.5

func _format_snap_label(raw_name: String, dist_m: int, font: Font, max_w: float = 152.0, is_roof: bool = false) -> String:
	var roof_tag := _tr_snap("MINIMAP_ROOF_TAG", "(Roof)" if lang_code == "en" else "(Nóc)")
	var suffix := (" %s ~%dm" % [roof_tag, dist_m]) if is_roof else (" ~%dm" % dist_m)
	var clean := raw_name.strip_edges()
	if clean == "":
		return ("%s ~%dm" % [roof_tag, dist_m]) if is_roof else ("~%dm" % dist_m)
	var full := "%s%s" % [clean, suffix]
	if _str_w(full, font) <= max_w and (font != null or clean.length() <= 18):
		return full
	var cut := mini(clean.length() - 1, 16 if font == null else clean.length() - 1)
	while cut > 3:
		var cand := "%s...%s" % [clean.substr(0, cut).strip_edges(), suffix]
		if _str_w(cand, font) <= max_w:
			return cand
		cut -= 1
	return "%s...%s" % [clean.substr(0, mini(3, clean.length())), suffix]

func _make_snap_result(kind: String, label_name: String, local_pt: Vector2, world_pos: Vector3, col: Color, px_dist: float, is_roof: bool = false) -> Dictionary:
	var d_m := int(roundf(p_xz.distance_to(Vector2(world_pos.x, world_pos.z))))
	return {
		"snap_active": true,
		"kind": kind,
		"name": label_name,
		"local": local_pt,
		"world": world_pos,
		"dist_m": d_m,
		"color": col,
		"px_dist": px_dist,
		"is_roof": is_roof or world_pos.y >= ROOF_Y_THRESHOLD,
	}

func get_marker_elev_badge(target_y: float, tactical_only: bool = true) -> String:
	if tactical_only and view_radius_m > 300.0:
		return ""
	if owner_ms and owner_ms.has_method("get_elevation_suffix"):
		return str(owner_ms.get_elevation_suffix(target_y, p_y)).strip_edges()
	var dy := target_y - p_y
	if dy >= ROOF_Y_THRESHOLD:
		return "▲"
	if dy <= -ROOF_Y_THRESHOLD:
		return "▼"
	return ""

func get_waypoint_minimap_badge() -> String:
	if not has_waypoint:
		return ""
	return get_marker_elev_badge(waypoint_pos.y, false)

func _draw_elev_triangle(p_pos: Vector2, badge: String, col: Color) -> void:
	if badge == "":
		return
	var ep := get_waypoint_elev_pos(p_pos)
	var s_dir := -1.0 if badge == "▲" else 1.0
	draw_colored_polygon(PackedVector2Array([
		ep + Vector2(0.0, 4.5 * s_dir), ep + Vector2(4.5, -3.5 * s_dir), ep + Vector2(-4.5, -3.5 * s_dir)
	]), Color(0.03, 0.16, 0.24, 0.96))
	draw_colored_polygon(PackedVector2Array([
		ep + Vector2(0.0, 2.8 * s_dir), ep + Vector2(3.0, -2.3 * s_dir), ep + Vector2(-3.0, -2.3 * s_dir)
	]), col)

func get_waypoint_elev_pos(wp_pt: Vector2) -> Vector2:
	var sz := size
	var p := wp_pt + Vector2(12.0, 0.0)
	if p.x + 4.5 > sz.x - 5.0:
		p = wp_pt + Vector2(-12.0, 0.0)
	if p.x - 4.5 < 43.0 and p.y - 4.5 < 22.0:
		p = wp_pt + Vector2(12.0, 0.0)
		if p.x - 4.5 < 43.0 and p.y - 4.5 < 22.0:
			p = Vector2(p.x, maxf(25.5, wp_pt.y + 12.0))
	p.x = clampf(p.x, 7.0, maxf(7.0, sz.x - 7.0))
	p.y = clampf(p.y, 7.0, maxf(7.0, sz.y - 7.0))
	return p

func get_hover_snap(local_pos: Vector2) -> Dictionary:
	if has_ramen:
		var r_proj := world_to_minimap(Vector2(ramen_pos.x, ramen_pos.z))
		var r_pt: Vector2 = r_proj["pos"] if bool(r_proj["inside"]) else r_proj["clamped"]
		var r_px := local_pos.distance_to(r_pt)
		if r_px <= HOVER_SNAP_RADIUS_PX:
			return _make_snap_result("ramen", _tr_snap("MINIMAP_SNAP_ICHIRAKU", "Ichiraku"), r_pt, ramen_pos, Color(1.0, 0.72, 0.22, 0.96), r_px, ramen_pos.y >= ROOF_Y_THRESHOLD)

	var best_boss_px := HOVER_SNAP_RADIUS_PX + 0.001
	var best_boss: Dictionary = {}
	for item in enemy_markers_ref:
		if not bool(item.get("is_boss", false)):
			continue
		var ep: Vector2 = item.get("pos", Vector2.ZERO)
		var proj := world_to_minimap(ep)
		if not bool(proj["inside"]):
			continue
		var pt: Vector2 = proj["pos"]
		var px := local_pos.distance_to(pt)
		if px <= HOVER_SNAP_RADIUS_PX and px < best_boss_px:
			best_boss_px = px
			var b_title := str(item.get("title", "")).strip_edges()
			if b_title == "":
				b_title = _tr_snap("MINIMAP_SNAP_BOSS", "Boss" if lang_code == "en" else "Thủ Lĩnh")
			var b_col := Color(1.0, 0.62, 0.16, 0.96) if bool(item.get("phase2", false)) else Color(1.0, 0.34, 0.30, 0.96)
			var b_y := float(item.get("y", 0.3))
			best_boss = _make_snap_result("boss", b_title, pt, Vector3(ep.x, b_y, ep.y), b_col, px, b_y >= ROOF_Y_THRESHOLD)
	if not best_boss.is_empty():
		return best_boss

	var best_up_px := HOVER_SNAP_RADIUS_PX + 0.001
	var best_up: Dictionary = {}
	var up_name := _tr_snap("MINIMAP_SNAP_UPDRAFT", "Updraft Pad" if lang_code == "en" else "Luồng Phong Độn")
	for upos in updraft_positions_ref:
		var proj := world_to_minimap(Vector2(upos.x, upos.z))
		var pt: Vector2 = proj["pos"] if bool(proj["inside"]) else proj["clamped"]
		var px := local_pos.distance_to(pt)
		if px <= HOVER_SNAP_RADIUS_PX and px < best_up_px:
			best_up_px = px
			best_up = _make_snap_result("updraft", up_name, pt, upos, Color(0.22, 0.96, 1.0, 0.96), px, upos.y >= ROOF_Y_THRESHOLD)
	if not best_up.is_empty() and best_up_px <= 5.0:
		return best_up

	var best_scroll_px := HOVER_SNAP_RADIUS_PX + 0.001
	var best_scroll: Dictionary = {}
	var s_name := _tr_snap("MINIMAP_SNAP_SCROLL", "Scroll" if lang_code == "en" else "Bí Kíp")
	for s in scrolls_ref:
		if bool(s.get("done", false)):
			continue
		var spos: Vector3 = s["pos"]
		var proj := world_to_minimap(Vector2(spos.x, spos.z))
		if not bool(proj["inside"]):
			continue
		var pt: Vector2 = proj["pos"]
		var px := local_pos.distance_to(pt)
		if px <= HOVER_SNAP_RADIUS_PX and px < best_scroll_px:
			best_scroll_px = px
			var s_roof := bool(s.get("rooftop", false)) or spos.y >= ROOF_Y_THRESHOLD
			best_scroll = _make_snap_result("scroll", s_name, pt, spos, Color(1.0, 0.86, 0.24, 0.96), px, s_roof)
	if not best_scroll.is_empty():
		return best_scroll

	var best_lm_px := HOVER_SNAP_RADIUS_PX + 0.001
	var best_lm: Dictionary = {}
	for lm in landmarks_ref:
		if bool(lm.get("done", false)):
			continue
		var lpos: Vector3 = lm["pos"]
		var proj := world_to_minimap(Vector2(lpos.x, lpos.z))
		if not bool(proj["inside"]):
			continue
		var pt: Vector2 = proj["pos"]
		var px := local_pos.distance_to(pt)
		if px <= HOVER_SNAP_RADIUS_PX and px < best_lm_px:
			best_lm_px = px
			var lm_name := str(lm.get("name", "")).strip_edges()
			if lm_name == "":
				lm_name = _tr_snap("MINIMAP_SNAP_LANDMARK", "Landmark" if lang_code == "en" else "Địa danh")
			var lm_roof := bool(lm.get("rooftop", false)) or lpos.y >= ROOF_Y_THRESHOLD
			best_lm = _make_snap_result("landmark", lm_name, pt, lpos, Color(0.24, 0.94, 1.0, 0.96), px, lm_roof)
	if not best_lm.is_empty():
		return best_lm

	if not best_up.is_empty():
		return best_up

	var w := minimap_to_world(local_pos)
	return {
		"snap_active": false,
		"kind": "",
		"name": "",
		"local": local_pos,
		"world": w,
		"dist_m": int(roundf(p_xz.distance_to(Vector2(w.x, w.z)))),
		"color": Color(0.18, 0.94, 1.0, 0.88),
		"is_roof": false,
	}

func is_hover_visible() -> bool:
	return hover_active and is_visible_in_tree() and (not is_inside_tree() or not get_tree().paused)

func get_hover_hint_text() -> String:
	return _tr_snap("MINIMAP_RMB_HINT", "[RMB] WP · [MMB] Zoom" if lang_code == "en" else "[P] Hẹn · [G] Zoom")

func get_hover_hint_rect(font_override: Font = null) -> Rect2:
	var font := font_override
	if font == null:
		font = get_theme_default_font() if is_inside_tree() else ThemeDB.fallback_font
		if font == null:
			font = ThemeDB.fallback_font
	var txt := get_hover_hint_text()
	var txt_w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x if font else float(txt.length()) * 5.8
	var box_w := minf(maxf(44.0, txt_w + 10.0), maxf(44.0, size.x - 10.0))
	var box_h := 14.0
	return Rect2(Vector2(5.0, maxf(22.0, size.y - 5.0 - box_h)), Vector2(box_w, box_h))

func get_hover_hint_info(font_override: Font = null) -> Dictionary:
	return {
		"active": is_hover_visible(),
		"text": get_hover_hint_text(),
		"rect": get_hover_hint_rect(font_override),
	}

func is_zoom_badge_hint_visible() -> bool:
	return zoom_badge_hovered and is_visible_in_tree() and (not is_inside_tree() or not get_tree().paused)

func get_zoom_badge_hint_text() -> String:
	return _tr_snap("MINIMAP_ZOOM_BADGE_HINT", "[LMB/Wheel] 210↔420" if lang_code == "en" else "[Click/Cuộn] 210↔420")

func get_zoom_badge_hint_info(font_override: Font = null) -> Dictionary:
	var font := font_override
	if font == null:
		font = get_theme_default_font() if is_inside_tree() else ThemeDB.fallback_font
		if font == null:
			font = ThemeDB.fallback_font
	var txt := get_zoom_badge_hint_text()
	var txt_w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x if font else float(txt.length()) * 5.6
	var bx := ZOOM_BADGE_RECT.end.x + 4.0
	var by := ZOOM_BADGE_RECT.position.y + 1.0
	var bh := 14.0
	var max_w := maxf(44.0, size.x - 5.0 - bx)
	var bw := minf(maxf(44.0, txt_w + 10.0), max_w)
	return {
		"active": is_zoom_badge_hint_visible(),
		"text": txt,
		"rect": Rect2(Vector2(bx, by), Vector2(bw, bh)),
	}

func get_hover_info(font_override: Font = null) -> Dictionary:
	var snap := get_hover_snap(hover_local)
	var is_snap := bool(snap["snap_active"])
	var is_roof := is_snap and bool(snap.get("is_roof", false))
	var dist_m := int(snap["dist_m"])
	var font := font_override
	if font == null:
		font = get_theme_default_font() if is_inside_tree() else ThemeDB.fallback_font
		if font == null:
			font = ThemeDB.fallback_font
	var lbl := _format_snap_label(str(snap["name"]), dist_m, font, 152.0, is_roof) if is_snap else ("~%dm" % dist_m)
	return {
		"active": hover_active,
		"local": snap["local"],
		"raw_local": hover_local,
		"world": snap["world"],
		"dist_m": dist_m,
		"label": lbl,
		"snap_active": is_snap,
		"snap_kind": snap["kind"],
		"snap_name": snap["name"],
		"accent_col": snap["color"],
		"is_roof": is_roof,
	}

func get_hover_label_rect(font: Font, h_txt: String, anchor_pos: Vector2 = Vector2(-1.0, -1.0)) -> Rect2:
	var sz := size
	var anchor := hover_local if anchor_pos.x < 0.0 else anchor_pos
	var txt_w := _str_w(h_txt, font)
	var box_w := minf(maxf(30.0, sz.x - 10.0), maxf(30.0, txt_w + 10.0))
	var box_h := 15.0
	var bx := anchor.x + 10.0
	if bx + box_w > sz.x - 5.0:
		bx = anchor.x - 10.0 - box_w
	var by := anchor.y - 17.0
	if by < 5.0:
		by = anchor.y + 8.0
	bx = clampf(bx, 5.0, maxf(5.0, sz.x - 5.0 - box_w))
	if bx < 43.0 and by < 22.0:
		by = 22.0
	var hint_r := get_hover_hint_rect(font)
	if Rect2(Vector2(bx, by), Vector2(box_w, box_h)).intersects(hint_r):
		by = maxf(22.0, hint_r.position.y - box_h - 2.0)
	by = clampf(by, 5.0, maxf(5.0, sz.y - 5.0 - box_h))
	return Rect2(Vector2(bx, by), Vector2(box_w, box_h))

func trigger_radar_ping(world_pos: Vector3, color: Color = Color(1.0, 0.46, 0.12), duration: float = 1.6) -> void:
	if duration <= 0.0:
		return
	if radar_pings.size() >= MAX_RADAR_PINGS:
		radar_pings.pop_front()
	radar_pings.append({
		"xz": Vector2(world_pos.x, world_pos.z),
		"color": color,
		"t": 0.0,
		"duration": duration,
	})
	queue_redraw()

func clear_radar_pings() -> void:
	if radar_pings.is_empty() and not hover_active and not zoom_badge_hovered:
		return
	radar_pings.clear()
	hover_active = false
	zoom_badge_hovered = false
	queue_redraw()

func get_ping_radius(ping: Dictionary) -> float:
	var dur := maxf(0.001, float(ping.get("duration", 1.6)))
	var u := clampf(float(ping.get("t", 0.0)) / dur, 0.0, 1.0)
	return lerpf(6.0, 34.0, 1.0 - pow(1.0 - u, 2.0))

func _process(delta: float) -> void:
	if radar_pings.is_empty():
		return
	var alive: Array[Dictionary] = []
	for rp in radar_pings:
		var nt := float(rp["t"]) + delta
		if nt < float(rp["duration"]):
			rp["t"] = nt
			alive.append(rp)
	radar_pings = alive
	queue_redraw()

func get_px_per_m() -> float:
	return (size.x * 0.5 - 5.0) / view_radius_m

func get_half_box() -> float:
	return size.x * 0.5 - 8.0

func world_to_minimap(world_xz: Vector2) -> Dictionary:
	var px_per_m := get_px_per_m()
	var hb := get_half_box()
	var center := size * 0.5
	var rel := (world_xz - p_xz) * px_per_m
	var inside := absf(rel.x) <= hb and absf(rel.y) <= hb
	var clamped_rel := rel
	if not inside:
		var max_c := maxf(absf(rel.x), absf(rel.y))
		clamped_rel = rel * (hb / maxf(0.001, max_c))
	return {
		"pos": center + rel,
		"clamped": center + clamped_rel,
		"rel": rel,
		"inside": inside,
		"dist_m": rel.length() / maxf(0.001, px_per_m),
	}

func minimap_to_world(local_pos: Vector2) -> Vector3:
	var px_per_m := maxf(0.001, get_px_per_m())
	var center := size * 0.5
	var world_xz := p_xz + (local_pos - center) / px_per_m
	return Vector3(world_xz.x, 0.3, world_xz.y)

func _gui_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		clear_hover()
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if Rect2(Vector2.ZERO, size).has_point(mm.position):
			var in_badge := ZOOM_BADGE_RECT.has_point(mm.position)
			zoom_badge_hovered = in_badge
			hover_local = mm.position
			hover_active = not in_badge
			queue_redraw()
		else:
			clear_hover()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and ZOOM_BADGE_RECT.has_point(mb.position):
			if owner_ms and owner_ms.has_method("toggle_minimap_zoom"):
				owner_ms.toggle_minimap_zoom()
			accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
			ping_requested.emit(mb.position)
			accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_MIDDLE:
			if owner_ms and owner_ms.has_method("toggle_minimap_zoom"):
				owner_ms.toggle_minimap_zoom()
			accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			if owner_ms and owner_ms.has_method("set_minimap_zoom"):
				owner_ms.set_minimap_zoom(MINIMAP_ZOOM_TACTICAL)
			accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if owner_ms and owner_ms.has_method("set_minimap_zoom"):
				owner_ms.set_minimap_zoom(MINIMAP_ZOOM_DISTRICT)
			accept_event()

func _draw() -> void:
	var sz := size
	var center := sz * 0.5

	# Framed square radar bezel so map tiles fill cleanly edge-to-edge
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.08, 0.10, 0.15, 0.90), true)
	draw_rect(Rect2(Vector2(3, 3), sz - Vector2(6, 6)), Color(0.90, 0.88, 0.82, 0.96), true)

	if tex:
		var tex_sz := tex.get_size()
		var world_span := half_extent * 2.0
		var uv_span := (view_radius_m * 2.0) / world_span * tex_sz.x
		var px_center := Vector2(
			(p_xz.x + half_extent) / world_span * tex_sz.x,
			(p_xz.y + half_extent) / world_span * tex_sz.y
		)
		var src_rect := Rect2(px_center - Vector2(uv_span * 0.5, uv_span * 0.5), Vector2(uv_span, uv_span))
		var dst_full := Rect2(Vector2(3, 3), sz - Vector2(6, 6))
		var clipped_src := src_rect.intersection(Rect2(Vector2.ZERO, tex_sz))
		if clipped_src.has_area():
			var sx := (clipped_src.position.x - src_rect.position.x) / maxf(0.001, src_rect.size.x)
			var sy := (clipped_src.position.y - src_rect.position.y) / maxf(0.001, src_rect.size.y)
			var sw := clipped_src.size.x / maxf(0.001, src_rect.size.x)
			var sh := clipped_src.size.y / maxf(0.001, src_rect.size.y)
			var clipped_dst := Rect2(
				dst_full.position + Vector2(sx * dst_full.size.x, sy * dst_full.size.y),
				Vector2(sw * dst_full.size.x, sh * dst_full.size.y)
			)
			draw_texture_rect_region(tex, clipped_dst, clipped_src, Color(1, 1, 1, 0.94))

	draw_rect(Rect2(Vector2(2, 2), sz - Vector2(4, 4)), Color(0.95, 0.62, 0.22, 0.92), false, 2.0)

	var best_dist := 1e9
	var best_rel := Vector2.ZERO
	var best_col := Color(0.20, 0.85, 1.0)
	var half_box := get_half_box()

	var sa := get_marker_alpha("scroll")
	var s_hi := is_marker_highlighted("scroll")
	for s in scrolls_ref:
		if s["done"]:
			continue
		var proj := world_to_minimap(Vector2(s["pos"].x, s["pos"].z))
		var d_m: float = proj["dist_m"]
		if d_m < best_dist:
			best_dist = d_m; best_rel = proj["rel"]; best_col = Color(1.0, 0.82, 0.18)
		if proj["inside"]:
			var pt: Vector2 = proj["pos"]
			if s_hi:
				draw_arc(pt, 7.2, 0.0, TAU, 24, Color(1.0, 0.96, 0.48, 0.96), 1.6, true)
			draw_circle(pt, 4.8, Color(0.15, 0.10, 0.04, sa))
			draw_circle(pt, 3.4, Color(1.0, 0.84, 0.20, sa))
			_draw_elev_triangle(pt, get_marker_elev_badge(s["pos"].y, true), Color(1.0, 0.84, 0.20, sa))

	var la := get_marker_alpha("landmark")
	for lm in landmarks_ref:
		if lm["done"]:
			continue
		var proj := world_to_minimap(Vector2(lm["pos"].x, lm["pos"].z))
		var d_m: float = proj["dist_m"]
		if d_m < best_dist:
			best_dist = d_m; best_rel = proj["rel"]; best_col = Color(0.18, 0.88, 1.0)
		if proj["inside"]:
			var pt: Vector2 = proj["pos"]
			draw_circle(pt, 6.2, Color(0.05, 0.25, 0.35, 0.75 * la))
			draw_circle(pt, 4.2, Color(0.22, 0.92, 1.0, la))
			_draw_elev_triangle(pt, get_marker_elev_badge(lm["pos"].y, true), Color(0.22, 0.92, 1.0, la))

	var e_items: Array[Dictionary] = enemy_markers_ref
	if e_items.is_empty() and not enemies_ref.is_empty():
		var fb_items: Array[Dictionary] = []
		for ep in enemies_ref:
			fb_items.append({"pos": ep, "is_boss": false, "phase2": false})
		e_items = fb_items
	var all_goals_done := scrolls_ref.all(func(x): return x["done"]) and landmarks_ref.all(func(x): return x["done"])
	var best_boss_dist := 1e9
	var boss_draws: Array[Dictionary] = []
	var ea := get_marker_alpha("enemy")
	var ba := get_marker_alpha("boss")
	var b_hi := is_marker_highlighted("boss")
	for item in e_items:
		var ep: Vector2 = item.get("pos", Vector2.ZERO)
		var is_b := bool(item.get("is_boss", false))
		var p2 := bool(item.get("phase2", false))
		var proj := world_to_minimap(ep)
		var d_m: float = proj["dist_m"]
		if all_goals_done:
			if is_b and d_m < best_boss_dist:
				best_boss_dist = d_m
				best_dist = d_m; best_rel = proj["rel"]
				best_col = Color(1.0, 0.68, 0.14) if p2 else Color(1.0, 0.26, 0.26)
			elif best_boss_dist > 1e8 and (best_dist > 1e8 or d_m < best_dist):
				best_dist = d_m; best_rel = proj["rel"]; best_col = Color(0.98, 0.28, 0.26)
		if proj["inside"]:
			var pt: Vector2 = proj["pos"]
			if is_b:
				boss_draws.append({"pt": pt, "phase2": p2, "y": float(item.get("y", 0.3))})
			else:
				draw_circle(pt, 3.8, Color(0.18, 0.04, 0.05, ea))
				draw_circle(pt, 2.7, Color(0.95, 0.24, 0.22, ea))
	if not boss_draws.is_empty():
		var t_ms := Time.get_ticks_msec()
		for bd in boss_draws:
			var pt: Vector2 = bd["pt"]
			var p2: bool = bd["phase2"]
			var pulse := 0.5 + 0.5 * sin(float(t_ms) * (0.009 if p2 else 0.006))
			if b_hi:
				draw_arc(pt, 12.8, 0.0, TAU, 28, Color(1.0, 0.92, 0.35, 0.95), 1.8, true)
			if p2:
				draw_arc(pt, lerpf(8.5, 11.4, pulse), 0.0, TAU, 28, Color(1.0, 0.56, 0.06, lerpf(0.96, 0.64, pulse) * ba), 2.4, true)
				draw_arc(pt, 6.2, 0.0, TAU, 24, Color(1.0, 0.94, 0.28, 0.98 * ba), 1.8, true)
				draw_circle(pt, 4.8, Color(0.24, 0.04, 0.02, ba))
				draw_circle(pt, 3.5, Color(1.0, 0.22, 0.14, ba))
			else:
				draw_arc(pt, lerpf(7.5, 10.4, pulse), 0.0, TAU, 24, Color(1.0, 0.24, 0.24, lerpf(0.92, 0.56, pulse) * ba), 2.0, true)
				draw_arc(pt, 5.6, 0.0, TAU, 24, Color(1.0, 0.96, 0.94, 0.94 * ba), 1.4, true)
				draw_circle(pt, 4.6, Color(0.20, 0.03, 0.04, ba))
				draw_circle(pt, 3.3, Color(0.98, 0.20, 0.22, ba))
			_draw_elev_triangle(pt, get_marker_elev_badge(float(bd["y"]), true), Color(1.0, 0.68, 0.14, ba) if p2 else Color(1.0, 0.26, 0.26, ba))

	for rp in radar_pings:
		var dur := maxf(0.001, float(rp["duration"]))
		var u := clampf(float(rp["t"]) / dur, 0.0, 1.0)
		var r_proj := world_to_minimap(rp["xz"])
		var pt: Vector2 = r_proj["pos"] if r_proj["inside"] else r_proj["clamped"]
		var col: Color = rp["color"]
		draw_arc(pt, get_ping_radius(rp), 0.0, TAU, 32, Color(col.r, col.g, col.b, (1.0 - u) * 0.94), 2.4, true)
		if u > 0.18:
			var u2 := clampf((u - 0.18) / 0.82, 0.0, 1.0)
			var r2 := lerpf(6.0, 26.0, 1.0 - pow(1.0 - u2, 2.0))
			var inner_col := col.lightened(0.40)
			draw_arc(pt, r2, 0.0, TAU, 28, Color(inner_col.r, inner_col.g, inner_col.b, (1.0 - u2) * 0.80), 1.6, true)

	var font := get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font

	for upos in updraft_positions_ref:
		var u_proj := world_to_minimap(Vector2(upos.x, upos.z))
		var u_inside := bool(u_proj["inside"])
		var u_pt: Vector2 = u_proj["pos"] if u_inside else u_proj["clamped"]
		var u_alpha := 0.95 if u_inside else 0.72
		draw_colored_polygon(PackedVector2Array([
			u_pt + Vector2(0.0, -5.6), u_pt + Vector2(4.6, 1.0),
			u_pt + Vector2(0.0, 4.6), u_pt + Vector2(-4.6, 1.0)
		]), Color(0.03, 0.16, 0.24, 0.92 * u_alpha))
		draw_colored_polygon(PackedVector2Array([
			u_pt + Vector2(0.0, -4.0), u_pt + Vector2(3.1, 0.8),
			u_pt + Vector2(0.0, 3.0), u_pt + Vector2(-3.1, 0.8)
		]), Color(0.22, 0.96, 1.0, u_alpha))
		if u_inside:
			_draw_elev_triangle(u_pt, get_marker_elev_badge(upos.y, true), Color(0.22, 0.96, 1.0, u_alpha))

	if has_ramen:
		var ra := get_marker_alpha("ramen")
		var r_proj := world_to_minimap(Vector2(ramen_pos.x, ramen_pos.z))
		var r_pt: Vector2 = r_proj["pos"] if r_proj["inside"] else r_proj["clamped"]
		if is_marker_highlighted("ramen"):
			draw_arc(r_pt, 9.6, 0.0, TAU, 24, Color(1.0, 0.86, 0.32, 0.96), 1.8, true)
		draw_rect(Rect2(r_pt - Vector2(6.5, 6.5), Vector2(13.0, 13.0)), Color(0.16, 0.07, 0.02, 0.96 * ra), true)
		draw_rect(Rect2(r_pt - Vector2(5.5, 5.5), Vector2(11.0, 11.0)), Color(0.96, 0.48, 0.10, ra), true)
		draw_rect(Rect2(r_pt - Vector2(5.5, 5.5), Vector2(11.0, 11.0)), Color(1.0, 0.90, 0.36, 0.95 * ra), false, 1.0)
		if font:
			draw_string(font, r_pt + Vector2(-5.5, 3.8), "R", HORIZONTAL_ALIGNMENT_CENTER, 11.0, 10, Color(1.0, 0.98, 0.90, ra))

	if has_waypoint:
		var wp_proj := world_to_minimap(Vector2(waypoint_pos.x, waypoint_pos.z))
		var wp_pt: Vector2 = wp_proj["pos"] if wp_proj["inside"] else wp_proj["clamped"]
		draw_colored_polygon(PackedVector2Array([
			wp_pt + Vector2(0.0, -7.5), wp_pt + Vector2(7.5, 0.0),
			wp_pt + Vector2(0.0, 7.5), wp_pt + Vector2(-7.5, 0.0)
		]), Color(0.03, 0.16, 0.24, 0.96))
		draw_colored_polygon(PackedVector2Array([
			wp_pt + Vector2(0.0, -5.2), wp_pt + Vector2(5.2, 0.0),
			wp_pt + Vector2(0.0, 5.2), wp_pt + Vector2(-5.2, 0.0)
		]), Color(0.14, 0.96, 1.0))
		_draw_elev_triangle(wp_pt, get_waypoint_minimap_badge(), Color(0.14, 0.96, 1.0))

	# Edge compass arrow if nearest active objective is outside minimap box
	if best_dist < 1e8 and (absf(best_rel.x) > half_box or absf(best_rel.y) > half_box):
		var dvec := best_rel.normalized()
		var max_c := maxf(absf(dvec.x), absf(dvec.y))
		var tip := center + dvec * ((sz.x * 0.5 - 4.0) / maxf(0.001, max_c))
		var perp := Vector2(-dvec.y, dvec.x)
		var tri := PackedVector2Array([tip, tip - dvec * 10.0 + perp * 5.5, tip - dvec * 10.0 - perp * 5.5])
		draw_colored_polygon(tri, best_col)

	# Player directional arrow at center (orange Naruto chevron)
	var f := p_dir.normalized() if p_dir.length_squared() > 0.001 else Vector2(0.0, -1.0)
	var pr := Vector2(-f.y, f.x)
	var p_tri := PackedVector2Array([center + f * 8.5, center - f * 5.5 + pr * 5.5, center - f * 2.8, center - f * 5.5 - pr * 5.5])
	draw_colored_polygon(p_tri, Color(0.98, 0.48, 0.14))

	if font:
		var z_txt := "%dm" % int(roundf(view_radius_m))
		var z_col := Color(0.22, 0.96, 1.0, 0.98) if zoom_badge_hovered else (Color(0.22, 0.88, 1.0, 0.72) if view_radius_m > 300.0 else Color(0.95, 0.62, 0.22, 0.72))
		var z_bg := Color(0.08, 0.14, 0.22, 0.94) if zoom_badge_hovered else Color(0.06, 0.08, 0.13, 0.84)
		draw_rect(ZOOM_BADGE_RECT, z_bg, true)
		draw_rect(ZOOM_BADGE_RECT, z_col, false, 1.5 if zoom_badge_hovered else 1.0)
		draw_string(font, Vector2(ZOOM_BADGE_RECT.position.x + 1.0, ZOOM_BADGE_RECT.position.y + 11.5), z_txt, HORIZONTAL_ALIGNMENT_CENTER, ZOOM_BADGE_RECT.size.x - 2.0, 10, Color(0.96, 0.99, 1.0) if zoom_badge_hovered else Color(0.92, 0.97, 1.0))
		if is_zoom_badge_hint_visible():
			var zb_info := get_zoom_badge_hint_info(font)
			var zb_rect: Rect2 = zb_info["rect"]
			draw_rect(zb_rect, Color(0.05, 0.08, 0.13, 0.88), true)
			draw_rect(zb_rect, Color(0.22, 0.96, 1.0, 0.82), false, 1.0)
			draw_string(font, Vector2(zb_rect.position.x + 2.0, zb_rect.position.y + 10.5), str(zb_info["text"]), HORIZONTAL_ALIGNMENT_CENTER, zb_rect.size.x - 4.0, 9, Color(0.86, 0.98, 1.0, 0.96))

	if is_hover_visible():
		var hint_info := get_hover_hint_info(font)
		var hint_rect: Rect2 = hint_info["rect"]
		var hint_txt := str(hint_info["text"])
		draw_rect(hint_rect, Color(0.05, 0.08, 0.13, 0.82), true)
		draw_rect(hint_rect, Color(0.24, 0.86, 0.96, 0.56), false, 1.0)
		if font:
			draw_string(font, Vector2(hint_rect.position.x + 2.0, hint_rect.position.y + 10.5), hint_txt, HORIZONTAL_ALIGNMENT_CENTER, hint_rect.size.x - 4.0, 9, Color(0.78, 0.95, 1.0, 0.94))

		var h_info := get_hover_info(font)
		var is_snap := bool(h_info["snap_active"])
		var hp: Vector2 = h_info["local"]
		var dark_col := Color(0.03, 0.10, 0.16, 0.92)
		var accent_col: Color = h_info["accent_col"]
		if is_snap:
			draw_arc(hp, 11.2, 0.0, TAU, 28, dark_col, 3.0, true)
			draw_arc(hp, 11.2, 0.0, TAU, 28, accent_col, 1.8, true)
			draw_arc(hp, 8.6, 0.0, TAU, 24, Color(1.0, 0.98, 0.90, 0.68), 1.0, true)
		else:
			var cyan_col := Color(0.18, 0.96, 1.0, 0.96)
			draw_arc(hp, 7.5, 0.0, TAU, 24, dark_col, 2.4, true)
			draw_arc(hp, 7.5, 0.0, TAU, 24, cyan_col, 1.3, true)
			for seg in [[Vector2(-10.5, 0.0), Vector2(-3.0, 0.0)], [Vector2(3.0, 0.0), Vector2(10.5, 0.0)], [Vector2(0.0, -10.5), Vector2(0.0, -3.0)], [Vector2(0.0, 3.0), Vector2(0.0, 10.5)]]:
				draw_line(hp + (seg[0] as Vector2), hp + (seg[1] as Vector2), dark_col, 2.4, true)
				draw_line(hp + (seg[0] as Vector2), hp + (seg[1] as Vector2), cyan_col, 1.2, true)
		var h_txt := str(h_info["label"])
		var l_rect := get_hover_label_rect(font, h_txt, hp)
		draw_rect(l_rect, Color(0.04, 0.08, 0.14, 0.92), true)
		draw_rect(l_rect, accent_col, false, 1.0)
		if font:
			draw_string(font, Vector2(l_rect.position.x, l_rect.position.y + 11.0), h_txt, HORIZONTAL_ALIGNMENT_CENTER, l_rect.size.x, 10, Color(0.96, 0.99, 1.0) if is_snap else Color(0.88, 0.99, 1.0))
