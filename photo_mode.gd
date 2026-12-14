extends Node
## Photo mode + screenshot. Extracted from main.gd; m = main scene node, state lives there.

const HeroController = preload("res://hero_controller.gd")

var m: Node

func _init(main_node: Node) -> void:
	m = main_node

func set_hud_visible(on: bool) -> void:
	m.hud_visible = on
	if on:
		m.photo_look_idx = -1
		set_photo_pose(0, false)
		set_photo_vignette(false)
		set_photo_letterbox(0)
		set_photo_ev(0)
		set_photo_filter(0)
		set_photo_dof(false)
		set_photo_grid(false)
		set_photo_frozen(false, false)
		m.cam_pan_offset = Vector2.ZERO
		m.cam_roll_deg = 0.0
		m.cam_fov_deg = m.CAM_DEFAULT_FOV
		m.photo_sun_offset_deg = 0.0
		m.photo_sun_pitch_deg = m._base_sun_pitch_deg
		m.photo_mood_idx = 0
		_sync_photo_sun()
		if m.cam:
			m.cam.fov = m.cam_fov_deg
		m.cam_zoom = maxf(m.cam_zoom, m.PLAY_ZOOM_MIN)
	if m.rpg_hud:
		m.rpg_hud.set_visible_all(on)
	if m.missions:
		m.missions.set_hud_visible(on)
func set_photo_grid(on: bool) -> void:
	if on and m.hud_visible:
		return
	m.photo_grid = on
	if m.missions:
		if on:
			_sync_photo_lens()
		m.missions.set_photo_grid_visible(on)
func _sync_photo_sun() -> void:
	var mood: String = get_photo_mood_name()
	var sun_col: Color = m._base_sun_color
	var sun_en: float = m._base_sun_energy
	var amb_col: Color = m._base_ambient_color
	var sky_top: Color = m._base_sky_top
	var sky_horizon: Color = m._base_sky_horizon
	var fog_col: Color = m._base_fog_color
	if mood == "golden":
		sun_col = Color(1.0, 0.78, 0.48)
		sun_en = m._base_sun_energy * 1.15
		amb_col = Color(0.58, 0.42, 0.34)
		sky_top = Color(0.38, 0.42, 0.62)
		sky_horizon = Color(1.0, 0.64, 0.34)
		fog_col = Color(0.86, 0.62, 0.42)
	elif mood == "dusk":
		sun_col = Color(0.62, 0.76, 1.0)
		sun_en = m._base_sun_energy * 0.78
		amb_col = Color(0.28, 0.38, 0.56)
		sky_top = Color(0.10, 0.14, 0.28)
		sky_horizon = Color(0.32, 0.42, 0.68)
		fog_col = Color(0.28, 0.36, 0.56)
	if m.sun:
		m.sun.rotation_degrees.x = m.photo_sun_pitch_deg
		m.sun.rotation_degrees.y = m._base_sun_yaw_deg + m.photo_sun_offset_deg
		m.sun.light_color = sun_col
		m.sun.light_energy = sun_en
	if m._sky_mat:
		m._sky_mat.sky_top_color = sky_top
		m._sky_mat.sky_horizon_color = sky_horizon
	if m.world_env and m.world_env.environment:
		m.world_env.environment.ambient_light_color = amb_col
		m.world_env.environment.fog_light_color = fog_col
func get_photo_mood_name() -> String:
	return m.PHOTO_MOODS[m.photo_mood_idx]
func set_photo_mood(idx: int) -> void:
	var n = m.PHOTO_MOODS.size()
	var next_idx = ((idx % n) + n) % n
	if next_idx > 0 and m.hud_visible:
		return
	m.photo_mood_idx = next_idx
	_sync_photo_sun()
	if m.photo_grid:
		_sync_photo_lens()
func cycle_photo_mood() -> void:
	if m.hud_visible:
		return
	set_photo_mood(m.photo_mood_idx + 1)
func set_photo_dof(on: bool) -> void:
	if on and m.hud_visible:
		return
	m.photo_dof = on
	_sync_photo_dof()
	if m.photo_grid:
		_sync_photo_lens()
func _sync_photo_dof() -> void:
	if not m.cam or not (m.cam.attributes is CameraAttributesPractical):
		return
	var attr = m.cam.attributes as CameraAttributesPractical
	attr.dof_blur_far_enabled = m.photo_dof
	if m.photo_dof:
		var hero_focus: Vector3 = m.hero.global_position if (m.hero and m.hero.is_inside_tree()) else m.char_pos
		var cam_pos: Vector3 = m.cam.global_position if m.cam.is_inside_tree() else m.cam.position
		var hero_dist: float = cam_pos.distance_to(hero_focus + Vector3(0.0, 1.0, 0.0))
		attr.dof_blur_far_distance = hero_dist + 4.5
		attr.dof_blur_far_transition = 8.0
		attr.dof_blur_amount = 0.16
func _sync_photo_lens() -> void:
	if not m.missions:
		return
	var dist_m = 24.0 * m.cam_zoom if m.cam_mode == 0 else m.drone_dist
	m.missions.update_photo_lens(m.cam_fov_deg, m.cam_roll_deg, dist_m, m.photo_frozen, m.photo_dof, get_photo_filter_name(), m.photo_ev_stops, get_photo_letterbox_name(), m.photo_vignette, get_photo_mood_name())
func set_photo_vignette(on: bool) -> void:
	if on and m.hud_visible:
		return
	m.photo_vignette = on
	if m.missions:
		m.missions.set_photo_vignette(on)
	if m.photo_grid:
		_sync_photo_lens()
func get_photo_letterbox_name() -> String:
	return m.PHOTO_LETTERBOXES[m.photo_letterbox_idx]
func set_photo_letterbox(idx: int) -> void:
	var n = m.PHOTO_LETTERBOXES.size()
	var next_idx = ((idx % n) + n) % n
	if next_idx > 0 and m.hud_visible:
		return
	m.photo_letterbox_idx = next_idx
	if m.missions:
		m.missions.set_letterbox_mode(get_photo_letterbox_name())
	if m.photo_grid:
		_sync_photo_lens()
func cycle_photo_letterbox() -> void:
	if m.hud_visible:
		return
	set_photo_letterbox(m.photo_letterbox_idx + 1)
func get_photo_look_name() -> String:
	if m.photo_look_idx < 0 or m.photo_look_idx >= m.PHOTO_LOOKS.size():
		return "none"
	return str(m.PHOTO_LOOKS[m.photo_look_idx]["id"])
func _show_photo_toast(toast_key: String, en_tpl: String, vi_tpl: String, item: Dictionary) -> void:
	if not m.missions:
		return
	var label_fb = str(item["en"]) if m.lang_code == "en" else str(item["vi"])
	var label = m.pause_menu.tr_loc(str(item["key"]), label_fb) if m.pause_menu else label_fb
	var tpl_fb = en_tpl if m.lang_code == "en" else vi_tpl
	var tpl = m.pause_menu.tr_loc(toast_key, tpl_fb) if m.pause_menu else tpl_fb
	m.missions.show_toast(tpl % label, Color(0.75, 0.92, 1.0))
func set_photo_look(idx: int, with_toast = true) -> void:
	if idx < 0:
		m.photo_look_idx = -1
		return
	if m.hud_visible:
		return
	var n = m.PHOTO_LOOKS.size()
	var next_idx = ((idx % n) + n) % n
	m.photo_look_idx = next_idx
	var p: Dictionary = m.PHOTO_LOOKS[next_idx]
	set_photo_filter(int(p["filter"]))
	set_photo_letterbox(int(p["letterbox"]))
	set_photo_dof(bool(p["dof"]))
	set_photo_vignette(bool(p["vignette"]))
	set_photo_ev(int(p["ev"]))
	if with_toast:
		_show_photo_toast("TOAST_PHOTO_LOOK", "Photo Look: %s", "Ảnh mẫu: %s", p)
func cycle_photo_look() -> void:
	if m.hud_visible:
		return
	set_photo_look(m.photo_look_idx + 1, true)
func apply_photo_angle(idx: int, with_toast = true) -> void:
	if m.hud_visible or idx < 0 or idx >= m.PHOTO_ANGLES.size():
		return
	var p: Dictionary = m.PHOTO_ANGLES[idx]
	var zoom_m = float(p["zoom_m"])
	m.cam_zoom = zoom_m / 24.0
	m.cam_dist_smooth = zoom_m
	m.cam_fov_deg = float(p["fov"])
	if m.cam:
		m.cam.fov = m.cam_fov_deg
	m.cam_roll_deg = float(p["roll"])
	_sync_photo_dof()
	_sync_photo_lens()
	if with_toast:
		_show_photo_toast("TOAST_PHOTO_ANGLE", "Photo Angle: %s", "Góc máy: %s", p)
func get_photo_pose_name() -> String:
	return str(m.PHOTO_POSES[m.photo_pose_idx]["id"])
func set_photo_pose(idx: int, with_toast = true) -> void:
	var n = m.PHOTO_POSES.size()
	var next_idx = ((idx % n) + n) % n
	if next_idx > 0 and m.hud_visible:
		return
	m.photo_pose_idx = next_idx
	var p: Dictionary = m.PHOTO_POSES[next_idx]
	if m.hero:
		m.hero.set_photo_pose(str(p["id"]))
	if with_toast:
		_show_photo_toast("TOAST_PHOTO_POSE", "Photo Pose: %s", "Tạo dáng: %s", p)
func cycle_photo_pose() -> void:
	if m.hud_visible:
		return
	set_photo_pose(m.photo_pose_idx + 1, true)
func get_photo_filter_name() -> String:
	return str(m.PHOTO_FILTERS[m.photo_filter_idx]["id"])
func _apply_photo_post() -> void:
	var p: Dictionary = m.PHOTO_FILTERS[m.photo_filter_idx]
	if m.world_env and m.world_env.environment:
		var env = m.world_env.environment
		env.adjustment_enabled = (m.photo_filter_idx != 0 or m.photo_ev_stops != 0)
		env.adjustment_saturation = float(p["sat"])
		env.adjustment_contrast = float(p["con"])
		var base_bright = float(p["bri"])
		env.adjustment_brightness = clampf(base_bright + float(m.photo_ev_stops) * 0.14, 0.65, 1.35)
func set_photo_filter(idx: int) -> void:
	var n = m.PHOTO_FILTERS.size()
	var next_idx = ((idx % n) + n) % n
	if next_idx > 0 and m.hud_visible:
		return
	m.photo_filter_idx = next_idx
	_apply_photo_post()
	if m.photo_grid:
		_sync_photo_lens()
func set_photo_ev(stops: int) -> void:
	var clamped = clampi(stops, -m.PHOTO_EV_MAX, m.PHOTO_EV_MAX)
	if clamped != 0 and m.hud_visible:
		return
	m.photo_ev_stops = clamped
	_apply_photo_post()
	if m.photo_grid:
		_sync_photo_lens()
func cycle_photo_filter() -> void:
	if m.hud_visible:
		return
	set_photo_filter(m.photo_filter_idx + 1)
func set_photo_frozen(frozen: bool, with_toast = true) -> void:
	if frozen and m.hud_visible:
		return
	m.photo_frozen = frozen
	if m.vfx:
		m.vfx.set_process(not frozen)
	if m.hero:
		m.hero.set_frozen(frozen)
	for cl in m.clones:
		var cn: Variant = cl.get("node")
		if is_instance_valid(cn):
			(cn as HeroController).set_frozen(frozen)
	if m.photo_grid:
		_sync_photo_lens()
	if with_toast and m.missions:
		var key_name = "TOAST_PHOTO_FROZEN" if frozen else "TOAST_PHOTO_UNFROZEN"
		var fb = ("Photo Mode: Action Frozen" if m.lang_code == "en" else "Chế độ ảnh: Đã đóng băng") if frozen else ("Photo Mode: Action Resumed" if m.lang_code == "en" else "Chế độ ảnh: Tiếp tục chuyển động")
		var msg = m.pause_menu.tr_loc(key_name, fb) if m.pause_menu else fb
		m.missions.show_toast(msg, Color(0.55, 0.96, 1.0) if frozen else Color(0.85, 0.92, 1.0))
func toggle_hud() -> void:
	set_hud_visible(not m.hud_visible)
	if m.missions:
		var key_name = "TOAST_HUD_SHOWN" if m.hud_visible else "TOAST_HUD_HIDDEN"
		var fb = ("HUD shown" if m.lang_code == "en" else "Đã hiện HUD") if m.hud_visible else ("HUD hidden (Press H to show)" if m.lang_code == "en" else "Đã ẩn HUD (Nhấn H để hiện)")
		var msg = m.pause_menu.tr_loc(key_name, fb) if m.pause_menu else fb
		m.missions.show_toast(msg, Color(0.55, 0.92, 1.0) if m.hud_visible else Color(0.85, 0.88, 0.96))
static func build_screenshot_path(unix_ms: int) -> String:
	return "user://screenshots/hokage_%d.png" % unix_ms
func take_user_screenshot(custom_path: String = "") -> String:
	var out_path = custom_path if custom_path != "" else build_screenshot_path(int(Time.get_unix_time_from_system() * 1000.0))
	var abs_path = ProjectSettings.globalize_path(out_path)
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	var restore_grid = m.photo_grid and m.missions != null
	if restore_grid:
		m.missions.set_photo_grid_visible(false)
	var vp = get_viewport()
	var tex: ViewportTexture = vp.get_texture() if vp != null else null
	var img: Image = tex.get_image() if tex != null else null
	if restore_grid:
		m.missions.set_photo_grid_visible(true)
	if img != null and not img.is_empty():
		img.save_png(out_path)
	if m.sfx:
		m.sfx.play("pickup", 0.0, -5.0, 1.65)
	if m.missions:
		m.missions.trigger_shutter_flash()
		var file_name = out_path.get_file()
		var fb = "Saved screenshot: %s" if m.lang_code == "en" else "Đã lưu ảnh: %s"
		var msg = (m.pause_menu.tr_loc("TOAST_SCREENSHOT_SAVED", fb) % file_name) if m.pause_menu else (fb % file_name)
		m.missions.show_toast(msg, Color(0.55, 0.96, 1.0))
	return out_path
