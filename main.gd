extends Node3D
## Millbrook Mere x Hanoi 1km2 (Van Mieu - Quoc Tu Giam)
## Real OpenStreetMap 3D buildings, roofs, roads, courtyards, lakes, walls, and trees
## paired with Dead Cells-style bone-rigged chibi explorer + F4Map aerial drone mode.

const CityBuilder = preload("res://city_builder.gd")
const HeroController = preload("res://hero_controller.gd")
const MissionSystem = preload("res://mission_system.gd")
const RpgHud = preload("res://rpg_hud.gd")
const SfxManager = preload("res://sfx_manager.gd")
const EnemyManager = preload("res://enemy_manager.gd")
const VfxManager = preload("res://vfx_manager.gd")
const PauseMenu = preload("res://pause_menu.gd")

var city: CityBuilder
var hero: HeroController
var missions: MissionSystem
var rpg_hud: RpgHud
var sfx: SfxManager
var enemies: EnemyManager
var vfx: VfxManager
var pause_menu: PauseMenu
var char_shadow: MeshInstance3D
var companion_mesh: MeshInstance3D

var char_pos := Vector3(0.0, 0.25, 0.0)
var char_vy := 0.0
var is_grounded := true
var air_jumps := 1
var was_sprinting := 0.0
var is_climbing := false
const PARRY_STREAK_WINDOW := 4.0

var is_blocking := false
var _held_keys: Dictionary = {}
var parry_window_t := 0.0
var parry_streak := 0
var parry_streak_t := 0.0
var on_water := false

var dash_timer := 0.0
var dash_cd := 0.0
var dash_dir := Vector2(0.0, -1.0)
var updraft_glide_t := 0.0
var updraft_wind_dash_active := false
var updraft_wind_dash_used := false
var slide_timer := 0.0
var action_lock := 0.0
var combo_step := 0
var combo_reset_timer := 0.0

var rasengan_state := 0  # 0=none, 1=charging, 2=dashing
var rasengan_timer := 0.0
var rasengan_hit_done := false
var hit_test_step := 0

var hp := 100.0
var max_hp := 100.0
var ck := 100.0
var max_ck := 100.0
var lv := 1
var exp_cur := 0
var exp_next := 100
var cam_sens: float = 1.0
var audio_vol: float = 0.85
var invert_y: bool = false
var compass_obj: bool = true
var bgm_enabled: bool = true
var combat_shake: bool = true
var show_dmg_nums: bool = true
var show_fps: bool = true
const RAMEN_COOLDOWN := 30.0
const RAMEN_BUFF_DURATION := 20.0
const RAMEN_SPEED_MULT := 1.15
const RAMEN_CK_REGEN := 4.0

var ripple_cd := 0.0
var ramen_cd := 0.0
var ramen_buff_t: float = 0.0
var score := 0
var combo_hits := 0
var combo_decay_t := 0.0
const COMBO_DECAY_WINDOW := 3.5
var max_combo := 0
var wave_start_ms := 0
var wave_dmg_taken := 0.0
var best_score := 0
var best_rank := "-"
var best_streak := 0
var best_combo := 0
var best_wave := 0
var last_wave_rank := "-"
var run_best_streak := 0
var top_runs: Array = []
var save_tamper_detected := false
const SAVE_PATH := "user://hokage_records.json"
const SAVE_SALT := "MillbrookHokage3D_v1.7_RecordSalt"
const MAX_BEST_SCORE := 9999999
const MAX_BEST_COMBO := 9999
const MAX_BEST_STREAK := 9999
const MAX_BEST_WAVE := 999
var lang_code := "vi"
var skill_cds: Dictionary = {"rasengan": 0.0, "kunai": 0.0, "clones": 0.0, "chidori": 0.0, "dash": 0.0}
const SKILL_SHAVE_KEYS := ["rasengan", "chidori", "clones"]
var hitstop_t := 0.0
var cam_shake := 0.0
var invuln_t := 0.0
var hurt_vel := Vector3.ZERO

const UPDRAFT_RADIUS := 1.8
const UPDRAFT_HEIGHT_TOL := 2.2
const UPDRAFT_LAUNCH_VY := 17.5
const UPDRAFT_COOLDOWN := 0.5

var kunais: Array = []
var clones: Array = []  # Array of { "node": HeroController, "offset": Vector2, "life": float }
var _updraft_pads: Array[Dictionary] = []
var _updraft_mesh: TorusMesh
var _updraft_mat: StandardMaterial3D
var _cap_pose_fired := false

var comp_pos := Vector3(1.2, 0.25, 1.2)
var facing_dir := Vector2(0.0, -1.0)
var prev_move_dir := Vector2(0.0, -1.0)
var comp_phase := 0.0

const DRONE_DIST_MIN := 8.0
const DRONE_DIST_MAX := 180.0
const DRONE_ALT_MIN := 0.0
const DRONE_ALT_MAX := 80.0
const DRONE_PITCH_MIN := 0.34
const DRONE_PITCH_MAX := 1.24
const PLAY_ZOOM_MIN := 0.45
const PLAY_ZOOM_MAX := 3.0
const PHOTO_ZOOM_MIN := 3.5 / 24.0
const PHOTO_ROLL_MAX_DEG := 25.0
const PHOTO_ROLL_SPEED := 36.0
const CAM_DEFAULT_FOV := 42.0
const PHOTO_FOV_MIN := 35.0
const PHOTO_FOV_MAX := 85.0
const PHOTO_FOV_SPEED := 32.0
const PHOTO_HERO_TURN_SPEED := 2.4
const PHOTO_PAN_MAX_X := 1.5
const PHOTO_PAN_MIN_Y := -0.8
const PHOTO_PAN_MAX_Y := 1.2
const PHOTO_PAN_SPEED := 2.2
const PHOTO_SUN_SPEED := 48.0
const PHOTO_SUN_MIN_PITCH := -80.0
const PHOTO_SUN_MAX_PITCH := -10.0
const PHOTO_SUN_PITCH_SPEED := 34.0
const PHOTO_FILTERS: Array[Dictionary] = [
	{"id": "normal", "enabled": false, "sat": 1.0, "con": 1.0, "bri": 1.0},
	{"id": "vivid", "enabled": true, "sat": 1.32, "con": 1.10, "bri": 1.04},
	{"id": "drama", "enabled": true, "sat": 0.78, "con": 1.24, "bri": 0.96},
	{"id": "noir", "enabled": true, "sat": 0.08, "con": 1.28, "bri": 1.0},
]
const PHOTO_EV_MAX := 2
const PHOTO_EV_STEP := 0.25
const PHOTO_LETTERBOXES: Array[String] = ["off", "2.39:1", "1:1"]
const PHOTO_LOOKS: Array[Dictionary] = [
	{"id": "hokage_cinema", "filter": 2, "letterbox": 1, "dof": true, "vignette": true, "ev": 0, "key": "PHOTO_LOOK_HOKAGE_CINEMA", "en": "Hokage Cinema", "vi": "Điện ảnh Hokage"},
	{"id": "anime_poster", "filter": 1, "letterbox": 2, "dof": true, "vignette": true, "ev": 1, "key": "PHOTO_LOOK_ANIME_POSTER", "en": "Anime Poster", "vi": "Áp phích Anime"},
	{"id": "clear", "filter": 0, "letterbox": 0, "dof": false, "vignette": false, "ev": 0, "key": "PHOTO_LOOK_CLEAR", "en": "Clear", "vi": "Mặc định"},
]
const PHOTO_ANGLES: Array[Dictionary] = [
	{"id": "portrait", "zoom_m": 3.5, "fov": 38.0, "roll": 0.0, "key": "PHOTO_ANGLE_PORTRAIT", "en": "Portrait", "vi": "Chân dung"},
	{"id": "heroic_dutch", "zoom_m": 5.2, "fov": 46.0, "roll": 12.0, "key": "PHOTO_ANGLE_HEROIC_DUTCH", "en": "Heroic Dutch", "vi": "Nghiêng anh hùng"},
	{"id": "city_wide", "zoom_m": 14.0, "fov": 68.0, "roll": 0.0, "key": "PHOTO_ANGLE_CITY_WIDE", "en": "City Wide", "vi": "Toàn cảnh làng"},
]
const PHOTO_POSES: Array[Dictionary] = [
	{"id": "live", "key": "PHOTO_POSE_LIVE", "en": "Live", "vi": "Tự nhiên"},
	{"id": "rasengan", "key": "PHOTO_POSE_RASENGAN", "en": "Rasengan", "vi": "Rasengan"},
	{"id": "wave", "key": "PHOTO_POSE_WAVE", "en": "Wave", "vi": "Vẫy tay"},
	{"id": "taijutsu", "key": "PHOTO_POSE_TAIJUTSU", "en": "Taijutsu", "vi": "Thể thuật"},
]
const PHOTO_MOODS: Array[String] = ["noon", "golden", "dusk"]

# Camera state (0 = Chibi Follow, 1 = F4Map Aerial Drone)
var cam: Camera3D
var sun: DirectionalLight3D
var _base_sun_yaw_deg: float = 0.0
var _base_sun_pitch_deg: float = -46.0
var _base_sun_color: Color = Color(1.0, 0.97, 0.92)
var _base_sun_energy: float = 0.98
var _base_ambient_color: Color = Color(0.74, 0.80, 0.88)
var _base_sky_top: Color = Color(0.60, 0.78, 0.94)
var _base_sky_horizon: Color = Color(0.92, 0.94, 0.96)
var _base_fog_color: Color = Color(0.92, 0.94, 0.95)
var _sky_mat: ProceduralSkyMaterial = null
var world_env: WorldEnvironment
var cam_mode := 0
var cam_zoom := 1.0
var cam_yaw := 0.0
var cam_yaw_smooth := 0.0
var cam_dist_smooth := 24.0
var cam_pitch := 0.56
var cam_roll_deg: float = 0.0
var cam_fov_deg: float = CAM_DEFAULT_FOV
var cam_pan_offset: Vector2 = Vector2.ZERO
var drone_target := Vector3(32.0, 0.0, 32.0)
var drone_dist := 76.8
var cam_look_pos := Vector3(12.0, 0.8, 108.0)
var rmb_held := false
var mouse_look := false

# HUD
var hud_layer: CanvasLayer
var fps_label: Label
var hud_visible: bool = true
var photo_frozen: bool = false
var photo_grid: bool = false
var photo_dof: bool = false
var photo_filter_idx: int = 0
var photo_ev_stops: int = 0
var photo_letterbox_idx: int = 0
var photo_vignette: bool = false
var photo_look_idx: int = -1
var photo_pose_idx: int = 0
var photo_sun_offset_deg: float = 0.0
var photo_sun_pitch_deg: float = -45.0
var photo_mood_idx: int = 0
var is_capture_mode := false

func _ready() -> void:
	is_capture_mode = OS.get_environment("HERO_OUT") != ""
	_build_environment()
	city = CityBuilder.new()
	city.build_all(self)
	_ensure_clear_spawn()
	_build_character()
	if is_capture_mode and OS.get_environment("HERO_CLOSEUP") == "":
		var s: float = maxf(600.0, city.map_size_m)
		cam.near = 1.8
		cam.position = Vector3(-s * 0.165, s * 0.186, s * 0.524)
		cam.look_at(Vector3(0.0, 0.0, -s * 0.035), Vector3.UP)
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = clampf(s * 0.72, 480.0, 1050.0)
	else:
		cam.near = 0.25
		if is_capture_mode and OS.get_environment("HERO_SHOW_HUD") == "":
			var pose_env := OS.get_environment("HERO_POSE")
			if pose_env == "run" or pose_env == "walk":
				# 3/4 side view so knees, arms, and flowing cloak silhouette are clearly visible
				cam.position = char_pos + Vector3(2.8, 1.45, -1.6)
				cam_look_pos = char_pos + Vector3(0.0, 0.85, 0.0)
				hero.current_yaw = 0.0
				hero.prev_yaw = 0.0
				hero.rotation.y = 0.0
			else:
				cam.position = char_pos + Vector3(-1.25, 1.50, -2.85)
				cam_look_pos = char_pos + Vector3(0.0, 0.88, 0.0)
				hero.current_yaw = 0.40
				hero.prev_yaw = 0.40
				hero.rotation.y = 0.40
		else:
			cam.position = char_pos + Vector3(0.0, 15.0, 22.0)
			cam_look_pos = char_pos + Vector3(0.0, 1.0, -4.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = 180.0
	_build_overlay()
	_build_hud()
	sfx = SfxManager.new()
	add_child(sfx)
	missions = MissionSystem.new()
	add_child(missions)
	missions.setup(city, self, hud_layer)
	_build_updraft_pads()
	rpg_hud = RpgHud.new()
	add_child(rpg_hud)
	rpg_hud.setup(hud_layer, city.location_name)
	if fps_label:
		rpg_hud.fps_panel = fps_label.get_parent() as Control
		rpg_hud.fps_label = fps_label
	enemies = EnemyManager.new()
	add_child(enemies)
	enemies.setup(city, self)
	vfx = VfxManager.new()
	add_child(vfx)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	rpg_hud.loc_menu = pause_menu
	missions.loc_menu = pause_menu
	missions.enemies_ref = enemies
	if city:
		missions.set_minimap_ramen_pos(city.ramen_pos)
	missions.set_enemy_counts(0, enemies.total_enemies)
	missions.set_wave_modifier(enemies.wave_level, enemies.get_wave_modifier())
	_ping_boss_spawns(true)
	wave_start_ms = Time.get_ticks_msec()
	_load_records()
	pause_menu.set_language(lang_code)
	_sync_settings_ui()
	_apply_language(lang_code)
	_connect_gameplay_signals()
	if missions and cam:
		missions.update_compass(cam)

	if is_capture_mode and OS.get_environment("HERO_SHOW_HUD") == "":
		rpg_hud.set_visible_all(false)
		if missions.minimap_widget and missions.minimap_widget.get_parent():
			missions.minimap_widget.get_parent().visible = false
		if OS.get_environment("HERO_BENCH") == "":
			if rpg_hud:
				rpg_hud.set_fps_visible(false)
			elif fps_label and fps_label.get_parent():
				(fps_label.get_parent() as Control).visible = false
	elif not is_capture_mode and DisplayServer.get_name() != "headless":
		pause_menu.show_screen("start", format_records_summary("start"))
	if save_tamper_detected and not is_capture_mode:
		_show_tamper_notice()
	_capture()

func set_hud_visible(on: bool) -> void:
	hud_visible = on
	if on:
		photo_look_idx = -1
		set_photo_pose(0, false)
		set_photo_vignette(false)
		set_photo_letterbox(0)
		set_photo_ev(0)
		set_photo_filter(0)
		set_photo_dof(false)
		set_photo_grid(false)
		set_photo_frozen(false, false)
		cam_pan_offset = Vector2.ZERO
		cam_roll_deg = 0.0
		cam_fov_deg = CAM_DEFAULT_FOV
		photo_sun_offset_deg = 0.0
		photo_sun_pitch_deg = _base_sun_pitch_deg
		photo_mood_idx = 0
		_sync_photo_sun()
		if cam:
			cam.fov = cam_fov_deg
		cam_zoom = maxf(cam_zoom, PLAY_ZOOM_MIN)
	if rpg_hud:
		rpg_hud.set_visible_all(on)
	if missions:
		missions.set_hud_visible(on)

func set_photo_grid(on: bool) -> void:
	if on and hud_visible:
		return
	photo_grid = on
	if missions:
		if on:
			_sync_photo_lens()
		missions.set_photo_grid_visible(on)

func _sync_photo_sun() -> void:
	var mood: String = get_photo_mood_name()
	var sun_col: Color = _base_sun_color
	var sun_en: float = _base_sun_energy
	var amb_col: Color = _base_ambient_color
	var sky_top: Color = _base_sky_top
	var sky_horizon: Color = _base_sky_horizon
	var fog_col: Color = _base_fog_color
	if mood == "golden":
		sun_col = Color(1.0, 0.78, 0.48)
		sun_en = _base_sun_energy * 1.15
		amb_col = Color(0.58, 0.42, 0.34)
		sky_top = Color(0.38, 0.42, 0.62)
		sky_horizon = Color(1.0, 0.64, 0.34)
		fog_col = Color(0.86, 0.62, 0.42)
	elif mood == "dusk":
		sun_col = Color(0.62, 0.76, 1.0)
		sun_en = _base_sun_energy * 0.78
		amb_col = Color(0.28, 0.38, 0.56)
		sky_top = Color(0.10, 0.14, 0.28)
		sky_horizon = Color(0.32, 0.42, 0.68)
		fog_col = Color(0.28, 0.36, 0.56)
	if sun:
		sun.rotation_degrees.x = photo_sun_pitch_deg
		sun.rotation_degrees.y = _base_sun_yaw_deg + photo_sun_offset_deg
		sun.light_color = sun_col
		sun.light_energy = sun_en
	if _sky_mat:
		_sky_mat.sky_top_color = sky_top
		_sky_mat.sky_horizon_color = sky_horizon
	if world_env and world_env.environment:
		world_env.environment.ambient_light_color = amb_col
		world_env.environment.fog_light_color = fog_col

func get_photo_mood_name() -> String:
	return PHOTO_MOODS[photo_mood_idx]

func set_photo_mood(idx: int) -> void:
	var n := PHOTO_MOODS.size()
	var next_idx := ((idx % n) + n) % n
	if next_idx > 0 and hud_visible:
		return
	photo_mood_idx = next_idx
	_sync_photo_sun()
	if photo_grid:
		_sync_photo_lens()

func cycle_photo_mood() -> void:
	if hud_visible:
		return
	set_photo_mood(photo_mood_idx + 1)

func set_photo_dof(on: bool) -> void:
	if on and hud_visible:
		return
	photo_dof = on
	_sync_photo_dof()
	if photo_grid:
		_sync_photo_lens()

func _sync_photo_dof() -> void:
	if not cam or not (cam.attributes is CameraAttributesPractical):
		return
	var attr := cam.attributes as CameraAttributesPractical
	attr.dof_blur_far_enabled = photo_dof
	if photo_dof:
		var hero_focus: Vector3 = hero.global_position if (hero and hero.is_inside_tree()) else char_pos
		var cam_pos: Vector3 = cam.global_position if cam.is_inside_tree() else cam.position
		var hero_dist: float = cam_pos.distance_to(hero_focus + Vector3(0.0, 1.0, 0.0))
		attr.dof_blur_far_distance = hero_dist + 4.5
		attr.dof_blur_far_transition = 8.0
		attr.dof_blur_amount = 0.16

func _sync_photo_lens() -> void:
	if not missions:
		return
	var dist_m := 24.0 * cam_zoom if cam_mode == 0 else drone_dist
	missions.update_photo_lens(cam_fov_deg, cam_roll_deg, dist_m, photo_frozen, photo_dof, get_photo_filter_name(), photo_ev_stops, get_photo_letterbox_name(), photo_vignette, get_photo_mood_name())

func set_photo_vignette(on: bool) -> void:
	if on and hud_visible:
		return
	photo_vignette = on
	if missions:
		missions.set_photo_vignette(on)
	if photo_grid:
		_sync_photo_lens()

func get_photo_letterbox_name() -> String:
	return PHOTO_LETTERBOXES[photo_letterbox_idx]

func set_photo_letterbox(idx: int) -> void:
	var n := PHOTO_LETTERBOXES.size()
	var next_idx := ((idx % n) + n) % n
	if next_idx > 0 and hud_visible:
		return
	photo_letterbox_idx = next_idx
	if missions:
		missions.set_letterbox_mode(get_photo_letterbox_name())
	if photo_grid:
		_sync_photo_lens()

func cycle_photo_letterbox() -> void:
	if hud_visible:
		return
	set_photo_letterbox(photo_letterbox_idx + 1)

func get_photo_look_name() -> String:
	if photo_look_idx < 0 or photo_look_idx >= PHOTO_LOOKS.size():
		return "none"
	return str(PHOTO_LOOKS[photo_look_idx]["id"])

func _show_photo_toast(toast_key: String, en_tpl: String, vi_tpl: String, item: Dictionary) -> void:
	if not missions:
		return
	var label_fb := str(item["en"]) if lang_code == "en" else str(item["vi"])
	var label := pause_menu.tr_loc(str(item["key"]), label_fb) if pause_menu else label_fb
	var tpl_fb := en_tpl if lang_code == "en" else vi_tpl
	var tpl := pause_menu.tr_loc(toast_key, tpl_fb) if pause_menu else tpl_fb
	missions.show_toast(tpl % label, Color(0.75, 0.92, 1.0))

func set_photo_look(idx: int, with_toast := true) -> void:
	if idx < 0:
		photo_look_idx = -1
		return
	if hud_visible:
		return
	var n := PHOTO_LOOKS.size()
	var next_idx := ((idx % n) + n) % n
	photo_look_idx = next_idx
	var p: Dictionary = PHOTO_LOOKS[next_idx]
	set_photo_filter(int(p["filter"]))
	set_photo_letterbox(int(p["letterbox"]))
	set_photo_dof(bool(p["dof"]))
	set_photo_vignette(bool(p["vignette"]))
	set_photo_ev(int(p["ev"]))
	if with_toast:
		_show_photo_toast("TOAST_PHOTO_LOOK", "Photo Look: %s", "Ảnh mẫu: %s", p)

func cycle_photo_look() -> void:
	if hud_visible:
		return
	set_photo_look(photo_look_idx + 1, true)

func apply_photo_angle(idx: int, with_toast := true) -> void:
	if hud_visible or idx < 0 or idx >= PHOTO_ANGLES.size():
		return
	var p: Dictionary = PHOTO_ANGLES[idx]
	var zoom_m := float(p["zoom_m"])
	cam_zoom = zoom_m / 24.0
	cam_dist_smooth = zoom_m
	cam_fov_deg = float(p["fov"])
	if cam:
		cam.fov = cam_fov_deg
	cam_roll_deg = float(p["roll"])
	_sync_photo_dof()
	_sync_photo_lens()
	if with_toast:
		_show_photo_toast("TOAST_PHOTO_ANGLE", "Photo Angle: %s", "Góc máy: %s", p)

func get_photo_pose_name() -> String:
	return str(PHOTO_POSES[photo_pose_idx]["id"])

func set_photo_pose(idx: int, with_toast := true) -> void:
	var n := PHOTO_POSES.size()
	var next_idx := ((idx % n) + n) % n
	if next_idx > 0 and hud_visible:
		return
	photo_pose_idx = next_idx
	var p: Dictionary = PHOTO_POSES[next_idx]
	if hero:
		hero.set_photo_pose(str(p["id"]))
	if with_toast:
		_show_photo_toast("TOAST_PHOTO_POSE", "Photo Pose: %s", "Tạo dáng: %s", p)

func cycle_photo_pose() -> void:
	if hud_visible:
		return
	set_photo_pose(photo_pose_idx + 1, true)

func get_photo_filter_name() -> String:
	return str(PHOTO_FILTERS[photo_filter_idx]["id"])

func _apply_photo_post() -> void:
	var p: Dictionary = PHOTO_FILTERS[photo_filter_idx]
	if world_env and world_env.environment:
		var env := world_env.environment
		env.adjustment_enabled = (photo_filter_idx != 0 or photo_ev_stops != 0)
		env.adjustment_saturation = float(p["sat"])
		env.adjustment_contrast = float(p["con"])
		var base_bright := float(p["bri"])
		env.adjustment_brightness = clampf(base_bright + float(photo_ev_stops) * 0.14, 0.65, 1.35)

func set_photo_filter(idx: int) -> void:
	var n := PHOTO_FILTERS.size()
	var next_idx := ((idx % n) + n) % n
	if next_idx > 0 and hud_visible:
		return
	photo_filter_idx = next_idx
	_apply_photo_post()
	if photo_grid:
		_sync_photo_lens()

func set_photo_ev(stops: int) -> void:
	var clamped := clampi(stops, -PHOTO_EV_MAX, PHOTO_EV_MAX)
	if clamped != 0 and hud_visible:
		return
	photo_ev_stops = clamped
	_apply_photo_post()
	if photo_grid:
		_sync_photo_lens()

func cycle_photo_filter() -> void:
	if hud_visible:
		return
	set_photo_filter(photo_filter_idx + 1)

func set_photo_frozen(frozen: bool, with_toast := true) -> void:
	if frozen and hud_visible:
		return
	photo_frozen = frozen
	if vfx:
		vfx.set_process(not frozen)
	if hero:
		hero.set_frozen(frozen)
	for cl in clones:
		var cn: Variant = cl.get("node")
		if is_instance_valid(cn):
			(cn as HeroController).set_frozen(frozen)
	if photo_grid:
		_sync_photo_lens()
	if with_toast and missions:
		var key_name := "TOAST_PHOTO_FROZEN" if frozen else "TOAST_PHOTO_UNFROZEN"
		var fb := ("Photo Mode: Action Frozen" if lang_code == "en" else "Chế độ ảnh: Đã đóng băng") if frozen else ("Photo Mode: Action Resumed" if lang_code == "en" else "Chế độ ảnh: Tiếp tục chuyển động")
		var msg := pause_menu.tr_loc(key_name, fb) if pause_menu else fb
		missions.show_toast(msg, Color(0.55, 0.96, 1.0) if frozen else Color(0.85, 0.92, 1.0))

func toggle_hud() -> void:
	set_hud_visible(not hud_visible)
	if missions:
		var key_name := "TOAST_HUD_SHOWN" if hud_visible else "TOAST_HUD_HIDDEN"
		var fb := ("HUD shown" if lang_code == "en" else "Đã hiện HUD") if hud_visible else ("HUD hidden (Press H to show)" if lang_code == "en" else "Đã ẩn HUD (Nhấn H để hiện)")
		var msg := pause_menu.tr_loc(key_name, fb) if pause_menu else fb
		missions.show_toast(msg, Color(0.55, 0.92, 1.0) if hud_visible else Color(0.85, 0.88, 0.96))

static func build_screenshot_path(unix_ms: int) -> String:
	return "user://screenshots/hokage_%d.png" % unix_ms

func take_user_screenshot(custom_path: String = "") -> String:
	var out_path := custom_path if custom_path != "" else build_screenshot_path(int(Time.get_unix_time_from_system() * 1000.0))
	var abs_path := ProjectSettings.globalize_path(out_path)
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	var restore_grid := photo_grid and missions != null
	if restore_grid:
		missions.set_photo_grid_visible(false)
	var vp := get_viewport()
	var tex: ViewportTexture = vp.get_texture() if vp != null else null
	var img: Image = tex.get_image() if tex != null else null
	if restore_grid:
		missions.set_photo_grid_visible(true)
	if img != null and not img.is_empty():
		img.save_png(out_path)
	if sfx:
		sfx.play("pickup", 0.0, -5.0, 1.65)
	if missions:
		missions.trigger_shutter_flash()
		var file_name := out_path.get_file()
		var fb := "Saved screenshot: %s" if lang_code == "en" else "Đã lưu ảnh: %s"
		var msg := (pause_menu.tr_loc("TOAST_SCREENSHOT_SAVED", fb) % file_name) if pause_menu else (fb % file_name)
		missions.show_toast(msg, Color(0.55, 0.96, 1.0))
	return out_path

func _apply_language(code: String) -> void:
	lang_code = "en" if code == "en" else "vi"
	if enemies:
		enemies.set_language(lang_code)
	if rpg_hud:
		rpg_hud.set_language(lang_code)
	if missions:
		missions.set_language(lang_code)
	if city:
		city.set_language(lang_code)

func _reset_records() -> void:
	best_score = 0
	best_rank = "-"
	best_streak = 0
	best_combo = 0
	best_wave = 0
	top_runs.clear()

static func _sanitize_run_entry(item: Variant) -> Dictionary:
	if not (item is Dictionary):
		return {}
	var d: Dictionary = item
	var r := str(d.get("rank", "-"))
	if not (
		_is_valid_bound_int(d.get("score", -1), MAX_BEST_SCORE)
		and _is_valid_bound_int(d.get("wave", -1), MAX_BEST_WAVE)
		and _is_valid_bound_int(d.get("streak", -1), MAX_BEST_STREAK)
		and r in ["S", "A", "B", "C", "-"]
	):
		return {}
	return {
		"score": clampi(int(d["score"]), 0, MAX_BEST_SCORE),
		"wave": clampi(int(d["wave"]), 0, MAX_BEST_WAVE),
		"streak": clampi(int(d["streak"]), 0, MAX_BEST_STREAK),
		"rank": r,
	}

func _sort_and_cap_top_runs() -> void:
	top_runs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := int(a.get("score", 0))
		var sb := int(b.get("score", 0))
		if sa != sb:
			return sa > sb
		return int(a.get("wave", 0)) > int(b.get("wave", 0))
	)
	if top_runs.size() > 3:
		top_runs.resize(3)

static func _compute_record_sig(rec: Dictionary, include_bgm: bool = true, include_shake: bool = true, include_dmg_nums: bool = true, include_fps: bool = true) -> String:
	var run_parts: PackedStringArray = []
	for item in rec.get("top_runs", []):
		if item is Dictionary:
			run_parts.append("%d:%d:%d:%s" % [
				int(item.get("score", 0)),
				int(item.get("wave", 0)),
				int(item.get("streak", 0)),
				str(item.get("rank", "-")),
			])
	var payload := "%s|%d|%s|%d|%d|%d|%s|%.2f|%.2f|%d|%d|%s" % [
		SAVE_SALT,
		int(rec.get("best_score", 0)),
		str(rec.get("best_rank", "-")),
		int(rec.get("best_streak", 0)),
		int(rec.get("best_combo", 0)),
		int(rec.get("best_wave", 0)),
		str(rec.get("lang", "vi")),
		float(rec.get("cam_sens", 1.0)),
		float(rec.get("audio_vol", 0.85)),
		1 if bool(rec.get("invert_y", false)) else 0,
		1 if bool(rec.get("compass_obj", true)) else 0,
		",".join(run_parts),
	]
	if include_bgm:
		payload += "|%d" % (1 if bool(rec.get("bgm_enabled", true)) else 0)
		if include_shake:
			payload += "|%d" % (1 if bool(rec.get("combat_shake", true)) else 0)
			if include_dmg_nums:
				payload += "|%d" % (1 if bool(rec.get("show_dmg_nums", true)) else 0)
				if include_fps:
					payload += "|%d" % (1 if bool(rec.get("show_fps", true)) else 0)
	return payload.sha256_text()

static func _is_valid_bound_int(v: Variant, max_v: int) -> bool:
	if not (v is int or v is float):
		return false
	var f := float(v)
	return f >= 0.0 and f <= float(max_v) and floorf(f) == f

func _show_tamper_notice() -> void:
	var fb := "Save file tampered — records reset to 0!" if lang_code == "en" else "Phát hiện file kỷ lục bị sửa — đã đặt lại về 0!"
	var msg := pause_menu.tr_loc("SAVE_TAMPER_RESET", fb) if pause_menu else fb
	if missions:
		missions.show_toast(msg, Color(1.0, 0.45, 0.38))
	if pause_menu:
		pause_menu._set_map_status("SAVE_TAMPER_RESET", fb, "", Color(1.0, 0.52, 0.42))

func _sync_settings_ui() -> void:
	if not combat_shake:
		cam_shake = 0.0
		hitstop_t = 0.0
	if sfx:
		sfx.set_volume(audio_vol)
		sfx.set_bgm_enabled(bgm_enabled)
	if missions:
		missions.set_compass_obj(compass_obj)
	if vfx:
		vfx.set_damage_numbers_enabled(show_dmg_nums)
	if rpg_hud:
		rpg_hud.set_fps_visible(show_fps)
	if pause_menu:
		pause_menu.sync_sensitivity(cam_sens)
		pause_menu.sync_volume(audio_vol)
		pause_menu.sync_invert_y(invert_y)
		pause_menu.sync_bgm(bgm_enabled)
		pause_menu.sync_compass_obj(compass_obj)
		pause_menu.sync_combat_shake(combat_shake)
		pause_menu.sync_damage_numbers(show_dmg_nums)
		pause_menu.sync_fps(show_fps)

func _handle_save_tamper(warn_msg: String) -> void:
	push_warning(warn_msg)
	save_tamper_detected = true
	cam_sens = 1.0
	audio_vol = 0.85
	invert_y = false
	compass_obj = true
	bgm_enabled = true
	combat_shake = true
	show_dmg_nums = true
	show_fps = true
	_reset_records()
	_sync_settings_ui()
	if not is_capture_mode:
		_show_tamper_notice()

func _load_records() -> void:
	save_tamper_detected = false
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var txt := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		_handle_save_tamper("Save integrity: invalid hokage_records.json format, resetting records to 0.")
		return
	var d: Dictionary = parsed
	var r := str(d.get("best_rank", "-"))
	var lc := str(d.get("lang", "vi"))
	var raw_sens: Variant = d.get("cam_sens", 1.0)
	var sens_ok := (raw_sens is int or raw_sens is float) and not is_nan(float(raw_sens)) and not is_inf(float(raw_sens))
	var raw_vol: Variant = d.get("audio_vol", 0.85)
	var vol_ok := (raw_vol is int or raw_vol is float) and not is_nan(float(raw_vol)) and not is_inf(float(raw_vol)) and float(raw_vol) >= 0.0 and float(raw_vol) <= 1.0
	var raw_inv: Variant = d.get("invert_y", false)
	var inv_ok := raw_inv is bool
	var raw_co: Variant = d.get("compass_obj", true)
	var co_ok := raw_co is bool
	var has_bgm := d.has("bgm_enabled")
	var raw_bgm: Variant = d.get("bgm_enabled", true)
	var bgm_ok := raw_bgm is bool
	var has_shake := d.has("combat_shake")
	var raw_shake: Variant = d.get("combat_shake", true)
	var shake_ok := raw_shake is bool
	var has_dmg_nums := d.has("show_dmg_nums")
	var raw_dmg_nums: Variant = d.get("show_dmg_nums", true)
	var dmg_nums_ok := raw_dmg_nums is bool
	var has_fps := d.has("show_fps")
	var raw_fps: Variant = d.get("show_fps", true)
	var fps_ok := raw_fps is bool
	var raw_runs: Variant = d.get("top_runs", [])
	var clean_runs: Array = []
	var runs_ok := raw_runs is Array and (raw_runs as Array).size() <= 3
	if runs_ok:
		for item in (raw_runs as Array):
			var clean := _sanitize_run_entry(item)
			if clean.is_empty():
				runs_ok = false
				break
			clean_runs.append(clean)
	var bounds_ok := (
		runs_ok
		and sens_ok
		and vol_ok
		and inv_ok
		and co_ok
		and bgm_ok
		and shake_ok
		and dmg_nums_ok
		and fps_ok
		and _is_valid_bound_int(d.get("best_score", 0), MAX_BEST_SCORE)
		and _is_valid_bound_int(d.get("best_combo", 0), MAX_BEST_COMBO)
		and _is_valid_bound_int(d.get("best_streak", 0), MAX_BEST_STREAK)
		and _is_valid_bound_int(d.get("best_wave", 0), MAX_BEST_WAVE)
		and r in ["S", "A", "B", "C", "-"]
		and lc in ["vi", "en"]
	)
	if not bounds_ok:
		_handle_save_tamper("Save integrity: out-of-bounds or invalid values in hokage_records.json, resetting records to 0.")
		return
	var canonical := {
		"best_score": int(d.get("best_score", 0)),
		"best_rank": r,
		"best_streak": int(d.get("best_streak", 0)),
		"best_combo": int(d.get("best_combo", 0)),
		"best_wave": int(d.get("best_wave", 0)),
		"lang": lc,
		"cam_sens": float(raw_sens),
		"audio_vol": float(raw_vol),
		"invert_y": bool(raw_inv),
		"compass_obj": bool(raw_co),
		"bgm_enabled": bool(raw_bgm),
		"combat_shake": bool(raw_shake),
		"show_dmg_nums": bool(raw_dmg_nums),
		"show_fps": bool(raw_fps),
		"top_runs": clean_runs,
	}
	var legacy_no_sig := not d.has("sig")
	if not legacy_no_sig and str(d.get("sig", "")) != _compute_record_sig(canonical, has_bgm, has_shake, has_dmg_nums, has_fps):
		_handle_save_tamper("Save integrity: checksum mismatch in hokage_records.json, resetting records to 0.")
		return
	best_score = clampi(int(canonical["best_score"]), 0, MAX_BEST_SCORE)
	best_rank = canonical["best_rank"]
	best_streak = clampi(int(canonical["best_streak"]), 0, MAX_BEST_STREAK)
	best_combo = clampi(int(canonical["best_combo"]), 0, MAX_BEST_COMBO)
	best_wave = clampi(int(canonical["best_wave"]), 0, MAX_BEST_WAVE)
	lang_code = canonical["lang"]
	cam_sens = snappedf(clampf(float(canonical["cam_sens"]), 0.5, 2.0), 0.01)
	audio_vol = snappedf(clampf(float(canonical["audio_vol"]), 0.0, 1.0), 0.01)
	invert_y = bool(canonical["invert_y"])
	compass_obj = bool(canonical["compass_obj"])
	bgm_enabled = bool(canonical["bgm_enabled"])
	combat_shake = bool(canonical["combat_shake"])
	show_dmg_nums = bool(canonical["show_dmg_nums"])
	show_fps = bool(canonical["show_fps"])
	_sync_settings_ui()
	top_runs = clean_runs
	_sort_and_cap_top_runs()
	if legacy_no_sig or not has_bgm or not has_shake or not has_dmg_nums or not has_fps:
		_save_records()

func _save_records() -> void:
	if is_capture_mode:
		return
	best_score = clampi(best_score, 0, MAX_BEST_SCORE)
	best_combo = clampi(best_combo, 0, MAX_BEST_COMBO)
	best_streak = clampi(best_streak, 0, MAX_BEST_STREAK)
	best_wave = clampi(best_wave, 0, MAX_BEST_WAVE)
	best_rank = best_rank if best_rank in ["S", "A", "B", "C", "-"] else "-"
	lang_code = "en" if lang_code == "en" else "vi"
	cam_sens = snappedf(clampf(cam_sens, 0.5, 2.0), 0.01)
	audio_vol = snappedf(clampf(audio_vol, 0.0, 1.0), 0.01)
	var clean_runs: Array = []
	for item in top_runs:
		var clean := _sanitize_run_entry(item)
		if not clean.is_empty():
			clean_runs.append(clean)
	top_runs = clean_runs
	_sort_and_cap_top_runs()
	var rec := {
		"best_score": best_score,
		"best_rank": best_rank,
		"best_streak": best_streak,
		"best_combo": best_combo,
		"best_wave": best_wave,
		"lang": lang_code,
		"cam_sens": cam_sens,
		"audio_vol": audio_vol,
		"invert_y": invert_y,
		"compass_obj": compass_obj,
		"bgm_enabled": bgm_enabled,
		"combat_shake": combat_shake,
		"show_dmg_nums": show_dmg_nums,
		"show_fps": show_fps,
		"top_runs": top_runs,
	}
	rec["sig"] = _compute_record_sig(rec, true, true, true, true)
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(rec))

func _record_run(r_score: int = -1, r_wave: int = -1, r_streak: int = -1, r_rank: String = "") -> void:
	var s_val := clampi(score if r_score < 0 else r_score, 0, MAX_BEST_SCORE)
	var w_val := clampi((enemies.wave_level if enemies else 1) if r_wave < 0 else r_wave, 0, MAX_BEST_WAVE)
	var st_val := clampi(maxi(parry_streak, run_best_streak) if r_streak < 0 else r_streak, 0, MAX_BEST_STREAK)
	var rk_val := r_rank if r_rank != "" else (last_wave_rank if last_wave_rank != "-" else best_rank)
	rk_val = rk_val if rk_val in ["S", "A", "B", "C", "-"] else "-"
	var dirty := max_combo > best_combo or st_val > best_streak or w_val > best_wave
	best_combo = maxi(best_combo, max_combo)
	best_streak = maxi(best_streak, st_val)
	best_wave = maxi(best_wave, w_val)
	if s_val > 0:
		top_runs.append({"score": s_val, "wave": w_val, "streak": st_val, "rank": rk_val})
		_sort_and_cap_top_runs()
		dirty = true
	if not top_runs.is_empty() and int(top_runs[0]["score"]) >= best_score:
		best_score = int(top_runs[0]["score"])
		best_rank = str(top_runs[0]["rank"])
	elif s_val > best_score:
		best_score = s_val
		best_rank = rk_val
		dirty = true
	if dirty:
		_save_records()

func has_hokage_seal() -> bool:
	return lv >= 3

func get_kunai_cooldown() -> float:
	return 0.40 * (0.80 if lv >= 3 else 1.0)

func get_parry_window() -> float:
	return 0.26 + (0.04 if lv >= 3 else 0.0)

func get_move_speed(sprinting: bool = false) -> float:
	var base := 13.2 if sprinting else 9.6
	return base * (RAMEN_SPEED_MULT if ramen_buff_t > 0.0 else 1.0)

func get_ck_regen_rate(moving: bool = false) -> float:
	var ck_mult: float = float(enemies.get_wave_modifier().get("ck_regen_mult", 1.0)) if enemies else 1.0
	var base_rate := (6.5 if moving else 14.0) * ck_mult
	return base_rate + (RAMEN_CK_REGEN if ramen_buff_t > 0.0 else 0.0)

func jump_drone_to_waypoint() -> bool:
	if not missions or not missions.has_waypoint:
		return false
	cam_mode = 1
	drone_target = missions.waypoint_pos
	clamp_drone_view()
	var en := lang_code == "en"
	var fb := "Drone jumped to Cyan Waypoint!" if en else "Drone đã bay tới Điểm hẹn Cyan!"
	var msg := pause_menu.tr_loc("TOAST_DRONE_JUMP_WP", fb) if pause_menu else fb
	missions.show_toast(msg, Color(0.18, 0.96, 1.0))
	return true

func clamp_drone_view() -> void:
	var bnd: float = city.get_map_half_bound() if city else 710.5
	drone_target.x = clampf(drone_target.x, -bnd, bnd)
	drone_target.z = clampf(drone_target.z, -bnd, bnd)
	drone_target.y = clampf(drone_target.y, DRONE_ALT_MIN, DRONE_ALT_MAX)
	drone_dist = clampf(drone_dist, DRONE_DIST_MIN, DRONE_DIST_MAX)
	cam_pitch = clampf(cam_pitch, DRONE_PITCH_MIN, DRONE_PITCH_MAX)

func _wave_score_mult() -> float:
	return float(enemies.get_wave_modifier().get("score_mult", 1.0)) if enemies else 1.0

func format_records_summary(mode: String, rnk: String = "") -> String:
	var en := lang_code == "en"
	var use_rnk := rnk if rnk != "" else (last_wave_rank if last_wave_rank != "-" else best_rank)
	var b_combo := maxi(best_combo, max_combo)
	var b_streak := maxi(best_streak, parry_streak)
	var header := ""
	if mode == "victory":
		var w_lv := enemies.wave_level if enemies else 1
		header = ("Wave %d | Rank %s | %d pts (Best: %d)\nBest Combo: x%d  |  Best Streak: x%d" if en else "Đợt %d | Rank %s | %d điểm (Kỷ lục: %d)\nCombo cao nhất: x%d  |  Chuỗi Parry: x%d") % [w_lv, use_rnk, score, best_score, b_combo, b_streak]
	elif mode == "defeat":
		header = ("Score: %d | Best: %d (%s)\nBest Combo: x%d  |  Best Streak: x%d" if en else "Điểm hiện tại: %d | Kỷ lục: %d (%s)\nCombo cao nhất: x%d  |  Chuỗi Parry: x%d") % [score, best_score, best_rank, b_combo, b_streak]
	elif mode == "pause":
		header = ("Score: %d | Best: %d (%s)\nBest Combo: x%d  |  Best Streak: x%d" if en else "Điểm: %d | Kỷ lục: %d (%s)\nCombo cao nhất: x%d  |  Chuỗi Parry: x%d") % [score, best_score, best_rank, b_combo, b_streak]
	else:
		var loc := city.location_name if city else ""
		header = ("%s  •  Best: %d (%s)\nBest Combo: x%d  |  Best Streak: x%d" if en else "%s  •  Kỷ lục: %d (%s)\nCombo cao nhất: x%d  |  Chuỗi Parry: x%d") % [loc, best_score, best_rank, b_combo, b_streak]
	var hof_hdr := pause_menu.tr_loc("MENU_HOF_HDR", "Top 3 Hall of Fame:" if en else "Bảng Vàng Top 3:") if pause_menu else ("Top 3 Hall of Fame:" if en else "Bảng Vàng Top 3:")
	var hof_lines: PackedStringArray = [hof_hdr]
	if top_runs.is_empty():
		var empty_txt := pause_menu.tr_loc("MENU_HOF_EMPTY", "No recorded runs yet" if en else "Chưa có lượt chơi nào") if pause_menu else ("No recorded runs yet" if en else "Chưa có lượt chơi nào")
		hof_lines.append(empty_txt)
	else:
		var row_fb := "#%d  %d pts · Wave %d · Streak x%d (%s)" if en else "#%d  %dđ · Đợt %d · Chuỗi x%d (%s)"
		var row_fmt := pause_menu.tr_loc("MENU_HOF_ROW", row_fb) if pause_menu else row_fb
		for i in mini(3, top_runs.size()):
			var tr_item: Dictionary = top_runs[i]
			hof_lines.append(row_fmt % [
				i + 1,
				int(tr_item.get("score", 0)),
				int(tr_item.get("wave", 1)),
				int(tr_item.get("streak", 0)),
				str(tr_item.get("rank", "-")),
			])
	return "%s\n%s" % [header, "\n".join(hof_lines)]

func _compute_wave_rank(sec: float, dmg_taken: float, m_combo: int) -> String:
	if sec <= 90.0 and dmg_taken <= 40.0 and m_combo >= 6:
		return "S"
	elif sec <= 145.0 and dmg_taken <= 85.0:
		return "A"
	elif sec <= 220.0:
		return "B"
	return "C"

func compute_parry_reward(streak: int) -> Dictionary:
	var s := maxi(1, streak)
	var extra_ck := 5.0 * float(mini(s, 4)) if s >= 2 else 0.0
	var pts := 100 * s if s >= 2 else 0
	return {"ck": 15.0 + extra_ck, "score": pts}

func _gain_exp(amount: int, pos: Vector3) -> void:
	exp_cur += amount
	if vfx:
		vfx.spawn_damage_num(pos + Vector3(0.0, 0.4, 0.0), "+%d EXP" % amount, Color(0.55, 0.96, 0.65), 0.9)
	while exp_cur >= exp_next:
		exp_cur -= exp_next
		lv += 1
		exp_next = int(exp_next * 1.35)
		max_hp += 15.0; max_ck += 15.0
		hp = max_hp; ck = max_ck
		if vfx:
			vfx.spawn_shockwave(char_pos, Color(1.0, 0.85, 0.25), 3.6, 0.55)
		_play_fanfare("mission_done")
		if missions:
			if lv == 3:
				var seal_fb := "Hokage Seal (Lv.3+): -20% Kunai CD & +0.04s Parry!" if lang_code == "en" else "Ấn Ký Hokage (Lv.3+): -20% hồi Kunai/TP & +0.04s Parry!"
				var seal_msg := pause_menu.tr_loc("TOAST_HOKAGE_SEAL", seal_fb) if pause_menu else seal_fb
				missions.show_toast(seal_msg, Color(1.0, 0.88, 0.30))
			else:
				missions.show_toast(("LEVEL UP LV.%d! (+15 HP/CK & +12%% DMG)" if lang_code == "en" else "LÊN CẤP LV.%d! (+15 HP/CK & +12%% Sát thương)") % lv, Color(1.0, 0.90, 0.35))

func _show_wave_mod_toast() -> void:
	if not enemies or not missions:
		return
	var mod := enemies.get_wave_modifier()
	var m_name := str(mod.get("name_en" if lang_code == "en" else "name_vi", ""))
	var m_desc := str(mod.get("desc_en" if lang_code == "en" else "desc_vi", ""))
	var fb := ("Wave %d: %s — %s" if lang_code == "en" else "Đợt %d: %s — %s") % [enemies.wave_level, m_name, m_desc]
	var msg := (pause_menu.tr_loc("TOAST_WAVE_MOD", fb) % [enemies.wave_level, m_name, m_desc]) if pause_menu else fb
	missions.show_toast(msg, Color.from_string(str(mod.get("hex", "#ffaa3b")), Color(1.0, 0.68, 0.25)))

func _play_fanfare(sfx_name: String, duck_sec: float = 0.9, duck_db: float = -3.0, vol_db: float = -4.0, pitch_var: float = 0.0) -> void:
	if not sfx:
		return
	sfx.play(sfx_name, pitch_var, vol_db)
	sfx.trigger_bgm_duck(duck_sec, duck_db)

func _ping_boss_spawns(clear_first: bool = true) -> void:
	if not missions or not missions.minimap_widget:
		return
	var mc := missions.minimap_widget as MissionSystem.MinimapCanvas
	if clear_first:
		mc.clear_radar_pings()
	if not enemies:
		return
	for em in enemies.get_minimap_markers():
		if bool(em.get("is_boss", false)):
			var b_xz: Vector2 = em["pos"]
			missions.trigger_radar_ping(Vector3(b_xz.x, 0.0, b_xz.y), Color(1.0, 0.25, 0.2), 1.2)

func _start_wave(next_wave: int = -1) -> void:
	if not enemies:
		return
	enemies.respawn_wave(next_wave)
	wave_start_ms = Time.get_ticks_msec()
	wave_dmg_taken = 0.0
	if missions:
		missions.reset_radar_filter(false)
		missions.set_enemy_counts(0, enemies.total_enemies)
		missions.set_wave_modifier(enemies.wave_level, enemies.get_wave_modifier())
		_ping_boss_spawns(true)

func _trigger_impact_fx(shake_amt: float, hitstop_sec: float = 0.0) -> void:
	if not combat_shake:
		cam_shake = 0.0
		hitstop_t = 0.0
		return
	if hitstop_sec > 0.0:
		hitstop_t = maxf(hitstop_t, hitstop_sec)
	if shake_amt > 0.0:
		cam_shake = maxf(cam_shake, shake_amt)

func _on_hit_landed(pos: Vector3, dmg: float, heavy: bool) -> void:
	_trigger_impact_fx(0.28 if heavy else 0.13, 0.055 if heavy else 0.028)
	combo_hits += 1
	combo_decay_t = COMBO_DECAY_WINDOW
	max_combo = maxi(max_combo, combo_hits)
	best_combo = maxi(best_combo, max_combo)
	score += int(roundf(float(int(roundf(dmg)) * mini(5, 1 + int(combo_hits / 4))) * _wave_score_mult()))
	best_score = maxi(best_score, score)
	if sfx:
		sfx.play("hit", 0.08, -5.0)
	if vfx:
		var col := Color(1.0, 0.42, 0.16) if heavy else Color(1.0, 0.92, 0.38)
		vfx.spawn_damage_num(pos, "%d%s" % [int(roundf(dmg)), "!" if heavy else ""], col, 1.25 if heavy else 1.0)
	if combo_hits >= 10 and combo_hits % 10 == 0:
		ck = minf(max_ck, ck + 8.0)
		score += 120
		best_score = maxi(best_score, score)
		if sfx:
			sfx.play("pickup", 0.04, -6.0, 1.18)
		if vfx:
			vfx.spawn_shockwave(char_pos + Vector3(0.0, 0.2, 0.0), Color(1.0, 0.85, 0.25), 2.4, 0.35)
			vfx.spawn_damage_num(char_pos + Vector3(0.0, 2.2, 0.0), "COMBO x%d! +8 CK" % combo_hits, Color(1.0, 0.88, 0.28), 1.3)
		if missions:
			var fb := "COMBO x%d! (+8 CK / +120 pts)" if lang_code == "en" else "LIÊN HOÀN x%d! (+8 CK / +120 điểm)"
			var msg := (pause_menu.tr_loc("TOAST_COMBO_MILESTONE", fb) % combo_hits) if pause_menu else (fb % combo_hits)
			missions.show_toast(msg, Color(1.0, 0.88, 0.28))

func _connect_gameplay_signals() -> void:
	pause_menu.new_wave_requested.connect(func():
		_start_wave(-1)
		_show_wave_mod_toast()
	)
	pause_menu.mute_toggled.connect(func(m: bool):
		sfx.set_muted(m)
	)
	pause_menu.bgm_toggled.connect(func(enabled: bool):
		bgm_enabled = enabled
		if sfx:
			sfx.set_bgm_enabled(bgm_enabled)
		_save_records()
	)
	pause_menu.sensitivity_changed.connect(func(v: float):
		cam_sens = snappedf(clampf(v, 0.5, 2.0), 0.01)
		_save_records()
	)
	pause_menu.volume_changed.connect(func(v: float):
		audio_vol = snappedf(clampf(v, 0.0, 1.0), 0.01)
		if sfx:
			sfx.set_volume(audio_vol)
		_save_records()
	)
	pause_menu.invert_y_toggled.connect(func(enabled: bool):
		invert_y = enabled
		_save_records()
	)
	pause_menu.compass_obj_toggled.connect(func(enabled: bool):
		compass_obj = enabled
		if missions:
			missions.set_compass_obj(compass_obj)
			if cam:
				missions.update_compass(cam)
		_save_records()
	)
	pause_menu.combat_shake_toggled.connect(func(enabled: bool):
		combat_shake = enabled
		if not combat_shake:
			cam_shake = 0.0
			hitstop_t = 0.0
		_save_records()
	)
	pause_menu.damage_numbers_toggled.connect(func(enabled: bool):
		show_dmg_nums = enabled
		if vfx:
			vfx.set_damage_numbers_enabled(show_dmg_nums)
		_save_records()
	)
	pause_menu.fps_toggled.connect(func(enabled: bool):
		show_fps = enabled
		if rpg_hud:
			rpg_hud.set_fps_visible(show_fps)
		_save_records()
	)
	pause_menu.language_changed.connect(func(code: String):
		_apply_language(code)
		if pause_menu.is_open:
			pause_menu._apply_mode_texts(pause_menu.cur_mode_str, format_records_summary(pause_menu.cur_mode_str))
		_save_records()
	)
	pause_menu.reset_records_requested.connect(func():
		_reset_records()
		max_combo = 0
		parry_streak = 0
		parry_streak_t = 0.0
		run_best_streak = 0
		last_wave_rank = "-"
		save_tamper_detected = false
		_save_records()
		if pause_menu.is_open:
			pause_menu._apply_mode_texts(pause_menu.cur_mode_str, format_records_summary(pause_menu.cur_mode_str))
		_update_hud()
		var fb := "All records cleared!" if lang_code == "en" else "Đã xóa toàn bộ kỷ lục!"
		var msg := pause_menu.tr_loc("TOAST_RECORDS_RESET", fb)
		if missions:
			missions.show_toast(msg, Color(1.0, 0.78, 0.36))
		pause_menu._set_map_status("TOAST_RECORDS_RESET", fb, "", Color(0.55, 0.96, 0.65))
		if sfx:
			sfx.play("pickup", 0.0, -6.0)
	)
	pause_menu.opened.connect(func():
		photo_look_idx = -1
		set_photo_pose(0, false)
		set_photo_vignette(false)
		set_photo_letterbox(0)
		set_photo_ev(0)
		set_photo_filter(0)
		set_photo_dof(false)
		set_photo_grid(false)
		set_photo_frozen(false, false)
		cam_pan_offset = Vector2.ZERO
		photo_sun_offset_deg = 0.0
		photo_sun_pitch_deg = _base_sun_pitch_deg
		photo_mood_idx = 0
		_sync_photo_sun()
		if sfx:
			sfx.set_menu_ducked(true)
	)
	pause_menu.resumed.connect(func():
		save_tamper_detected = false
		_held_keys.clear()
		if sfx:
			sfx.set_menu_ducked(false)
	)
	missions.scroll_collected.connect(func(_c, _t, p):
		hp = minf(max_hp, hp + 15.0)
		ck = minf(max_ck, ck + 25.0)
		score += 120
		sfx.play("pickup", 0.03, -5.0)
		_gain_exp(30, p)
	)
	missions.landmark_visited.connect(func(_nm, _v, _t, p):
		hp = minf(max_hp, hp + 20.0)
		ck = minf(max_ck, ck + 30.0)
		score += 180
		sfx.play("pickup", 0.02, -5.0)
		_gain_exp(40, p)
	)
	missions.all_missions_completed.connect(func():
		_play_fanfare("mission_done")
	)
	missions.waypoint_changed.connect(func(active: bool, pos: Vector3):
		if active:
			if vfx:
				vfx.spawn_shockwave(pos + Vector3(0.0, 0.25, 0.0), Color(0.25, 0.95, 1.0), 4.2, 0.45)
			if missions:
				missions.trigger_radar_ping(pos, Color(0.25, 0.95, 1.0), 1.1)
		if sfx:
			sfx.play("pickup", 0.03, -10.0, 1.18 if active else 0.88)
	)
	missions.drone_jump_requested.connect(jump_drone_to_waypoint)
	enemies.enemy_damaged.connect(_on_hit_landed)
	enemies.enemy_defeated.connect(func(done, total, pos, is_boss):
		missions.set_enemy_counts(done, total)
		score += int(roundf(float(250 if is_boss else 100) * _wave_score_mult()))
		sfx.play("poof", 0.06, -5.0)
		_gain_exp(90 if is_boss else 35, pos)
		var wave_cleared: bool = done >= total and total > 0
		if missions and (is_boss or wave_cleared):
			missions.trigger_radar_ping(pos, Color(1.0, 0.85, 0.25), 1.4)
		if wave_cleared:
			ramen_buff_t = 0.0
			var sec := float(Time.get_ticks_msec() - wave_start_ms) / 1000.0
			var rnk := _compute_wave_rank(sec, wave_dmg_taken, max_combo)
			last_wave_rank = rnk
			score += 400 if rnk == "S" else (250 if rnk == "A" else 120)
			var w_lv := enemies.wave_level if enemies else 1
			_record_run(score, w_lv, maxi(parry_streak, run_best_streak), rnk)
			missions.show_toast(("WAVE %d CLEARED! Rank %s | %d pts" if lang_code == "en" else "DỌN SẠCH ĐỢT %d! Rank %s | %d điểm") % [enemies.wave_level, rnk, score], Color(0.45, 1.0, 0.65))
			_play_fanfare("mission_done", 0.9, -3.0, -3.5)
			if not is_capture_mode and DisplayServer.get_name() != "headless":
				pause_menu.show_screen("victory", format_records_summary("victory", rnk))
		else:
			var e_lbl := ("Boss" if is_boss else "Rogue Ninja") if lang_code == "en" else ("Thủ Lĩnh" if is_boss else "Ninja Lưu Vong")
			missions.show_toast(("Defeated %s (%d/%d)!" if lang_code == "en" else "Hạ gục %s (%d/%d)!") % [e_lbl, done, total], Color(1.0, 0.56, 0.48))
	)
	enemies.boss_stance_broken.connect(func(pos: Vector3, _boss_title: String):
		_trigger_impact_fx(0.30, 0.07)
		var sb_fb := "STANCE BROKEN! x1.5 DMG" if lang_code == "en" else "PHÁ THẾ! x1.5 ST"
		var sb_msg := pause_menu.tr_loc("TOAST_STANCE_BREAK", sb_fb) if pause_menu else sb_fb
		if vfx:
			vfx.spawn_shockwave(pos, Color(1.0, 0.72, 0.14), 4.8, 0.55)
			var f_lbl := "STANCE BROKEN!" if lang_code == "en" else "PHÁ THẾ!"
			vfx.spawn_damage_num(pos + Vector3(0.0, 1.58, 0.0), f_lbl, Color(1.0, 0.88, 0.22), 1.15)
		if missions:
			missions.show_toast(sb_msg, Color(1.0, 0.86, 0.20))
		if sfx:
			sfx.play("rasengan_burst", 0.04, -3.5)
	)
	enemies.stance_finisher_landed.connect(func(pos: Vector3, dmg: float, is_deep: bool = false):
		_trigger_impact_fx(0.46 if is_deep else 0.36, 0.11 if is_deep else 0.085)
		var cd_suf := ""
		if is_deep:
			ck = minf(max_ck, ck + 20.0)
			var shaved := shave_skill_cooldowns(1.5)
			cd_suf = format_cd_shave_suffix(shaved, lang_code)
			if rpg_hud:
				rpg_hud.flash_chakra_surge(0.4, shaved)
			if missions:
				var df_msg := ("DEEP FINISHER! +20 CK" if lang_code == "en" else "KẾT LIỄU SÂU! +20 CK") + cd_suf
				missions.show_toast(df_msg, Color(0.62, 0.96, 1.0))
			if sfx:
				sfx.play("pickup", 0.02, -4.0, 1.55)
		if vfx:
			var sw_col := Color(0.55, 0.92, 1.0) if is_deep else Color(1.0, 0.62, 0.12)
			vfx.spawn_shockwave(pos, sw_col, 5.8 if is_deep else 5.0, 0.54 if is_deep else 0.48)
			var fn_txt := (("DEEP FINISHER! -%d\n+20 CK" if lang_code == "en" else "KẾT LIỄU SÂU! -%d\n+20 CK") % int(roundf(dmg)) + cd_suf) if is_deep else (("FINISHER! -%d" if lang_code == "en" else "KẾT LIỄU! -%d") % int(roundf(dmg)))
			vfx.spawn_damage_num(pos + Vector3(0.0, 1.60 if is_deep else 1.95, 0.0), fn_txt, Color(0.62, 0.96, 1.0) if is_deep else Color(1.0, 0.86, 0.18), 1.45 if is_deep else 1.35)
	)
	enemies.boss_phase2_entered.connect(func(pos: Vector3, _boss_title: String):
		_trigger_impact_fx(0.32, 0.06)
		var p2_fb := "BOSS PHASE 2: HOKAGE FURY!" if lang_code == "en" else "BOSS PHA 2: CUỒNG NỘ!"
		var p2_msg := pause_menu.tr_loc("TOAST_BOSS_PHASE2", p2_fb) if pause_menu else p2_fb
		if vfx:
			vfx.spawn_shockwave(pos, Color(1.0, 0.24, 0.14), 5.2, 0.58)
			vfx.spawn_shockwave(pos + Vector3(0.0, 0.2, 0.0), Color(1.0, 0.84, 0.20), 3.8, 0.48)
			vfx.spawn_damage_num(pos + Vector3(0.0, 2.55, 0.0), "PHASE 2: ENRAGE!" if lang_code == "en" else "PHA 2: CUỒNG NỘ!", Color(1.0, 0.42, 0.14), 1.25)
		if missions:
			missions.show_toast(p2_msg, Color(1.0, 0.42, 0.18))
			missions.trigger_radar_ping(pos, Color(1.0, 0.46, 0.12), 1.6)
		_play_fanfare("phase2_roar", 1.4, SfxManager.BGM_EVENT_DUCK_DB, -2.5, 0.03)
	)
	enemies.boss_stance_recovered.connect(func(pos: Vector3):
		if vfx:
			vfx.spawn_shockwave(pos, Color(0.76, 0.90, 1.0), 3.6, 0.38)
			var sr_lbl := "STANCE RECOVERED!" if lang_code == "en" else "HỒI THẾ!"
			vfx.spawn_damage_num(pos + Vector3(0.0, 1.75, 0.0), sr_lbl, Color(0.82, 0.94, 1.0), 1.05)
		if sfx:
			sfx.play("poof", 0.04, -5.0, 1.18)
		var to_player := Vector2(char_pos.x - pos.x, char_pos.z - pos.z)
		var dist := to_player.length()
		if dist < 2.8:
			var push_dir := to_player / dist if dist > 0.05 else (-facing_dir if facing_dir.length_squared() > 0.01 else Vector2(0.0, 1.0))
			hurt_vel = Vector3(push_dir.x, 0.0, push_dir.y) * 5.2
	)
	enemies.boss_stance_vulnerable.connect(func(pos: Vector3):
		if vfx:
			vfx.spawn_shockwave(pos + Vector3(0.0, 0.25, 0.0), Color(1.0, 0.92, 0.30), 2.8, 0.32)
			var v_lbl := "VULNERABLE!" if lang_code == "en" else "MỞ THẾ!"
			vfx.spawn_damage_num(pos + Vector3(0.0, 1.85, 0.0), v_lbl, Color(1.0, 0.94, 0.36), 1.05)
		if sfx:
			sfx.play("kunai", 0.03, -4.5, 1.85)
	)
	enemies.boss_regen_interrupted.connect(func(pos: Vector3):
		if vfx:
			vfx.spawn_shockwave(pos + Vector3(0.0, 0.25, 0.0), Color(1.0, 0.72, 0.16), 1.6, 0.28)
			var ri_lbl := "REGEN INTERRUPTED!" if lang_code == "en" else "NGẮT HỒI THẾ!"
			vfx.spawn_damage_num(pos + Vector3(0.0, 1.98, 0.0), ri_lbl, Color(1.0, 0.80, 0.22), 1.05)
		if sfx:
			sfx.play("kunai", 0.03, -6.5, 1.65)
	)
	enemies.boss_stance_locked.connect(func(pos: Vector3):
		if vfx:
			var sl_lbl := "STANCE LOCKED!" if lang_code == "en" else "KHÓA THẾ!"
			vfx.spawn_damage_num(pos + Vector3(0.35, 1.75, 0.0), sl_lbl, Color(0.68, 0.92, 1.0), 1.08)
		if sfx:
			sfx.play("pickup", 0.02, -5.0, 1.45)
	)
	enemies.boss_deep_break.connect(func(pos: Vector3):
		if vfx:
			vfx.spawn_shockwave(pos + Vector3(0.0, 0.15, 0.0), Color(0.55, 0.92, 1.0), 5.6, 0.52)
			var db_lbl := "DEEP BREAK! +0.6s" if lang_code == "en" else "PHÁ SÂU! +0.6s"
			vfx.spawn_damage_num(pos + Vector3(1.45, 1.15, 0.0), db_lbl, Color(0.62, 0.96, 1.0), 1.0)
	)
	enemies.attack_telegraph_cue.connect(func(_pos: Vector3, is_boss: bool):
		if sfx:
			sfx.play("kunai", 0.03, -8.0 if is_boss else -11.0, 1.45 if is_boss else 1.65)
	)
	enemies.projectile_deflected.connect(func(pos: Vector3, count: int = 1):
		if vfx:
			vfx.spawn_shockwave(pos, Color(1.0, 0.90, 0.28), 1.6 + 0.25 * float(mini(count - 1, 4)), 0.24)
			var d_lbl := (("DEFLECT x%d!" % count) if lang_code == "en" else ("PHẢN ĐÒN x%d!" % count)) if count >= 2 else ("DEFLECT!" if lang_code == "en" else "PHẢN ĐÒN!")
			vfx.spawn_damage_num(pos + Vector3(0.0, 0.38, 0.0), d_lbl, Color(1.0, 0.92, 0.32), 1.28 if count >= 2 else 1.15)
		if sfx:
			sfx.play("kunai", 0.03, -4.5, clampf(1.55 + 0.12 * float(mini(count - 1, 4)), 1.55, 2.15))
	)
	enemies.player_hit.connect(func(dmg, kdir):
		if dash_timer > 0.0 or rasengan_state == 2 or invuln_t > 0.0:
			return
		if is_blocking and parry_window_t > 0.0:
			parry_window_t = 0.0
			invuln_t = 0.35
			parry_streak = (parry_streak + 1) if parry_streak_t > 0.0 else 1
			run_best_streak = maxi(run_best_streak, parry_streak)
			parry_streak_t = PARRY_STREAK_WINDOW
			if parry_streak > best_streak:
				best_streak = parry_streak
				_save_records()
			var reward := compute_parry_reward(parry_streak)
			var ck_gain: float = float(reward["ck"])
			var bonus_pts: int = int(roundf(float(reward["score"]) * _wave_score_mult()))
			ck = minf(max_ck, ck + ck_gain)
			score += bonus_pts
			if vfx:
				vfx.spawn_shockwave(char_pos, Color(1.0, 0.85, 0.25), 2.8, 0.35)
				var p_txt := ("PARRY x%d! +%d CK" % [parry_streak, int(ck_gain)]) if parry_streak >= 2 else "PARRY! +15 CK"
				vfx.spawn_damage_num(char_pos, p_txt, Color(1.0, 0.9, 0.3), 1.2 if parry_streak >= 2 else 1.1)
			if parry_streak >= 2 and missions:
				var fb := ("PARRY STREAK x%d! (+%d CK / +%d pts)" if lang_code == "en" else "CHUỖI PHẢN ĐÒN x%d! (+%d CK / +%d điểm)") % [parry_streak, int(ck_gain), bonus_pts]
				var msg := (pause_menu.tr_loc("TOAST_PARRY_STREAK", fb) % [parry_streak, int(ck_gain), bonus_pts]) if pause_menu else fb
				missions.show_toast(msg, Color(1.0, 0.86, 0.25))
			if sfx:
				sfx.play_parry_streak(parry_streak)
			if enemies:
				enemies.handle_parry(char_pos)
			return
		parry_streak = 0
		parry_streak_t = 0.0
		var actual_dmg: float = dmg * (0.25 if is_blocking else 1.0)
		hp = maxf(0.0, hp - actual_dmg)
		wave_dmg_taken += actual_dmg
		invuln_t = 0.45
		sfx.play("hit", 0.08, -4.0)
		_trigger_impact_fx(0.22)
		hurt_vel = Vector3(kdir.x, 0.0, kdir.y) * (2.5 if is_blocking else 6.0)
		if hp <= 0.0:
			ramen_buff_t = 0.0
			ramen_cd = 0.0
			_record_run(score, enemies.wave_level if enemies else 1, maxi(parry_streak, run_best_streak), last_wave_rank)
			run_best_streak = 0
			hp = max_hp; ck = max_ck
			if hero: hero.trigger_action("Knockdown")
			missions.show_toast("Respawned at start!" if lang_code == "en" else "Hồi phục tại điểm xuất phát!", Color(1.0, 0.45, 0.42))
			_ensure_clear_spawn()
			if not is_capture_mode and DisplayServer.get_name() != "headless":
				pause_menu.show_screen("defeat", format_records_summary("defeat"))
		elif hero and not is_blocking:
			hero.trigger_action("Hit_Stagger")
	)
	enemies.orb_collected.connect(func(pos: Vector3):
		var orb_ck_bonus: float = float(enemies.get_wave_modifier().get("orb_ck_bonus", 0.0)) if enemies else 0.0
		var ck_gain := 20.0 + orb_ck_bonus
		hp = minf(max_hp, hp + 12.0)
		ck = minf(max_ck, ck + ck_gain)
		if sfx:
			sfx.play("pickup", 0.04, -5.0)
		if vfx:
			vfx.spawn_shockwave(pos - Vector3(0.0, 0.65, 0.0), Color(0.28, 0.98, 0.72), 1.8, 0.30)
			vfx.spawn_damage_num(pos, "+12 HP / +%d CK" % int(ck_gain), Color(0.38, 1.0, 0.75), 0.92)
		if missions:
			if orb_ck_bonus > 0.0:
				var m_str := ("Chakra Surge Orb: +12 HP / +%d CK" if lang_code == "en" else "Ngọc Bùng Nổ: +12 HP / +%d CK") % int(ck_gain)
				missions.show_toast(m_str, Color(0.38, 1.0, 0.75))
			else:
				var msg := pause_menu.tr_loc("TOAST_ORB", "Chakra Orb: +12 HP / +20 CK" if lang_code == "en" else "Hấp thụ Ngọc: +12 HP / +20 CK") if pause_menu else ("Chakra Orb: +12 HP / +20 CK" if lang_code == "en" else "Hấp thụ Ngọc: +12 HP / +20 CK")
				missions.show_toast(msg, Color(0.38, 1.0, 0.75))
	)

func _ensure_clear_spawn() -> void:
	# Use data-driven obstacle-free spawn from JSON, with radial safety search if shifted
	var base_xz := city.spawn_xz
	for off in [Vector2.ZERO, Vector2(8, 8), Vector2(-8, 8), Vector2(0, 18), Vector2(18, 0), Vector2(-18, -18)]:
		var c: Vector2 = base_xz + off
		if not city.is_blocked(c.x, c.y, 0.55):
			char_pos = Vector3(c.x, 0.25, c.y)
			comp_pos = Vector3(c.x + 1.2, 0.25, c.y + 1.2)
			return
	char_pos = Vector3(base_xz.x, 0.25, base_xz.y)
	comp_pos = Vector3(base_xz.x + 1.2, 0.25, base_xz.y + 1.2)

func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.60, 0.78, 0.94)
	sky_mat.sky_horizon_color = Color(0.92, 0.94, 0.96)
	_sky_mat = sky_mat
	_base_sky_top = sky_mat.sky_top_color
	_base_sky_horizon = sky_mat.sky_horizon_color
	sky_mat.ground_bottom_color = Color(0.88, 0.87, 0.84)
	sky_mat.ground_horizon_color = Color(0.92, 0.93, 0.92)
	sky.sky_material = sky_mat
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.74, 0.80, 0.88)
	_base_ambient_color = env.ambient_light_color
	env.ambient_light_energy = 0.52
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.adjustment_enabled = false
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.0
	env.adjustment_saturation = 1.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.92, 0.94, 0.95)
	_base_fog_color = env.fog_light_color
	env.fog_depth_begin = 1150.0
	env.fog_depth_end = 2800.0
	we.environment = env
	world_env = we
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, -28, 0)
	_base_sun_yaw_deg = sun.rotation_degrees.y
	_base_sun_pitch_deg = sun.rotation_degrees.x
	photo_sun_pitch_deg = _base_sun_pitch_deg
	sun.light_color = Color(1.0, 0.97, 0.92)
	sun.light_energy = 0.98
	_base_sun_color = sun.light_color
	_base_sun_energy = sun.light_energy
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.80
	sun.shadow_blur = 0.35
	sun.directional_shadow_max_distance = 200.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-45, 130, 0)
	fill.light_color = Color(0.78, 0.86, 0.96)
	fill.light_energy = 0.18
	add_child(fill)

	cam = Camera3D.new()
	cam.fov = CAM_DEFAULT_FOV
	cam.near = 1.8
	cam.far = 3200.0
	var cam_attr := CameraAttributesPractical.new()
	cam_attr.dof_blur_far_enabled = false
	cam_attr.dof_blur_far_transition = 8.0
	cam_attr.dof_blur_amount = 0.16
	cam.attributes = cam_attr
	if is_capture_mode and OS.get_environment("HERO_CLOSEUP") == "":
		cam.position = Vector3(-240.0, 270.0, 760.0)
		add_child(cam)
		cam.look_at(Vector3(20.0, 0.0, -50.0), Vector3.UP)
	else:
		cam.near = 0.25
		cam.position = char_pos + Vector3(0.0, 15.0, 22.0)
		add_child(cam)
		cam.look_at(char_pos + Vector3(0.0, 1.0, -4.0), Vector3.UP)
	cam.current = true

func _set_mouse_look(active: bool) -> void:
	mouse_look = active
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED if active else Input.MOUSE_MODE_VISIBLE)
	if missions:
		var msg := ("Free Mouse Look: ON (Esc/V to exit)" if active else "Free Mouse Look: OFF") if lang_code == "en" else ("Xoay chuột tự do: BẬT (Esc/V để thoát)" if active else "Xoay chuột tự do: TẮT")
		missions.show_toast(msg, Color(0.62, 0.92, 1.0))

func _soft_lock(max_r: float) -> Dictionary:
	if not enemies:
		return {}
	var tgt := enemies.get_lock_target(char_pos, max_r, facing_dir)
	if not tgt.is_empty():
		facing_dir = tgt["dir2"]
		if cam_mode == 0 and not rmb_held and not mouse_look:
			var lock_yaw := atan2(-facing_dir.x, -facing_dir.y)
			cam_yaw = lerp_angle(cam_yaw, lock_yaw, 0.22)
	return tgt

func _reset_updraft_glide() -> void:
	updraft_glide_t = 0.0
	updraft_wind_dash_active = false
	updraft_wind_dash_used = false

func _do_dash() -> void:
	if dash_cd > 0.0:
		return
	dash_timer = 0.24
	dash_cd = 0.50
	skill_cds["dash"] = 0.50
	dash_dir = facing_dir
	if not is_grounded and updraft_glide_t > 0.0 and not updraft_wind_dash_used:
		updraft_wind_dash_used = true
		updraft_wind_dash_active = true
		if vfx:
			vfx.spawn_shockwave(char_pos + Vector3(0.0, 0.7, 0.0), Color(0.25, 0.95, 1.0), 2.4, 0.35)
			var wlbl := "WIND GLIDE!" if lang_code == "en" else "LƯỚT GIÓ!"
			vfx.spawn_damage_num(char_pos + Vector3(0.0, 1.45, 0.0), wlbl, Color(0.14, 1.0, 1.0), 1.12)
	else:
		updraft_wind_dash_active = false
	if hero: hero.trigger_dash()
	if sfx: sfx.play("dash", 0.06, -7.0)
	for cl in clones: cl["node"].trigger_dash()

func _do_melee() -> void:
	if rasengan_state != 0:
		return
	var tgt := _soft_lock(8.5)
	var atk_anims := ["Attack_1", "Attack_2", "Attack_3"]
	var aname: String = atk_anims[combo_step]
	combo_step = (combo_step + 1) % 3
	combo_reset_timer = 0.75
	action_lock = 0.22
	var step_m := 0.70 if not tgt.is_empty() and float(tgt["dist"]) > 1.8 else 0.45
	if not city.is_blocked(char_pos.x + facing_dir.x * step_m, char_pos.z, 0.38, char_pos.y):
		char_pos.x += facing_dir.x * step_m
	if not city.is_blocked(char_pos.x, char_pos.z + facing_dir.y * step_m, 0.38, char_pos.y):
		char_pos.z += facing_dir.y * step_m
	if aname == "Attack_3" and is_grounded:
		char_vy = 3.6
		is_grounded = false
	if hero: hero.trigger_action(aname)
	if vfx: vfx.spawn_slash(char_pos, facing_dir, combo_step)
	if sfx: sfx.play("attack", 0.08, -7.0)
	if enemies:
		var lv_mult := 1.0 + float(lv - 1) * 0.12
		var is_finisher := aname == "Attack_3"
		var dmg := (34.0 if is_finisher else 22.0) * lv_mult
		var kb := 9.0 if is_finisher else 4.2
		var s_dmg := 32.0 if is_finisher else 10.0
		enemies.apply_melee_hit(char_pos, facing_dir, 2.85, dmg, kb, is_finisher, s_dmg)
	for cl in clones: cl["node"].trigger_action(aname)

func shave_skill_cooldowns(amount: float = 1.5) -> Array:
	var shaved: Array = []
	if amount <= 0.0:
		return shaved
	for k in SKILL_SHAVE_KEYS:
		var cur: float = float(skill_cds.get(k, 0.0))
		if cur > 0.0:
			skill_cds[k] = maxf(0.0, cur - amount)
			shaved.append(k)
	return shaved

static func format_cd_shave_suffix(shaved: Array, lang: String = "en") -> String:
	if shaved.is_empty():
		return ""
	return " · -1.5s CD" if lang == "en" else " · -1.5s HỒI CHIÊU"

func _do_rasengan() -> void:
	if rasengan_state != 0 or skill_cds["rasengan"] > 0.0 or ck < 30.0:
		return
	_soft_lock(12.0)
	ck -= 30.0
	skill_cds["rasengan"] = maxf(2.2, 3.5 - float(lv - 1) * 0.25)
	rasengan_state = 1
	rasengan_timer = 0.48
	rasengan_hit_done = false
	if hero:
		hero.set_rasengan_visible(true)
		hero.trigger_action("Rasengan_Charge")
	if sfx: sfx.play("rasengan_charge", 0.03, -6.0)

func _do_kunai() -> void:
	if rasengan_state != 0:
		return
	# Hiraishin recast: teleport directly to active flying Kunai!
	if not kunais.is_empty() and ck >= 15.0:
		var origin_pos := char_pos
		var kpos: Vector3 = kunais.back()["node"].position
		var xz := city.find_clear_ground(Vector2(kpos.x, kpos.z), 0.0, 4.0)
		var fy := city.get_floor_height(xz.x, xz.y, kpos.y)
		char_pos = Vector3(xz.x, maxf(fy, kpos.y - 0.6), xz.y)
		ck -= 15.0
		invuln_t = 0.35
		_trigger_impact_fx(0.14)
		for item in kunais:
			item["node"].queue_free()
		kunais.clear()
		if hero: hero.trigger_smoke_burst()
		if vfx: vfx.spawn_hiraishin_flash(origin_pos, char_pos)
		if sfx: sfx.play("poof", 0.05, -5.0)
		if missions: missions.show_toast("Flying Raijin (Hiraishin)!" if lang_code == "en" else "Phi Lôi Thần (Hiraishin)!", Color(1.0, 0.88, 0.32))
		return
	if skill_cds["kunai"] > 0.0 or ck < 8.0:
		return
	var tgt := _soft_lock(24.0)
	ck -= 8.0
	skill_cds["kunai"] = get_kunai_cooldown()
	action_lock = 0.18
	if hero: hero.trigger_action("Throw")
	if sfx: sfx.play("kunai", 0.06, -8.0)
	var aim3 := Vector3(facing_dir.x, -0.015, facing_dir.y).normalized()
	if not tgt.is_empty():
		var start_p := char_pos + Vector3(facing_dir.x * 0.45, 1.15, facing_dir.y * 0.45)
		var target_p: Vector3 = tgt["pos"] + Vector3(0.0, 0.95, 0.0)
		aim3 = (target_p - start_p).normalized()
	_spawn_kunai(aim3)

func _do_chidori() -> void:
	if lv < 2 or rasengan_state != 0 or skill_cds["chidori"] > 0.0 or ck < 45.0:
		return
	_soft_lock(14.0)
	ck -= 45.0
	skill_cds["chidori"] = 4.5
	action_lock = 0.25
	invuln_t = 0.35
	var lunge_m := 3.5
	for step_i in 5:
		var s := lunge_m / 5.0
		if not city.is_blocked(char_pos.x + facing_dir.x * s, char_pos.z, 0.38, char_pos.y): char_pos.x += facing_dir.x * s
		if not city.is_blocked(char_pos.x, char_pos.z + facing_dir.y * s, 0.38, char_pos.y): char_pos.z += facing_dir.y * s
	if hero:
		hero.trigger_action("Rasengan_Dash")
		hero.trigger_smoke_burst()
	var impact := char_pos + Vector3(facing_dir.x, 0.0, facing_dir.y) * 0.8
	if vfx:
		vfx.spawn_shockwave(impact, Color(0.50, 0.94, 1.0), 3.8, 0.40)
	if sfx:
		sfx.play("rasengan_burst", 0.16, -4.0)
	if enemies:
		var dmg := 68.0 * (1.0 + float(lv - 1) * 0.12)
		enemies.apply_aoe_hit(impact, 3.1, dmg, 12.0, true, 48.0)

func _do_clones() -> void:
	if skill_cds["clones"] > 0.0 or ck < 35.0:
		return
	ck -= 35.0
	skill_cds["clones"] = 8.0
	if hero:
		hero.trigger_action("KageBunshin")
		hero.trigger_smoke_burst()
	if sfx: sfx.play("poof", 0.05, -6.0)
	_spawn_clones()

func _try_world_quick_ping(screen_pos: Vector2) -> bool:
	if not missions or not cam:
		return false
	var bnd := city.get_map_half_bound() if city else 710.5
	var proj := missions.project_screen_to_city_ground(cam, screen_pos, bnd)
	if not bool(proj["hit"]):
		return false
	missions.ping_waypoint_at(proj["pos"])
	return true

func _unhandled_input(event: InputEvent) -> void:
	if is_capture_mode:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			if cam_mode == 1:
				drone_dist -= maxf(2.5, drone_dist * 0.14)
				clamp_drone_view()
			else:
				var step := 0.12 if cam_zoom < 2.0 else 0.25
				var min_zoom: float = PLAY_ZOOM_MIN if hud_visible else PHOTO_ZOOM_MIN
				cam_zoom = clampf(cam_zoom - step, min_zoom, PLAY_ZOOM_MAX)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			if cam_mode == 1:
				drone_dist += maxf(2.5, drone_dist * 0.14)
				clamp_drone_view()
			else:
				var step := 0.12 if cam_zoom < 2.0 else 0.25
				var min_zoom: float = PLAY_ZOOM_MIN if hud_visible else PHOTO_ZOOM_MIN
				cam_zoom = clampf(cam_zoom + step, min_zoom, PLAY_ZOOM_MAX)
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			if not mb.pressed:
				if mb.button_index == MOUSE_BUTTON_RIGHT:
					rmb_held = false
			elif cam_mode == 1 or mb.alt_pressed:
				_try_world_quick_ping(mb.position)
			elif mb.button_index == MOUSE_BUTTON_RIGHT:
				rmb_held = true
			else:
				_set_mouse_look(not mouse_look)
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and cam_mode == 0 and not photo_frozen:
			_do_melee()
	elif event is InputEventMouseMotion and (rmb_held or mouse_look):
		var mm := event as InputEventMouseMotion
		cam_yaw = wrapf(cam_yaw - mm.relative.x * 0.0045 * cam_sens, -PI, PI)
		var y_sign: float = -1.0 if invert_y else 1.0
		var min_p := DRONE_PITCH_MIN if cam_mode == 1 else 0.22
		var max_p := DRONE_PITCH_MAX if cam_mode == 1 else 1.22
		cam_pitch = clampf(cam_pitch + mm.relative.y * 0.0035 * cam_sens * y_sign, min_p, max_p)
	elif event is InputEventKey and not event.echo:
		if event.keycode in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_CTRL, KEY_SHIFT, KEY_E, KEY_Q, KEY_SPACE, KEY_C, KEY_Z, KEY_X, KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_COMMA, KEY_PERIOD, KEY_SEMICOLON, KEY_APOSTROPHE]:
			if event.pressed:
				_held_keys[event.keycode] = true
			else:
				_held_keys.erase(event.keycode)
		if not event.pressed:
			return
		if event.keycode == KEY_ESCAPE:
			if mouse_look:
				_set_mouse_look(false)
			elif pause_menu:
				pause_menu.sync_mute(sfx.muted if sfx else false)
				if pause_menu.is_open:
					pause_menu.toggle_open(false)
				else:
					pause_menu.show_screen("pause", format_records_summary("pause"))
					if save_tamper_detected:
						_show_tamper_notice()
		elif event.keycode == KEY_V and not get_tree().paused:
			if not hud_visible:
				set_photo_vignette(not photo_vignette)
			elif missions:
				if event.shift_pressed:
					missions.reset_radar_filter(true)
				else:
					missions.cycle_radar_filter(true)
		elif event.keycode == KEY_F1 and rpg_hud:
			rpg_hud.toggle_help()
			if rpg_hud.help_visible and mouse_look:
				_set_mouse_look(false)
		elif event.keycode == KEY_H and not get_tree().paused:
			toggle_hud()
		elif event.keycode == KEY_P and not get_tree().paused:
			if not hud_visible:
				set_photo_frozen(not photo_frozen)
		elif event.keycode == KEY_T and not hud_visible and not get_tree().paused:
			set_photo_grid(not photo_grid)
		elif event.keycode == KEY_O and not hud_visible and not get_tree().paused:
			set_photo_dof(not photo_dof)
		elif event.keycode == KEY_K and not hud_visible and not get_tree().paused:
			cycle_photo_filter()
		elif event.keycode == KEY_MINUS and not hud_visible and not get_tree().paused:
			set_photo_ev(photo_ev_stops - 1)
		elif event.keycode == KEY_EQUAL and not hud_visible and not get_tree().paused:
			set_photo_ev(photo_ev_stops + 1)
		elif event.keycode == KEY_L and not hud_visible and not get_tree().paused:
			cycle_photo_letterbox()
		elif event.keycode == KEY_J and not hud_visible and not get_tree().paused:
			cycle_photo_look()
		elif (event.keycode == KEY_1 or event.keycode == KEY_2 or event.keycode == KEY_3) and not hud_visible and not get_tree().paused:
			apply_photo_angle(event.keycode - KEY_1)
		elif event.keycode == KEY_Y and not hud_visible and not get_tree().paused:
			cycle_photo_pose()
		elif event.keycode == KEY_U and not hud_visible and not get_tree().paused:
			cycle_photo_mood()
		elif event.keycode == KEY_C and not hud_visible and not get_tree().paused:
			cam_roll_deg = 0.0
			cam_fov_deg = CAM_DEFAULT_FOV
			cam_pan_offset = Vector2.ZERO
			photo_sun_offset_deg = 0.0
			photo_sun_pitch_deg = _base_sun_pitch_deg
			photo_mood_idx = 0
			_sync_photo_sun()
			if cam:
				cam.fov = cam_fov_deg
			photo_look_idx = -1
			set_photo_pose(0, false)
			set_photo_vignette(false)
			set_photo_letterbox(0)
			set_photo_ev(0)
			set_photo_filter(0)
			set_photo_dof(false)
			if photo_grid:
				_sync_photo_lens()
		elif event.keycode == KEY_F12:
			take_user_screenshot()
		elif event.keycode == KEY_M and sfx:
			var now_muted := sfx.toggle_mute()
			if pause_menu:
				pause_menu.sync_mute(now_muted)
		elif event.keycode == KEY_TAB:
			cam_mode = 1 - cam_mode
			if cam_mode == 1:
				drone_target = Vector3(char_pos.x, 0.0, char_pos.z)
				clamp_drone_view()
			else:
				cam_zoom = clampf(cam_zoom, 0.55, 2.2)
		elif event.keycode == KEY_N and missions:
			missions.toggle_minimap_zoom()
		elif event.keycode == KEY_G and missions:
			if event.alt_pressed:
				jump_drone_to_waypoint()
			else:
				var wp_ref: Vector3 = char_pos if cam_mode == 0 else drone_target
				missions.toggle_or_set_waypoint(wp_ref, event.shift_pressed)
		elif event.keycode == KEY_F5:
			if score > 0:
				_record_run()
			_held_keys.clear()
			cam_mode = 0; cam_zoom = 1.0; cam_yaw = 0.0; cam_yaw_smooth = 0.0; cam_dist_smooth = 24.0; cam_pitch = 0.56; drone_dist = 76.8
			cam_pan_offset = Vector2.ZERO
			photo_sun_offset_deg = 0.0
			photo_sun_pitch_deg = _base_sun_pitch_deg
			_sync_photo_sun()
			char_vy = 0.0; is_grounded = true; is_climbing = false
			dash_timer = 0.0; slide_timer = 0.0; rasengan_state = 0
			_reset_updraft_glide()
			for k in skill_cds: skill_cds[k] = 0.0
			parry_streak = 0; parry_streak_t = 0.0; run_best_streak = 0
			ramen_buff_t = 0.0; ramen_cd = 0.0
			score = 0; combo_hits = 0; combo_decay_t = 0.0; max_combo = 0; last_wave_rank = "-"
			hp = max_hp; ck = max_ck
			if hero: hero.set_rasengan_visible(false)
			if missions:
				missions.set_low_hp_aid(false)
				missions.clear_waypoint()
				missions.clear_card_hover()
				missions.clear_minimap_hover()
				missions.reset_radar_filter()
				missions.reset_shutter_flash()
			if rpg_hud:
				rpg_hud.reset_ck_flash()
			set_hud_visible(true)
			if sfx:
				sfx.bgm_duck_t = 0.0
				sfx.bgm_duck_db = 0.0
				sfx.set_menu_ducked(false)
			_clear_clones()
			for pad in _updraft_pads:
				pad["cd"] = 0.0
			_sync_updraft_minimap()
			_start_wave(1)
			_ensure_clear_spawn()
		elif photo_frozen:
			return
		elif event.keycode == KEY_SPACE and cam_mode == 0:
			if is_grounded or is_climbing:
				is_climbing = false
				char_vy = 7.8
				is_grounded = false
				air_jumps = 1
				if hero: hero.trigger_jump()
				if sfx: sfx.play("jump", 0.08, -9.0)
				for cl in clones: cl["node"].trigger_jump()
			elif air_jumps > 0:
				air_jumps -= 1
				char_vy = 8.2
				if hero: hero.trigger_action("DoubleJump")
				if sfx: sfx.play("jump", 0.10, -8.0)
				for cl in clones: cl["node"].trigger_action("DoubleJump")
		elif (event.keycode == KEY_SHIFT or event.keycode == KEY_F) and cam_mode == 0:
			_do_dash()
		elif event.keycode == KEY_C and cam_mode == 0 and is_grounded and slide_timer <= 0.0:
			if was_sprinting > 0.05 or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_D):
				slide_timer = 0.44
				dash_dir = facing_dir
				if hero: hero.trigger_action("Slide")
				if sfx: sfx.play("dash", 0.08, -9.0)
				for cl in clones: cl["node"].trigger_action("Slide")
		elif event.keycode == KEY_J and cam_mode == 0:
			_do_melee()
		elif (event.keycode == KEY_E or event.keycode == KEY_1 or event.keycode == KEY_K) and cam_mode == 0 and hud_visible:
			_do_rasengan()
		elif (event.keycode == KEY_Q or event.keycode == KEY_2 or event.keycode == KEY_L) and cam_mode == 0 and hud_visible:
			_do_kunai()
		elif (event.keycode == KEY_R or event.keycode == KEY_3 or event.keycode == KEY_U) and cam_mode == 0:
			_do_clones()
		elif event.keycode == KEY_4 and cam_mode == 0:
			_do_chidori()
		elif event.keycode == KEY_Z and cam_mode == 0 and hud_visible:
			if hero: hero.trigger_action("Pose_Hokage")
		elif event.keycode == KEY_X and cam_mode == 0 and hud_visible:
			if hero: hero.trigger_action("Wave")
		elif event.keycode == KEY_H and cam_mode == 0:
			var hit_seq := ["Hit_Stagger", "Knockdown", "GetUp"]
			if hero: hero.trigger_action(hit_seq[hit_test_step])
			hit_test_step = (hit_test_step + 1) % 3

func _process(delta: float) -> void:
	if is_capture_mode:
		var pose_env := OS.get_environment("HERO_POSE")
		var dt_c := minf(delta, 0.05)
		if pose_env == "run":
			hero.update_hero(dt_c, Vector2(0.0, -1.0), 1.0, true)
		elif pose_env == "walk":
			hero.update_hero(dt_c, Vector2(0.0, -1.0), 0.52, true)
		elif pose_env == "rasengan":
			hero.set_rasengan_visible(true)
			hero.update_hero(dt_c, Vector2(0.0, -1.0), 0.0, true)
		elif pose_env == "slide":
			hero.update_hero(dt_c, Vector2(0.0, -1.0), 0.0, true)
		elif pose_env == "attack3":
			hero.update_hero(dt_c, Vector2(0.0, -1.0), 0.0, true)
		elif pose_env == "cross":
			hero.update_hero(dt_c, Vector2(0.0, -1.0), 0.0, true)
			hero.set_mode("idle_cross")
		if OS.get_environment("HERO_BENCH") != "" or OS.get_environment("HERO_SHOW_HUD") != "":
			_update_hud()
			if OS.get_environment("HERO_SHOW_HUD") != "":
				if not clones.is_empty(): _update_clones(dt_c)
				if enemies: enemies.update_enemies(dt_c, char_pos)
				if missions: missions.update_missions(dt_c, char_pos, facing_dir, enemies.get_minimap_markers() if enemies else [])
				hero.update_hero(dt_c, facing_dir, 0.0, not (pose_env in ["sprint88_wind_updraft", "sprint92_wind_glide", "sprint93_glide_hud"]), char_vy if pose_env in ["sprint88_wind_updraft", "sprint92_wind_glide", "sprint93_glide_hud"] else 0.0, false, false, pose_env in ["parry_orb", "sprint5_streak", "sprint6_wave", "sprint7_stance", "sprint8_boss_phase2", "sprint64_boss_phase2", "sprint65_kunai_telegraph", "sprint66_boss_fan_telegraph", "sprint67_parry_deflect", "sprint69_stance_punish", "sprint70_stance_recovery", "sprint71_stance_grace", "sprint72_3d_grace", "sprint73_grace_end_pulse", "sprint74_vuln_cue", "sprint75_p2_grace_pulse", "sprint76_p2_stance_regen", "sprint21_boss_ring_duck"])
				_update_camera(dt_c)
		return
	var dt := minf(delta, 0.05)
	if photo_frozen:
		_update_photo_camera_adjust(dt)
		if cam_mode == 1:
			_update_drone(dt)
		if missions:
			missions.tick_toast(dt)
			if cam:
				missions.update_compass(cam)
		_update_camera(dt)
		if photo_grid:
			_sync_photo_lens()
		return
	if hitstop_t > 0.0:
		hitstop_t -= dt
		dt *= 0.10
	if cam_shake > 0.0:
		cam_shake = maxf(0.0, cam_shake - dt * 1.4)
	if invuln_t > 0.0:
		invuln_t = maxf(0.0, invuln_t - dt)
	if parry_streak_t > 0.0:
		parry_streak_t = maxf(0.0, parry_streak_t - dt)
		if parry_streak_t <= 0.0:
			parry_streak = 0
	for k in skill_cds:
		skill_cds[k] = maxf(0.0, skill_cds[k] - dt)
	if ripple_cd > 0.0: ripple_cd = maxf(0.0, ripple_cd - dt)
	if ramen_cd > 0.0: ramen_cd = maxf(0.0, ramen_cd - dt)
	if ramen_buff_t > 0.0: ramen_buff_t = maxf(0.0, ramen_buff_t - dt)
	if combo_decay_t > 0.0:
		combo_decay_t -= dt
		if combo_decay_t <= 0.0:
			combo_hits = 0

	if city:
		city.update_traffic(dt)
	_update_kunais(dt)
	_update_clones(dt)
	if enemies:
		enemies.update_enemies(dt, char_pos)
		enemies.update_lock_indicator(char_pos, facing_dir, 18.0)
	if cam_mode == 0:
		_update_player(dt)
		_update_companion(dt)
	else:
		_update_drone(dt)
		if hero:
			hero.update_hero(dt, facing_dir, 0.0, true)
	if missions:
		missions.update_missions(dt, char_pos, facing_dir, enemies.get_minimap_markers() if enemies else [])
	_update_photo_camera_adjust(dt)
	_update_camera(dt)
	_update_hud()
	if photo_grid:
		_sync_photo_lens()

func _update_photo_camera_adjust(dt: float) -> void:
	if hud_visible or get_tree().paused:
		return
	var roll_dir := 0.0
	if _is_key_held(KEY_Z):
		roll_dir -= 1.0
	if _is_key_held(KEY_X):
		roll_dir += 1.0
	if roll_dir != 0.0:
		cam_roll_deg = clampf(cam_roll_deg + roll_dir * PHOTO_ROLL_SPEED * dt, -PHOTO_ROLL_MAX_DEG, PHOTO_ROLL_MAX_DEG)
	var fov_dir := 0.0
	if _is_key_held(KEY_BRACKETLEFT):
		fov_dir += 1.0
	if _is_key_held(KEY_BRACKETRIGHT):
		fov_dir -= 1.0
	if fov_dir != 0.0:
		cam_fov_deg = clampf(cam_fov_deg + fov_dir * PHOTO_FOV_SPEED * dt, PHOTO_FOV_MIN, PHOTO_FOV_MAX)
	var turn_dir := 0.0
	if _is_key_held(KEY_Q):
		turn_dir += 1.0
	if _is_key_held(KEY_E):
		turn_dir -= 1.0
	if turn_dir != 0.0 and hero:
		var new_yaw := wrapf(hero.rotation.y + turn_dir * PHOTO_HERO_TURN_SPEED * dt, -PI, PI)
		hero.rotation.y = new_yaw
		hero.current_yaw = new_yaw
		hero.prev_yaw = new_yaw
		facing_dir = Vector2(-sin(new_yaw), -cos(new_yaw))
	var pan_x := 0.0
	if _is_key_held(KEY_LEFT):
		pan_x -= 1.0
	if _is_key_held(KEY_RIGHT):
		pan_x += 1.0
	if pan_x != 0.0:
		cam_pan_offset.x = clampf(cam_pan_offset.x + pan_x * PHOTO_PAN_SPEED * dt, -PHOTO_PAN_MAX_X, PHOTO_PAN_MAX_X)
	var pan_y := 0.0
	if _is_key_held(KEY_UP):
		pan_y += 1.0
	if _is_key_held(KEY_DOWN):
		pan_y -= 1.0
	if pan_y != 0.0:
		cam_pan_offset.y = clampf(cam_pan_offset.y + pan_y * PHOTO_PAN_SPEED * dt, PHOTO_PAN_MIN_Y, PHOTO_PAN_MAX_Y)
	var sun_dir := 0.0
	if _is_key_held(KEY_COMMA):
		sun_dir -= 1.0
	if _is_key_held(KEY_PERIOD):
		sun_dir += 1.0
	if sun_dir != 0.0:
		photo_sun_offset_deg = wrapf(photo_sun_offset_deg + sun_dir * PHOTO_SUN_SPEED * dt, -180.0, 180.0)
		_sync_photo_sun()
	var sun_pitch_dir := 0.0
	if _is_key_held(KEY_SEMICOLON):
		sun_pitch_dir += 1.0
	if _is_key_held(KEY_APOSTROPHE):
		sun_pitch_dir -= 1.0
	if sun_pitch_dir != 0.0:
		photo_sun_pitch_deg = clampf(photo_sun_pitch_deg + sun_pitch_dir * PHOTO_SUN_PITCH_SPEED * dt, PHOTO_SUN_MIN_PITCH, PHOTO_SUN_MAX_PITCH)
		_sync_photo_sun()

func _is_key_held(kc: Key) -> bool:
	return Input.is_key_pressed(kc) or bool(_held_keys.get(kc, false))

func _read_move_input(dt: float) -> Vector2:
	var ix := 0.0; var iz := 0.0
	if _is_key_held(KEY_A) or (hud_visible and _is_key_held(KEY_LEFT)): ix -= 1.0
	if _is_key_held(KEY_D) or (hud_visible and _is_key_held(KEY_RIGHT)): ix += 1.0
	if _is_key_held(KEY_W) or (hud_visible and _is_key_held(KEY_UP)): iz -= 1.0
	if _is_key_held(KEY_S) or (hud_visible and _is_key_held(KEY_DOWN)): iz += 1.0
	# Gentle auto-follow camera when turning laterally without dragging mouse
	if cam_mode == 0 and not rmb_held and not mouse_look and absf(ix) > 0.1:
		cam_yaw = wrapf(cam_yaw - ix * 0.72 * dt, -PI, PI)
	return Vector2(ix, iz)

func _update_player(dt: float) -> void:
	var input_vec := _read_move_input(dt)
	var prev_pos := char_pos
	var prev_vy := char_vy
	var world_dir := facing_dir
	var sprinting := _is_key_held(KEY_SHIFT)
	# Brisk run speed by default so exploring a 2km2 city feels snappy without holding Shift!
	var speed := get_move_speed(sprinting)

	var prev_blocking := is_blocking
	is_blocking = (_is_key_held(KEY_B) or _is_key_held(KEY_CTRL)) and is_grounded and rasengan_state == 0
	if is_blocking and not prev_blocking:
		parry_window_t = get_parry_window()
	elif not is_blocking:
		parry_window_t = 0.0
	else:
		parry_window_t = maxf(0.0, parry_window_t - dt)
	if is_blocking:
		speed = 0.0

	if combo_reset_timer > 0.0:
		combo_reset_timer = maxf(0.0, combo_reset_timer - dt)
		if combo_reset_timer <= 0.0:
			combo_step = 0
	if action_lock > 0.0:
		action_lock = maxf(0.0, action_lock - dt)

	# Rasengan state machine (1 = Charge -> 2 = Dash Burst)
	if rasengan_state == 1:
		rasengan_timer -= dt
		speed = 0.0
		if rasengan_timer <= 0.0:
			rasengan_state = 2
			rasengan_timer = 0.42
			dash_dir = facing_dir
			if hero:
				hero.trigger_action("Rasengan_Dash")
	elif rasengan_state == 2:
		rasengan_timer -= dt
		world_dir = dash_dir
		speed = 19.0
		if not rasengan_hit_done and enemies:
			var impact_pos := char_pos + Vector3(dash_dir.x, 0.0, dash_dir.y) * 0.9
			var rdmg := 58.0 * (1.0 + float(lv - 1) * 0.12)
			if enemies.apply_aoe_hit(impact_pos, 3.2, rdmg, 14.0, true, 42.0) > 0:
				rasengan_hit_done = true
				if hero: hero.trigger_smoke_burst()
				if vfx: vfx.spawn_shockwave(impact_pos, Color(0.25, 0.85, 1.0), 4.0, 0.45)
				if sfx: sfx.play("rasengan_burst", 0.04, -4.0)
		if rasengan_timer <= 0.0:
			rasengan_state = 0
			if hero:
				hero.set_rasengan_visible(false)
				hero.trigger_smoke_burst()
				if not rasengan_hit_done and sfx:
					sfx.play("rasengan_burst", 0.05, -7.0)

	if updraft_glide_t > 0.0:
		updraft_glide_t = maxf(0.0, updraft_glide_t - dt)
	if dash_cd > 0.0:
		dash_cd = maxf(0.0, dash_cd - dt)
	if dash_timer > 0.0:
		dash_timer = maxf(0.0, dash_timer - dt)
		world_dir = dash_dir
		speed = 19.5 * (1.25 if updraft_wind_dash_active else 1.0)
		if dash_timer <= 0.0:
			updraft_wind_dash_active = false
	elif slide_timer > 0.0:
		slide_timer = maxf(0.0, slide_timer - dt)
		world_dir = dash_dir
		speed = 15.5 * (slide_timer / 0.44 + 0.35)
	elif rasengan_state == 0 and not is_blocking and input_vec.length_squared() > 0.01:
		input_vec = input_vec.normalized()
		var fwd := Vector2(-sin(cam_yaw), -cos(cam_yaw))
		var right := Vector2(cos(cam_yaw), -sin(cam_yaw))
		world_dir = (right * input_vec.x + fwd * (-input_vec.y)).normalized()
		if is_grounded and prev_move_dir.dot(world_dir) < -0.68 and was_sprinting > 0.15:
			if hero:
				hero.trigger_action("Turn180")
		prev_move_dir = world_dir
		facing_dir = world_dir

	var trying_move := (dash_timer > 0.0 or slide_timer > 0.0 or rasengan_state == 2 or (rasengan_state == 0 and not is_blocking and input_vec.length_squared() > 0.01))
	is_climbing = false
	if trying_move and action_lock <= 0.0:
		var sx := world_dir.x * speed * dt
		var sz := world_dir.y * speed * dt
		var nx := char_pos.x + sx
		var nz := char_pos.z + sz
		if not city.is_blocked(nx, nz, 0.38, char_pos.y):
			char_pos.x = nx
			char_pos.z = nz
		else:
			var step_y := city.get_step_up_height(nx, nz, char_pos.y, 0.38)
			if step_y > 0.0:
				# Auto step-up / vault low obstacles while running
				char_pos.x = nx
				char_pos.z = nz
				char_pos.y = step_y
			elif Input.is_key_pressed(KEY_SPACE) or sprinting or (not is_grounded):
				# Auto wall-climb seamlessly whenever pushing into a wall while jumping or sprinting!
				is_climbing = true
				is_grounded = false
				char_vy = 0.0
				char_pos.y += 6.2 * dt
				if not city.is_blocked(nx, nz, 0.38, char_pos.y + 0.3):
					char_pos.x = nx
					char_pos.z = nz
					is_climbing = false
			else:
				if not city.is_blocked(nx, char_pos.z, 0.38, char_pos.y):
					char_pos.x = nx
				elif not city.is_blocked(char_pos.x, nz, 0.38, char_pos.y):
					char_pos.z = nz

	# Stop skid brake when stopping suddenly from sprint
	if is_grounded and input_vec.length_squared() <= 0.01 and was_sprinting > 0.25 and dash_timer <= 0.0 and slide_timer <= 0.0:
		if hero:
			hero.trigger_action("Stop")
		was_sprinting = 0.0
	elif sprinting and input_vec.length_squared() > 0.01:
		was_sprinting += dt
	else:
		was_sprinting = maxf(0.0, was_sprinting - dt * 3.0)

	_update_updraft_pads(dt, true)

	# Gravity & dynamic Rooftop / Water / Ground landing
	on_water = city.is_in_water(char_pos.x, char_pos.z)
	var floor_y := city.get_floor_height(char_pos.x, char_pos.z, char_pos.y)
	if not is_climbing:
		if char_pos.y > floor_y + 0.02 or char_vy > 0.0:
			is_grounded = false
			var grav_mult := 0.72 if (updraft_glide_t > 0.0 and char_vy < 0.0) else 1.0
			char_vy -= 21.0 * grav_mult * dt
			char_pos.y += char_vy * dt
			floor_y = city.get_floor_height(char_pos.x, char_pos.z, char_pos.y)
			if char_pos.y <= floor_y:
				char_pos.y = floor_y
				if prev_vy < -6.0 and hero:
					hero.trigger_action("Land")
					action_lock = 0.16
				char_vy = 0.0
				is_grounded = true
				air_jumps = 1
				_reset_updraft_glide()
		else:
			char_pos.y = floor_y
			char_vy = 0.0
			is_grounded = true
			air_jumps = 1
			_reset_updraft_glide()

	if hurt_vel.length_squared() > 0.05:
		var hx := hurt_vel.x * dt
		var hz := hurt_vel.z * dt
		if not city.is_blocked(char_pos.x + hx, char_pos.z, 0.38, char_pos.y): char_pos.x += hx
		if not city.is_blocked(char_pos.x, char_pos.z + hz, 0.38, char_pos.y): char_pos.z += hz
		hurt_vel *= exp(-8.5 * dt)

	var moved_dist := Vector2(char_pos.x - prev_pos.x, char_pos.z - prev_pos.z).length()
	var move_spd := moved_dist / maxf(0.0001, dt)
	var speed_norm := clampf(move_spd / 11.8, 0.0, 1.0) if move_spd > 0.25 else 0.0
	if is_grounded and speed_norm > 0.15 and sfx and dash_timer <= 0.0 and slide_timer <= 0.0:
		sfx.play_step(on_water, 0.25 if sprinting else 0.37)
		if on_water and ripple_cd <= 0.0 and vfx:
			ripple_cd = 0.22
			vfx.spawn_shockwave(char_pos, Color(0.75, 0.95, 1.0), 1.3, 0.45)

	# Ichiraku Ramen healing & stamina buff zone check
	if city and ramen_cd <= 0.0 and char_pos.distance_to(city.ramen_pos) < 2.65:
		if hp < max_hp or ck < max_ck or ramen_buff_t <= 0.0:
			hp = max_hp; ck = max_ck
			ramen_cd = RAMEN_COOLDOWN
			ramen_buff_t = RAMEN_BUFF_DURATION
			if vfx:
				vfx.spawn_shockwave(city.ramen_pos, Color(1.0, 0.72, 0.24), 2.8, 0.50)
				vfx.spawn_damage_num(char_pos + Vector3(0.0, 0.8, 0.0), "+RAMEN BUFF!", Color(1.0, 0.84, 0.30), 1.0)
			if sfx: sfx.play("pickup", 0.02, -5.0)
			if missions:
				var fb := "Ichiraku Ramen: Full HP/CK + Ramen Stamina (%ds)!" if lang_code == "en" else "Ichiraku Ramen: Hồi đầy HP/CK + Thể lực Ramen (%ds)!"
				var msg := (pause_menu.tr_loc("TOAST_RAMEN_BUFF", fb) % int(RAMEN_BUFF_DURATION)) if pause_menu else (fb % int(RAMEN_BUFF_DURATION))
				missions.show_toast(msg, Color(1.0, 0.82, 0.34))

	# Chakra & passive HP recovery
	if on_water and speed_norm > 0.15:
		ck = maxf(0.0, ck - 4.0 * dt)
	elif rasengan_state == 0:
		ck = minf(max_ck, ck + get_ck_regen_rate(speed_norm >= 0.08) * dt)
	if invuln_t <= 0.0 and hp < max_hp:
		hp = minf(max_hp, hp + 1.8 * dt)

	if hero:
		hero.position = char_pos
		hero.update_hero(dt, world_dir, speed_norm, is_grounded, char_vy, on_water, is_climbing, is_blocking)
	var sh_scale := clampf(1.0 - maxf(0.0, char_pos.y - floor_y) * 0.20, 0.45, 1.0)
	char_shadow.position = Vector3(char_pos.x + 0.12, floor_y + 0.02, char_pos.z + 0.10)
	char_shadow.scale = Vector3(sh_scale, 1.0, sh_scale)

func _update_drone(dt: float) -> void:
	_update_updraft_pads(dt, false)
	var input_vec := _read_move_input(dt)
	var spd := 95.0 if _is_key_held(KEY_SHIFT) else 45.0
	if input_vec.length_squared() > 0.01:
		input_vec = input_vec.normalized()
		var fwd := Vector2(-sin(cam_yaw), -cos(cam_yaw))
		var right := Vector2(cos(cam_yaw), -sin(cam_yaw))
		var world_dir := (right * input_vec.x + fwd * (-input_vec.y)).normalized()
		drone_target.x += world_dir.x * spd * dt
		drone_target.z += world_dir.y * spd * dt
	var alt_dir := 0.0
	if _is_key_held(KEY_E) or _is_key_held(KEY_SPACE):
		alt_dir += 1.0
	if _is_key_held(KEY_Q) or _is_key_held(KEY_C):
		alt_dir -= 1.0
	if alt_dir != 0.0:
		drone_target.y += alt_dir * spd * 0.55 * dt
	clamp_drone_view()

func _update_companion(dt: float) -> void:
	var target_xz := Vector2(char_pos.x, char_pos.z) - facing_dir * 1.25
	var cur_xz := Vector2(comp_pos.x, comp_pos.z)
	var diff := target_xz - cur_xz
	var hop := 0.0
	if diff.length() > 0.14:
		var next_xz := cur_xz.lerp(target_xz, 1.0 - exp(-5.0 * dt))
		comp_pos.x = next_xz.x
		comp_pos.z = next_xz.y
		comp_phase += dt * 11.0
		hop = absf(sin(comp_phase)) * 0.16
	companion_mesh.position = Vector3(comp_pos.x, comp_pos.y + 0.18 + hop, comp_pos.z)

func compute_safe_camera_dist(look_pt: Vector3, desired_pos: Vector3, target_dist: float) -> float:
	if not city:
		return target_dist
	var steps := 8
	var prev_t := 0.22
	for i in range(1, steps + 1):
		var t := lerpf(0.22, 1.0, float(i) / float(steps))
		var p := look_pt.lerp(desired_pos, t)
		if city.is_blocked(p.x, p.z, 0.45, p.y):
			return maxf(3.2, target_dist * maxf(0.22, prev_t - 0.04))
		prev_t = t
	return target_dist

func _update_camera(dt: float) -> void:
	var target: Vector3 = char_pos if cam_mode == 0 else drone_target
	var target_dist: float = (24.0 * cam_zoom) if cam_mode == 0 else drone_dist
	cam_yaw_smooth = lerp_angle(cam_yaw_smooth, cam_yaw, 1.0 - exp(-10.0 * dt))
	var pan_world := Vector3.ZERO
	if cam_mode == 0 and cam_pan_offset != Vector2.ZERO:
		pan_world = Vector3(cos(cam_yaw_smooth), 0.0, -sin(cam_yaw_smooth)) * cam_pan_offset.x + Vector3(0.0, cam_pan_offset.y, 0.0)
	var desired_look := target + Vector3(0.0, 1.0, 0.0) + pan_world
	var probe_h := cos(cam_pitch) * target_dist
	var probe_v := sin(cam_pitch) * target_dist
	var probe_cam := target + Vector3(sin(cam_yaw_smooth) * probe_h, probe_v, cos(cam_yaw_smooth) * probe_h) + pan_world
	if cam_mode == 0:
		var safe_dist := compute_safe_camera_dist(desired_look, probe_cam, target_dist)
		var dist_rate := 14.0 if safe_dist < cam_dist_smooth else 6.5
		cam_dist_smooth = lerpf(cam_dist_smooth, safe_dist, 1.0 - exp(-dist_rate * dt))
	else:
		cam_dist_smooth = lerpf(cam_dist_smooth, target_dist, 1.0 - exp(-8.0 * dt))
	var horiz := cos(cam_pitch) * cam_dist_smooth
	var vert := sin(cam_pitch) * cam_dist_smooth
	var desired_cam := target + Vector3(sin(cam_yaw_smooth) * horiz, vert, cos(cam_yaw_smooth) * horiz) + pan_world
	if city:
		if cam_mode == 0:
			desired_cam.y = maxf(desired_cam.y, city.get_floor_height(desired_cam.x, desired_cam.z, desired_cam.y) + 0.65)
		else:
			desired_cam.y = maxf(desired_cam.y, city.get_floor_height(desired_cam.x, desired_cam.z, 999.0) + 2.5)
	var smooth := 1.0 - exp(-(11.0 if cam_mode == 0 else 7.0) * dt)
	cam.near = 0.25 if (cam_mode == 0 and cam_zoom < 2.5) else 1.8
	if cam_mode == 1 or cam_zoom > 2.8:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = clampf(cam_dist_smooth * 2.4, 380.0, 1050.0)
	else:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = clampf(cam_dist_smooth * 3.2, 140.0, 260.0)
	cam.position = cam.position.lerp(desired_cam, smooth)
	cam_look_pos = cam_look_pos.lerp(desired_look, smooth)
	if cam_shake > 0.01:
		cam.position += Vector3(randf_range(-cam_shake, cam_shake), randf_range(-cam_shake, cam_shake) * 0.6, randf_range(-cam_shake, cam_shake))
	if not is_equal_approx(cam.fov, cam_fov_deg):
		cam.fov = cam_fov_deg
	cam.look_at(cam_look_pos, Vector3.UP)
	if absf(cam_roll_deg) > 0.01:
		cam.rotate_object_local(Vector3.FORWARD, deg_to_rad(cam_roll_deg))
	if photo_dof:
		_sync_photo_dof()
	if missions and cam:
		missions.update_compass(cam)

func _update_hud() -> void:
	if fps_label and (not rpg_hud or rpg_hud.fps_visible):
		var fps := Engine.get_frames_per_second()
		var ms := 1000.0 / maxf(1.0, float(fps))
		var prims := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		var calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		fps_label.text = "FPS: %d  (%.1f ms)\nTris: %dk  |  Calls: %d" % [fps, ms, prims / 1000, calls]
		fps_label.add_theme_color_override("font_color", Color(0.45, 0.96, 0.55) if fps >= 50 else (Color(0.98, 0.84, 0.35) if fps >= 30 else Color(0.98, 0.42, 0.40)))
	if rpg_hud:
		var pos_ref: Vector3 = char_pos if cam_mode == 0 else drone_target
		var place := city.nearest_landmark(pos_ref.x, pos_ref.z)
		var boss_inf: Dictionary = enemies.get_active_boss_info(char_pos) if enemies else {}
		rpg_hud.update_stats(place, cam_mode, city.area_km2, sfx.muted if sfx else false, hp, max_hp, ck, max_ck, skill_cds, lv, exp_cur, exp_next, boss_inf, score, combo_hits, best_score, best_rank, parry_streak, parry_streak_t, ramen_buff_t, combo_decay_t / COMBO_DECAY_WINDOW, combo_decay_t, updraft_glide_t, not updraft_wind_dash_used)
		if missions:
			missions.set_low_hp_aid(hp < max_hp * 0.45 and ramen_cd <= 0.0)
			if cam:
				missions.update_compass(cam)
		if missions and missions.toast_label:
			var t_top := 126.0 if (rpg_hud.boss_panel and rpg_hud.boss_panel.visible) else 52.0
			missions.toast_label.offset_top = t_top
			missions.toast_label.offset_bottom = t_top + 40.0

func _build_character() -> void:
	hero = HeroController.new()
	hero.position = char_pos
	hero.scale = Vector3(1.18, 1.18, 1.18)
	add_child(hero)

	var grad := Gradient.new()
	grad.set_color(0, Color(0.08, 0.12, 0.18, 0.50))
	grad.set_color(1, Color(0.08, 0.12, 0.18, 0.0))
	var stex := GradientTexture2D.new()
	stex.gradient = grad
	stex.width = 64; stex.height = 64
	stex.fill = GradientTexture2D.FILL_RADIAL
	stex.fill_from = Vector2(0.5, 0.5)
	stex.fill_to = Vector2(1.0, 0.5)
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = stex
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var sq := QuadMesh.new()
	sq.size = Vector2(1.25, 1.00)
	sq.orientation = PlaneMesh.FACE_Y
	char_shadow = MeshInstance3D.new()
	char_shadow.mesh = sq
	char_shadow.material_override = smat
	char_shadow.position = Vector3(char_pos.x + 0.12, char_pos.y + 0.02, char_pos.z + 0.10)
	char_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(char_shadow)

	companion_mesh = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.22; s.height = 0.42; s.radial_segments = 16; s.rings = 8
	companion_mesh.mesh = s
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.42, 0.34, 0.64)
	pm.roughness = 0.85
	companion_mesh.material_override = pm
	companion_mesh.position = Vector3(comp_pos.x, comp_pos.y + 0.18, comp_pos.z)
	companion_mesh.scale = Vector3(1.0, 0.82, 1.22)
	companion_mesh.visible = not FileAccess.file_exists("res://models/hero.glb")
	add_child(companion_mesh)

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

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 5
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.09, 0.14, 0.76)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6

	# Top-right live FPS & render stats badge (sits cleanly above Minimap)
	var fps_panel := PanelContainer.new()
	fps_panel.add_theme_stylebox_override("panel", style)
	fps_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fps_panel.offset_left = -224
	fps_panel.offset_right = -12
	fps_panel.offset_top = 12
	fps_panel.offset_bottom = 56
	fps_label = Label.new()
	fps_label.add_theme_font_size_override("font_size", 12)
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.text = "FPS: --"
	fps_panel.add_child(fps_label)
	hud_layer.add_child(fps_panel)
	add_child(hud_layer)

func _capture() -> void:
	var bench := OS.get_environment("HERO_BENCH")
	if bench != "":
		for _w in 20:
			await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		var frames := 90
		for i in frames:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var dt_s := float(Time.get_ticks_usec() - t0) / 1e6
		var prims := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		var calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		print("BENCHMARK: avg_fps=%.1f avg_ms=%.1f prims=%d calls=%d" % [float(frames) / maxf(0.001, dt_s), dt_s * 1000.0 / float(frames), prims, calls])
		if OS.get_environment("HERO_OUT") == "":
			await _quit_capture()
			return
	var out := OS.get_environment("HERO_OUT")
	if out == "":
		return
	var lang_env := OS.get_environment("HERO_LANG")
	if lang_env != "" and pause_menu:
		pause_menu.set_language(lang_env)
	var pose_env := OS.get_environment("HERO_POSE")
	if pose_env in ["sprint9_hof", "sprint10_skills_reset", "sprint12_settings", "sprint40_shake_toggle_ui", "sprint41_dmg_toggle_ui", "sprint42_fps_toggle_ui"]:
		lv = 3; exp_cur = 60; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 124.0; ck = 110.0; score = 2640; combo_hits = 12; max_combo = 14
		best_score = 2640; best_rank = "S"; best_streak = 4; best_combo = 14; best_wave = 3
		if pose_env in ["sprint12_settings", "sprint40_shake_toggle_ui", "sprint41_dmg_toggle_ui", "sprint42_fps_toggle_ui"]:
			audio_vol = 0.85; cam_sens = 1.0; invert_y = false; compass_obj = true; bgm_enabled = true; combat_shake = true; show_dmg_nums = true
			show_fps = false if pose_env == "sprint42_fps_toggle_ui" else true
			_sync_settings_ui()
		if enemies:
			enemies.wave_level = 3
			if missions:
				missions.set_wave_modifier(3, enemies.get_wave_modifier())
		top_runs = [
			{"score": 2640, "wave": 3, "streak": 4, "rank": "S"},
			{"score": 2180, "wave": 2, "streak": 3, "rank": "A"},
			{"score": 1490, "wave": 1, "streak": 2, "rank": "S"},
		]
	var ui_env := OS.get_environment("HERO_UI_SCREEN")
	if ui_env != "":
		for _w in 8:
			await get_tree().process_frame
		if ui_env == "help" and rpg_hud:
			rpg_hud.toggle_help()
		elif ui_env in ["start", "victory", "defeat", "pause"] and pause_menu:
			pause_menu.show_screen(ui_env, format_records_summary(ui_env, "S"))
		for _w2 in 6:
			await get_tree().process_frame
	elif pose_env in ["sprint40_shake_toggle_ui", "sprint41_dmg_toggle_ui", "sprint42_fps_toggle_ui"] and pause_menu:
		for _w in 8:
			await get_tree().process_frame
		pause_menu.set_language("en")
		pause_menu.show_screen("pause", format_records_summary("pause", "S"))
		for _w2 in 6:
			await get_tree().process_frame
	if pose_env in ["rasengan", "slide", "attack3"]:
		for _w in 14:
			await get_tree().process_frame
		if pose_env == "rasengan":
			hero.trigger_action("Rasengan_Dash")
		elif pose_env == "slide":
			hero.trigger_action("Slide")
		elif pose_env == "attack3":
			hero.trigger_action("Attack_3")
		for i in 12:
			await get_tree().process_frame
	elif pose_env == "parry_orb":
		cam_zoom = 0.54
		cam_dist_smooth = 24.0 * cam_zoom
		hp = 82.0; ck = 65.0; score = 480; combo_hits = 6
		for _w in 16:
			await get_tree().process_frame
		if enemies:
			enemies.spawn_orb(char_pos + Vector3(2.25, 0.0, 1.35))
		if vfx:
			vfx.spawn_shockwave(char_pos, Color(1.0, 0.85, 0.25), 2.8, 0.55)
			vfx.spawn_damage_num(char_pos, "PARRY! +15 CK", Color(1.0, 0.9, 0.3), 1.15)
		if missions:
			missions.show_toast("Chakra Orb: +12 HP / +20 CK", Color(0.38, 1.0, 0.75))
		for i in 5:
			await get_tree().process_frame
	elif pose_env == "sprint5_streak":
		cam_zoom = 0.62
		cam_dist_smooth = 24.0 * cam_zoom
		hp = 90.0; ck = 75.0; score = 720; combo_hits = 8; parry_streak = 2; parry_streak_t = 3.5
		var re_cap: Dictionary = {}
		if enemies:
			var r_list: Array = enemies.enemies.filter(func(x): return x.get("kind", "") == "ranged" and not x["dead"])
			if not r_list.is_empty():
				re_cap = r_list[0]
				var r_xz: Vector2 = city.find_clear_ground(Vector2(char_pos.x + 2.4, char_pos.z - 5.2), 0.0, 8.0)
				var r_fy: float = city.get_floor_height(r_xz.x, r_xz.y, char_pos.y)
				re_cap["pos"] = Vector3(r_xz.x, r_fy, r_xz.y)
				re_cap["node"].position = re_cap["pos"]
				re_cap["facing"] = Vector2(char_pos.x - r_xz.x, char_pos.z - r_xz.y).normalized()
				facing_dir = -re_cap["facing"]
		for _w in 16:
			await get_tree().process_frame
		if enemies and not re_cap.is_empty():
			re_cap["node"].trigger_action("Throw")
			enemies._spawn_enemy_projectile(re_cap["pos"], re_cap["facing"], true, re_cap)
		if vfx:
			vfx.spawn_shockwave(char_pos, Color(1.0, 0.85, 0.25), 2.8, 0.55)
			vfx.spawn_damage_num(char_pos, "PARRY x2! +25 CK", Color(1.0, 0.9, 0.3), 1.2)
		if missions:
			var fb := "PARRY STREAK x2! (+25 CK / +200 pts)"
			var msg := (pause_menu.tr_loc("TOAST_PARRY_STREAK", fb) % [2, 25, 200]) if pause_menu else fb
			missions.show_toast(msg, Color(1.0, 0.86, 0.25))
		for i in 4:
			await get_tree().process_frame
	elif pose_env == "sprint6_wave":
		cam_zoom = 0.60
		cam_dist_smooth = 24.0 * cam_zoom
		lv = 3; exp_cur = 40; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 112.0; ck = 98.0; score = 1450; combo_hits = 7; parry_streak = 2; parry_streak_t = 3.5
		best_score = 1450; best_rank = "S"; best_streak = 3; best_combo = 9
		if enemies:
			enemies.respawn_wave(3)
			var mod3 := enemies.get_wave_modifier()
			if missions:
				missions.set_enemy_counts(0, enemies.total_enemies)
				missions.set_wave_modifier(3, mod3)
			var r_list: Array = enemies.enemies.filter(func(x): return x.get("kind", "") == "ranged" and not x["dead"])
			if not r_list.is_empty():
				var re_cap: Dictionary = r_list[0]
				var r_xz: Vector2 = city.find_clear_ground(Vector2(char_pos.x + 2.6, char_pos.z - 5.4), 0.0, 8.0)
				var r_fy: float = city.get_floor_height(r_xz.x, r_xz.y, char_pos.y)
				re_cap["pos"] = Vector3(r_xz.x, r_fy, r_xz.y)
				re_cap["node"].position = re_cap["pos"]
				re_cap["facing"] = Vector2(char_pos.x - r_xz.x, char_pos.z - r_xz.y).normalized()
				facing_dir = -re_cap["facing"]
				for _w in 16:
					await get_tree().process_frame
				re_cap["node"].trigger_action("Throw")
				enemies._spawn_enemy_projectile(re_cap["pos"], re_cap["facing"], true, re_cap)
				# Advance kunai slightly into clear view so its glowing trail is prominent
				if not enemies.enemy_shurikens.is_empty():
					var p_n: MeshInstance3D = enemies.enemy_shurikens.back()["node"]
					p_n.position += Vector3(re_cap["facing"].x, 0.0, re_cap["facing"].y) * 1.4
		if vfx:
			vfx.spawn_shockwave(char_pos, Color(1.0, 0.85, 0.25), 2.8, 0.55)
			vfx.spawn_damage_num(char_pos, "PARRY x2! +25 CK", Color(1.0, 0.9, 0.3), 1.2)
		_show_wave_mod_toast()
		for i in 4:
			await get_tree().process_frame
	elif pose_env == "sprint7_stance":
		cam_zoom = 0.68
		cam_dist_smooth = 24.0 * cam_zoom
		lv = 3; exp_cur = 55; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 118.0; ck = 94.0; score = 1880; combo_hits = 9; parry_streak = 3; parry_streak_t = 3.2
		best_score = 1880; best_rank = "S"; best_streak = 3; best_combo = 11
		skill_cds["kunai"] = get_kunai_cooldown()
		var boss_cap: Dictionary = {}
		if enemies:
			var b_list: Array = enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list.is_empty():
				boss_cap = b_list[0]
				var b_xz: Vector2 = city.find_clear_ground(Vector2(char_pos.x - 2.0, char_pos.z - 3.8), 0.0, 8.0)
				var b_fy: float = city.get_floor_height(b_xz.x, b_xz.y, char_pos.y)
				boss_cap["pos"] = Vector3(b_xz.x, b_fy, b_xz.y)
				boss_cap["node"].position = boss_cap["pos"]
				boss_cap["facing"] = Vector2(char_pos.x - b_xz.x, char_pos.z - b_xz.y).normalized()
				facing_dir = -boss_cap["facing"]
				boss_cap["stance"] = 20.0
		for _w in 16:
			await get_tree().process_frame
		if enemies and not boss_cap.is_empty():
			enemies._damage_enemy(boss_cap, 48.0, boss_cap["facing"], 0.0, true, 48.0)
		for i in 8:
			await get_tree().process_frame
	elif pose_env == "sprint69_stance_punish":
		cam_zoom = 0.68
		cam_dist_smooth = 24.0 * cam_zoom
		lv = 3; exp_cur = 85; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 122.0; ck = 86.0; score = 2640; combo_hits = 11; parry_streak = 2; parry_streak_t = 3.1
		best_score = 2640; best_rank = "S"; best_streak = 3; best_combo = 12
		skill_cds["kunai"] = get_kunai_cooldown()
		var boss_cap69: Dictionary = {}
		if enemies:
			var b_list69: Array = enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list69.is_empty():
				boss_cap69 = b_list69[0]
				var b_xz69: Vector2 = city.find_clear_ground(Vector2(char_pos.x - 1.6, char_pos.z - 3.6), 0.0, 8.0)
				var b_fy69: float = city.get_floor_height(b_xz69.x, b_xz69.y, char_pos.y)
				boss_cap69["pos"] = Vector3(b_xz69.x, b_fy69, b_xz69.y)
				boss_cap69["node"].position = boss_cap69["pos"]
				boss_cap69["facing"] = Vector2(char_pos.x - b_xz69.x, char_pos.z - b_xz69.y).normalized()
				facing_dir = -boss_cap69["facing"]
				boss_cap69["hp"] = boss_cap69["max_hp"]
				boss_cap69["stance"] = 20.0
		for _w in 16:
			await get_tree().process_frame
		if enemies and not boss_cap69.is_empty():
			enemies._damage_enemy(boss_cap69, 20.0, boss_cap69["facing"], 0.0, true, 48.0)
			for _w2 in 4:
				await get_tree().process_frame
			enemies._damage_enemy(boss_cap69, 60.0, boss_cap69["facing"], 0.0, true, 0.0)
		for i in 6:
			await get_tree().process_frame
	elif pose_env == "sprint70_stance_recovery":
		cam_zoom = 0.70
		cam_dist_smooth = 24.0 * cam_zoom
		lv = 3; exp_cur = 85; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 122.0; ck = 86.0; score = 2640; combo_hits = 11; parry_streak = 2; parry_streak_t = 3.1
		best_score = 2640; best_rank = "S"; best_streak = 3; best_combo = 12
		skill_cds["kunai"] = get_kunai_cooldown()
		var boss_cap70: Dictionary = {}
		if enemies:
			var b_list70: Array = enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list70.is_empty():
				boss_cap70 = b_list70[0]
				var b_xz70: Vector2 = city.find_clear_ground(Vector2(char_pos.x - 1.1, char_pos.z - 1.9), 0.0, 8.0)
				var b_fy70: float = city.get_floor_height(b_xz70.x, b_xz70.y, char_pos.y)
				boss_cap70["pos"] = Vector3(b_xz70.x, b_fy70, b_xz70.y)
				boss_cap70["node"].position = boss_cap70["pos"]
				boss_cap70["facing"] = Vector2(char_pos.x - b_xz70.x, char_pos.z - b_xz70.y).normalized()
				facing_dir = -boss_cap70["facing"]
				boss_cap70["hp"] = boss_cap70["max_hp"]
				boss_cap70["stance"] = 20.0
				boss_cap70["stance_grace_t"] = 0.0
		for _w in 16:
			await get_tree().process_frame
		if enemies and not boss_cap70.is_empty():
			enemies._damage_enemy(boss_cap70, 20.0, boss_cap70["facing"], 0.0, true, 48.0)
			boss_cap70["broken_t"] = 0.03
			for _w2 in 4:
				await get_tree().process_frame
	elif pose_env in ["sprint71_stance_grace", "sprint72_3d_grace", "sprint73_grace_end_pulse", "sprint74_vuln_cue", "sprint75_p2_grace_pulse", "sprint76_p2_stance_regen", "sprint77_p2_regen_3d", "sprint78_regen_interrupt", "sprint79_regen_stalled", "sprint80_parry_stall_ext", "sprint81_max_lock", "sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"]:
		cam_zoom = 0.70
		cam_dist_smooth = 24.0 * cam_zoom
		lv = 3; exp_cur = 85; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 122.0; ck = 86.0; score = 2780; combo_hits = 12; parry_streak = 2; parry_streak_t = 3.1
		best_score = 2780; best_rank = "S"; best_streak = 3; best_combo = 12
		skill_cds["kunai"] = get_kunai_cooldown()
		var boss_cap71: Dictionary = {}
		if enemies:
			var b_list71: Array = enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list71.is_empty():
				boss_cap71 = b_list71[0]
				var b_xz71: Vector2 = city.find_clear_ground(Vector2(char_pos.x - 1.4, char_pos.z - 2.8), 0.0, 8.0)
				var b_fy71: float = city.get_floor_height(b_xz71.x, b_xz71.y, char_pos.y)
				boss_cap71["pos"] = Vector3(b_xz71.x, b_fy71, b_xz71.y)
				boss_cap71["node"].position = boss_cap71["pos"]
				boss_cap71["facing"] = Vector2(char_pos.x - b_xz71.x, char_pos.z - b_xz71.y).normalized()
				facing_dir = -boss_cap71["facing"]
				boss_cap71["hp"] = boss_cap71["max_hp"] * (0.38 if pose_env in ["sprint75_p2_grace_pulse", "sprint76_p2_stance_regen", "sprint77_p2_regen_3d", "sprint78_regen_interrupt", "sprint79_regen_stalled", "sprint80_parry_stall_ext", "sprint81_max_lock", "sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"] else 0.72)
				if pose_env in ["sprint75_p2_grace_pulse", "sprint76_p2_stance_regen", "sprint77_p2_regen_3d", "sprint78_regen_interrupt", "sprint79_regen_stalled", "sprint80_parry_stall_ext", "sprint81_max_lock", "sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"]:
					boss_cap71["phase2"] = true
					enemies._sync_boss_aura(true, boss_cap71["pos"], 0.0)
				boss_cap71["broken_t"] = 0.0
				boss_cap71["stance"] = 25.0 if pose_env in ["sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"] else (60.0 if pose_env in ["sprint80_parry_stall_ext", "sprint81_max_lock"] else (42.0 if pose_env in ["sprint76_p2_stance_regen", "sprint77_p2_regen_3d", "sprint78_regen_interrupt", "sprint79_regen_stalled"] else 18.0))
				boss_cap71["stance_grace_t"] = 0.0 if pose_env in ["sprint76_p2_stance_regen", "sprint77_p2_regen_3d", "sprint78_regen_interrupt", "sprint79_regen_stalled", "sprint80_parry_stall_ext", "sprint81_max_lock", "sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"] else (0.02 if pose_env in ["sprint73_grace_end_pulse", "sprint74_vuln_cue", "sprint75_p2_grace_pulse"] else 1.25)
				boss_cap71["stance_regen_delay"] = 1.9 if pose_env in ["sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"] else (1.5 if pose_env == "sprint81_max_lock" else (0.9 if pose_env == "sprint79_regen_stalled" else 0.0))
				enemies._refresh_boss_tag(boss_cap71)
		if pose_env in ["sprint72_3d_grace", "sprint75_p2_grace_pulse", "sprint77_p2_regen_3d", "sprint78_regen_interrupt", "sprint79_regen_stalled", "sprint80_parry_stall_ext", "sprint81_max_lock", "sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"]:
			cam_mode = 0
			cam_zoom = 0.28 if pose_env == "sprint72_3d_grace" else (0.44 if pose_env in ["sprint77_p2_regen_3d", "sprint78_regen_interrupt", "sprint79_regen_stalled", "sprint80_parry_stall_ext", "sprint81_max_lock", "sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"] else 0.46)
			cam_dist_smooth = 24.0 * cam_zoom
			cam_yaw = 0.35 if pose_env == "sprint72_3d_grace" else (0.24 if pose_env in ["sprint77_p2_regen_3d", "sprint78_regen_interrupt", "sprint79_regen_stalled", "sprint80_parry_stall_ext", "sprint81_max_lock", "sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"] else 0.22)
			cam_yaw_smooth = cam_yaw
			cam_pitch = 0.34 if pose_env in ["sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"] else (0.24 if pose_env == "sprint72_3d_grace" else (0.25 if pose_env in ["sprint77_p2_regen_3d", "sprint78_regen_interrupt", "sprint79_regen_stalled", "sprint80_parry_stall_ext", "sprint81_max_lock", "sprint82_deep_break"] else 0.26))
			_update_camera(10.0)
		for _w71 in 4:
			await get_tree().process_frame
		if pose_env == "sprint78_regen_interrupt" and enemies and not boss_cap71.is_empty():
			enemies._damage_enemy(boss_cap71, 14.0, -boss_cap71["facing"], 0.0, false, 10.0)
			for _w78 in 2:
				await get_tree().process_frame
		elif pose_env in ["sprint80_parry_stall_ext", "sprint81_max_lock"] and enemies and not boss_cap71.is_empty():
			if pose_env == "sprint81_max_lock":
				boss_cap71["stance_regen_delay"] = 1.5
			if vfx:
				vfx.spawn_shockwave(char_pos, Color(1.0, 0.85, 0.25), 2.8, 0.35)
				vfx.spawn_damage_num(char_pos, "PARRY! +15 CK", Color(1.0, 0.9, 0.3), 1.1)
			enemies.handle_parry(char_pos)
			for _w80 in 2:
				await get_tree().process_frame
		elif pose_env in ["sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"] and enemies and not boss_cap71.is_empty():
			if pose_env in ["sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"]:
				boss_cap71["max_hp"] = maxf(boss_cap71["max_hp"], 300.0)
				boss_cap71["hp"] = boss_cap71["max_hp"] * 0.45
			if pose_env in ["sprint86_cd_shave", "sprint87_cd_floating"]:
				skill_cds["rasengan"] = 2.8
				skill_cds["clones"] = 5.4
				skill_cds["chidori"] = 1.1
			boss_cap71["stance_regen_delay"] = 1.9
			boss_cap71["stance"] = 25.0
			enemies._damage_enemy(boss_cap71, 20.0, boss_cap71["facing"], 0.0, true, 30.0)
			if pose_env in ["sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"]:
				await get_tree().process_frame
				enemies._damage_enemy(boss_cap71, 40.0, boss_cap71["facing"], 0.0, true, 10.0)
			for _w82 in 3:
				await get_tree().process_frame
	elif pose_env == "sprint88_wind_updraft":
		if pause_menu and lang_env == "":
			pause_menu.set_language("en")
		cam_mode = 0
		cam_zoom = 0.36
		cam_dist_smooth = 24.0 * cam_zoom
		cam_pitch = 0.30
		lv = 3; exp_cur = 120; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 124.0; ck = 112.0; score = 4200
		if not _updraft_pads.is_empty():
			var pad_pos88: Vector3 = _updraft_pads[mini(2, _updraft_pads.size() - 1)]["pos"]
			for yaw_c in [0.35, -0.35, 1.1, -1.1, 2.0, -2.0, PI]:
				var h_c88 := cos(cam_pitch) * cam_dist_smooth
				var v_c88 := sin(cam_pitch) * cam_dist_smooth
				var c_try := pad_pos88 + Vector3(sin(yaw_c) * h_c88, v_c88, cos(yaw_c) * h_c88)
				var m1 := pad_pos88.lerp(c_try, 0.5)
				if not city.is_blocked(c_try.x, c_try.z, 1.6, 0.5) and not city.is_blocked(m1.x, m1.z, 1.4, 0.5):
					cam_yaw = yaw_c; cam_yaw_smooth = yaw_c
					break
			facing_dir = Vector2(-sin(cam_yaw), -cos(cam_yaw))
			char_pos = pad_pos88
			_update_updraft_pads(0.016, true)
			hero.abort_action()
			char_pos.y = pad_pos88.y + 1.85
			hero.position = char_pos
			hero.update_hero(0.05, facing_dir, 0.35, false, char_vy, false, false, false)
			var sh_s88 := clampf(1.0 - maxf(0.0, char_pos.y - pad_pos88.y) * 0.20, 0.45, 1.0)
			char_shadow.position = Vector3(char_pos.x + 0.12, pad_pos88.y + 0.02, char_pos.z + 0.10)
			char_shadow.scale = Vector3(sh_s88, 1.0, sh_s88)
			cam_look_pos = pad_pos88 + Vector3(0.0, 1.1, 0.0)
			var h_f88 := cos(cam_pitch) * cam_dist_smooth
			var v_f88 := sin(cam_pitch) * cam_dist_smooth
			cam.position = cam_look_pos + Vector3(sin(cam_yaw) * h_f88, v_f88, cos(cam_yaw) * h_f88)
			cam.look_at(cam_look_pos, Vector3.UP)
		for _w88 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint89_updraft_minimap":
		if pause_menu and lang_env == "":
			pause_menu.set_language("en")
		cam_mode = 0
		cam_zoom = 0.40
		cam_dist_smooth = 24.0 * cam_zoom
		cam_pitch = 0.34
		lv = 3; exp_cur = 120; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 124.0; ck = 112.0; score = 4350
		if not _updraft_pads.is_empty():
			var pad89: Dictionary = _updraft_pads[0]
			var pad_pos89: Vector3 = pad89["pos"]
			pad89["phase"] = 0.52
			for yaw_c in [0.45, -0.45, 1.15, -1.15, 2.0, -2.0, PI]:
				var h_c89 := cos(cam_pitch) * cam_dist_smooth
				var v_c89 := sin(cam_pitch) * cam_dist_smooth
				var c_try := pad_pos89 + Vector3(sin(yaw_c) * h_c89, v_c89, cos(yaw_c) * h_c89)
				var m1 := pad_pos89.lerp(c_try, 0.5)
				if not city.is_blocked(c_try.x, c_try.z, 1.6, 0.5) and not city.is_blocked(m1.x, m1.z, 1.4, 0.5):
					cam_yaw = yaw_c; cam_yaw_smooth = yaw_c
					break
			facing_dir = Vector2(-sin(cam_yaw), -cos(cam_yaw))
			char_pos = pad_pos89 + Vector3(2.2, 0.0, 0.6)
			char_pos.y = city.get_floor_height(char_pos.x, char_pos.z, 0.3)
			_update_updraft_pads(0.016, false)
			hero.abort_action()
			hero.position = char_pos
			hero.update_hero(0.05, facing_dir, 0.0, true, 0.0, false, false, false)
			char_shadow.position = Vector3(char_pos.x + 0.12, char_pos.y + 0.02, char_pos.z + 0.10)
			char_shadow.scale = Vector3.ONE
			if missions and missions.minimap_widget:
				missions.update_missions(0.016, char_pos, facing_dir, [])
				var mc89 := missions.minimap_widget as MissionSystem.MinimapCanvas
				var proj89 := mc89.world_to_minimap(Vector2(pad_pos89.x, pad_pos89.z))
				mc89.hover_local = proj89["pos"] if bool(proj89["inside"]) else proj89["clamped"]
				mc89.hover_active = true
				mc89.queue_redraw()
			cam_look_pos = pad_pos89 + Vector3(0.0, 0.9, 0.0)
			var h_f89 := cos(cam_pitch) * cam_dist_smooth
			var v_f89 := sin(cam_pitch) * cam_dist_smooth
			cam.position = cam_look_pos + Vector3(sin(cam_yaw) * h_f89, v_f89, cos(cam_yaw) * h_f89)
			cam.look_at(cam_look_pos, Vector3.UP)
		for _w89 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint90_updraft_waypoint":
		if pause_menu and lang_env == "":
			pause_menu.set_language("en")
		cam_mode = 0
		cam_zoom = 0.40
		cam_dist_smooth = 24.0 * cam_zoom
		cam_pitch = 0.34
		lv = 3; exp_cur = 120; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 124.0; ck = 112.0; score = 4480
		if not _updraft_pads.is_empty():
			var pad90: Dictionary = _updraft_pads[0]
			var pad_pos90: Vector3 = pad90["pos"]
			pad90["phase"] = 0.52
			for yaw_c in [0.45, -0.45, 1.15, -1.15, 2.0, -2.0, PI]:
				var h_c90 := cos(cam_pitch) * cam_dist_smooth
				var v_c90 := sin(cam_pitch) * cam_dist_smooth
				var c_try := pad_pos90 + Vector3(sin(yaw_c) * h_c90, v_c90, cos(yaw_c) * h_c90)
				var m1 := pad_pos90.lerp(c_try, 0.5)
				if not city.is_blocked(c_try.x, c_try.z, 1.6, 0.5) and not city.is_blocked(m1.x, m1.z, 1.4, 0.5):
					cam_yaw = yaw_c; cam_yaw_smooth = yaw_c
					break
			facing_dir = Vector2(-sin(cam_yaw), -cos(cam_yaw))
			char_pos = pad_pos90 + Vector3(2.2, 0.0, 0.6)
			char_pos.y = city.get_floor_height(char_pos.x, char_pos.z, 0.3)
			_update_updraft_pads(0.016, false)
			hero.abort_action()
			hero.position = char_pos
			hero.update_hero(0.05, facing_dir, 0.0, true, 0.0, false, false, false)
			char_shadow.position = Vector3(char_pos.x + 0.12, char_pos.y + 0.02, char_pos.z + 0.10)
			char_shadow.scale = Vector3.ONE
			if missions and missions.minimap_widget:
				missions.update_missions(0.016, char_pos, facing_dir, [])
				var mc90 := missions.minimap_widget as MissionSystem.MinimapCanvas
				var proj90 := mc90.world_to_minimap(Vector2(pad_pos90.x, pad_pos90.z))
				var click_pos90: Vector2 = proj90["pos"] if bool(proj90["inside"]) else proj90["clamped"]
				mc90.hover_local = click_pos90
				mc90.hover_active = true
				missions._on_minimap_ping(click_pos90)
				missions.update_missions(0.016, char_pos, facing_dir, [])
			cam_look_pos = pad_pos90 + Vector3(0.0, 0.9, 0.0)
			var h_f90 := cos(cam_pitch) * cam_dist_smooth
			var v_f90 := sin(cam_pitch) * cam_dist_smooth
			cam.position = cam_look_pos + Vector3(sin(cam_yaw) * h_f90, v_f90, cos(cam_yaw) * h_f90)
			cam.look_at(cam_look_pos, Vector3.UP)
		for _w90 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint91_updraft_autoclear":
		if pause_menu and lang_env == "":
			pause_menu.set_language("en")
		cam_mode = 0
		cam_zoom = 0.36
		cam_dist_smooth = 24.0 * cam_zoom
		cam_pitch = 0.30
		lv = 3; exp_cur = 120; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 124.0; ck = 112.0; score = 4620
		if not _updraft_pads.is_empty():
			var pad91: Dictionary = _updraft_pads[mini(2, _updraft_pads.size() - 1)]
			var pad_pos91: Vector3 = pad91["pos"]
			for yaw_c in [0.35, -0.35, 1.1, -1.1, 2.0, -2.0, PI]:
				var h_c91 := cos(cam_pitch) * cam_dist_smooth
				var v_c91 := sin(cam_pitch) * cam_dist_smooth
				var c_try := pad_pos91 + Vector3(sin(yaw_c) * h_c91, v_c91, cos(yaw_c) * h_c91)
				var m1 := pad_pos91.lerp(c_try, 0.5)
				if not city.is_blocked(c_try.x, c_try.z, 1.6, 0.5) and not city.is_blocked(m1.x, m1.z, 1.4, 0.5):
					cam_yaw = yaw_c; cam_yaw_smooth = yaw_c
					break
			facing_dir = Vector2(-sin(cam_yaw), -cos(cam_yaw))
			if missions:
				missions.update_missions(0.016, pad_pos91 + Vector3(12.0, 0.0, 0.0), facing_dir, [])
				missions.ping_waypoint_at(pad_pos91)
			char_pos = pad_pos91
			_update_updraft_pads(0.016, true)
			hero.abort_action()
			char_pos.y = pad_pos91.y + 1.85
			hero.position = char_pos
			hero.update_hero(0.05, facing_dir, 0.35, false, char_vy, false, false, false)
			var sh_s91 := clampf(1.0 - maxf(0.0, char_pos.y - pad_pos91.y) * 0.20, 0.45, 1.0)
			char_shadow.position = Vector3(char_pos.x + 0.12, pad_pos91.y + 0.02, char_pos.z + 0.10)
			char_shadow.scale = Vector3(sh_s91, 1.0, sh_s91)
			if missions:
				missions.update_missions(0.016, char_pos, facing_dir, [])
			cam_look_pos = pad_pos91 + Vector3(0.0, 1.1, 0.0)
			var h_f91 := cos(cam_pitch) * cam_dist_smooth
			var v_f91 := sin(cam_pitch) * cam_dist_smooth
			cam.position = cam_look_pos + Vector3(sin(cam_yaw) * h_f91, v_f91, cos(cam_yaw) * h_f91)
			cam.look_at(cam_look_pos, Vector3.UP)
		for _w91 in 4:
			await get_tree().process_frame
	elif pose_env in ["sprint92_wind_glide", "sprint93_glide_hud"]:
		if pause_menu and lang_env == "":
			pause_menu.set_language("en")
		cam_mode = 0
		cam_zoom = 0.46
		cam_dist_smooth = 24.0 * cam_zoom
		cam_pitch = 0.30
		lv = 3; exp_cur = 120; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 124.0; ck = 112.0; score = 4850
		if not _updraft_pads.is_empty():
			var pad92: Dictionary = _updraft_pads[mini(2, _updraft_pads.size() - 1)]
			var pad_pos92: Vector3 = pad92["pos"]
			for yaw_c in [0.35, -0.35, 1.1, -1.1, 2.0, -2.0, PI]:
				var h_c92 := cos(cam_pitch) * cam_dist_smooth
				var v_c92 := sin(cam_pitch) * cam_dist_smooth
				var c_try := pad_pos92 + Vector3(sin(yaw_c) * h_c92, v_c92, cos(yaw_c) * h_c92)
				var m1 := pad_pos92.lerp(c_try, 0.5)
				if not city.is_blocked(c_try.x, c_try.z, 1.6, 0.5) and not city.is_blocked(m1.x, m1.z, 1.4, 0.5):
					cam_yaw = yaw_c; cam_yaw_smooth = yaw_c
					break
			facing_dir = Vector2(-sin(cam_yaw), -cos(cam_yaw))
			char_pos = pad_pos92
			updraft_glide_t = 1.6 if pose_env == "sprint92_wind_glide" else 1.3
			updraft_wind_dash_active = false
			updraft_wind_dash_used = false
			hero.abort_action()
			char_pos.y = pad_pos92.y + 1.55
			char_vy = -1.8
			is_grounded = false
			dash_cd = 0.0
			if pose_env == "sprint92_wind_glide":
				_do_dash()
				if vfx:
					vfx._process(0.12)
			hero.position = char_pos
			hero.update_hero(0.05, facing_dir, 0.85 if pose_env == "sprint92_wind_glide" else 0.0, false, char_vy, false, false, false)
			var sh_s92 := clampf(1.0 - maxf(0.0, char_pos.y - pad_pos92.y) * 0.20, 0.45, 1.0)
			char_shadow.position = Vector3(char_pos.x + 0.12, pad_pos92.y + 0.02, char_pos.z + 0.10)
			char_shadow.scale = Vector3(sh_s92, 1.0, sh_s92)
			cam_look_pos = char_pos + Vector3(0.0, 1.35, 0.0)
			var h_f92 := cos(cam_pitch) * cam_dist_smooth
			var v_f92 := sin(cam_pitch) * cam_dist_smooth
			cam.position = cam_look_pos + Vector3(sin(cam_yaw) * h_f92, v_f92, cos(cam_yaw) * h_f92)
			cam.look_at(cam_look_pos, Vector3.UP)
		for _w92 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint8_boss_phase2" or pose_env == "sprint64_boss_phase2":
		cam_zoom = 0.72
		cam_dist_smooth = 24.0 * cam_zoom
		lv = 3; exp_cur = 80; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 110.0; ck = 88.0; score = 2460; combo_hits = 10; parry_streak = 2; parry_streak_t = 3.4
		best_score = 2460; best_rank = "S"; best_streak = 3; best_combo = 12
		skill_cds["kunai"] = get_kunai_cooldown()
		var boss_cap8: Dictionary = {}
		if enemies:
			var b_list8: Array = enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list8.is_empty():
				boss_cap8 = b_list8[0]
				var b_xz8: Vector2 = city.find_clear_ground(Vector2(char_pos.x - 1.8, char_pos.z - 5.2), 0.0, 8.0)
				var b_fy8: float = city.get_floor_height(b_xz8.x, b_xz8.y, char_pos.y)
				boss_cap8["pos"] = Vector3(b_xz8.x, b_fy8, b_xz8.y)
				boss_cap8["node"].position = boss_cap8["pos"]
				boss_cap8["facing"] = Vector2(char_pos.x - b_xz8.x, char_pos.z - b_xz8.y).normalized()
				facing_dir = -boss_cap8["facing"]
				boss_cap8["hp"] = float(boss_cap8["max_hp"]) * 0.60
		for _w in 16:
			await get_tree().process_frame
		if enemies and not boss_cap8.is_empty():
			enemies._damage_enemy(boss_cap8, float(boss_cap8["max_hp"]) * 0.25, boss_cap8["facing"], 0.0, true, 30.0)
			boss_cap8["state"] = "aoe_windup"
			boss_cap8["state_t"] = 0.55
			boss_cap8["hit_pending"] = false
			enemies._spawn_boss_shurikens(boss_cap8["pos"], boss_cap8["facing"], boss_cap8)
			for pr in enemies.enemy_shurikens:
				var pn: MeshInstance3D = pr["node"]
				var pd: Vector2 = pr["dir"]
				pn.position += Vector3(pd.x, 0.0, pd.y) * 1.1
		for i in 5:
			await get_tree().process_frame
	elif pose_env == "sprint65_kunai_telegraph":
		cam_zoom = 0.66
		cam_dist_smooth = 24.0 * cam_zoom
		lv = 3; exp_cur = 80; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 115.0; ck = 95.0; score = 1480; combo_hits = 5; parry_streak = 1; parry_streak_t = 2.8
		skill_cds["kunai"] = get_kunai_cooldown()
		var r_cap65: Dictionary = {}
		if enemies:
			var r_list65: Array = enemies.enemies.filter(func(x): return x.get("kind", "") == "ranged" and not x["dead"])
			if not r_list65.is_empty():
				r_cap65 = r_list65[0]
				var r_xz65: Vector2 = city.find_clear_ground(Vector2(char_pos.x + 1.8, char_pos.z - 6.8), 0.0, 8.0)
				var r_fy65: float = city.get_floor_height(r_xz65.x, r_xz65.y, char_pos.y)
				r_cap65["pos"] = Vector3(r_xz65.x, r_fy65, r_xz65.y)
				r_cap65["node"].position = r_cap65["pos"]
				r_cap65["facing"] = Vector2(char_pos.x - r_xz65.x, char_pos.z - r_xz65.y).normalized()
				facing_dir = -r_cap65["facing"]
				r_cap65["shuriken_cd"] = 99.0
		for _w in 16:
			await get_tree().process_frame
		if enemies and not r_cap65.is_empty():
			r_cap65["state"] = "kunai_windup"
			r_cap65["state_t"] = 0.16
			r_cap65["hit_pending"] = true
			r_cap65["node"].trigger_action("Throw")
			enemies._update_kunai_telegraph(r_cap65, r_cap65["pos"], char_pos, 0.76)
		for i in 2:
			await get_tree().process_frame
	elif pose_env == "sprint66_boss_fan_telegraph":
		cam_zoom = 0.68
		cam_dist_smooth = 24.0 * cam_zoom
		lv = 4; exp_cur = 110; exp_next = 230; max_hp = 140.0; max_ck = 140.0
		hp = 122.0; ck = 104.0; score = 2140; combo_hits = 7; parry_streak = 2; parry_streak_t = 3.1
		skill_cds["kunai"] = get_kunai_cooldown()
		var boss_cap66: Dictionary = {}
		if enemies:
			var b_list66: Array = enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list66.is_empty():
				boss_cap66 = b_list66[0]
				var b_xz66: Vector2 = city.find_clear_ground(Vector2(char_pos.x + 1.8, char_pos.z - 8.4), 0.0, 8.0)
				var b_fy66: float = city.get_floor_height(b_xz66.x, b_xz66.y, char_pos.y)
				boss_cap66["pos"] = Vector3(b_xz66.x, b_fy66, b_xz66.y)
				boss_cap66["node"].position = boss_cap66["pos"]
				boss_cap66["facing"] = Vector2(char_pos.x - b_xz66.x, char_pos.z - b_xz66.y).normalized()
				facing_dir = -boss_cap66["facing"]
				boss_cap66["shuriken_cd"] = 99.0
		for _w in 16:
			await get_tree().process_frame
		if enemies and not boss_cap66.is_empty():
			boss_cap66["state"] = "kunai_windup"
			boss_cap66["state_t"] = 0.16
			boss_cap66["hit_pending"] = true
			boss_cap66["node"].trigger_action("Throw")
			enemies._update_kunai_telegraph(boss_cap66, boss_cap66["pos"], char_pos, 0.78)
		for i in 2:
			await get_tree().process_frame
	elif pose_env == "sprint67_parry_deflect":
		cam_zoom = 0.68
		cam_dist_smooth = 24.0 * cam_zoom
		lv = 4; exp_cur = 120; exp_next = 230; max_hp = 140.0; max_ck = 140.0
		hp = 126.0; ck = 115.0; score = 2480; combo_hits = 9; parry_streak = 3; parry_streak_t = 3.4
		skill_cds["kunai"] = get_kunai_cooldown()
		var boss_cap67: Dictionary = {}
		if enemies:
			var b_list67: Array = enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list67.is_empty():
				boss_cap67 = b_list67[0]
				var b_xz67: Vector2 = city.find_clear_ground(Vector2(char_pos.x + 1.6, char_pos.z - 8.2), 0.0, 8.0)
				var b_fy67: float = city.get_floor_height(b_xz67.x, b_xz67.y, char_pos.y)
				boss_cap67["pos"] = Vector3(b_xz67.x, b_fy67, b_xz67.y)
				boss_cap67["node"].position = boss_cap67["pos"]
				boss_cap67["facing"] = Vector2(char_pos.x - b_xz67.x, char_pos.z - b_xz67.y).normalized()
				facing_dir = -boss_cap67["facing"]
				boss_cap67["shuriken_cd"] = 99.0
				enemies._damage_enemy(boss_cap67, float(boss_cap67["max_hp"]) * 0.60, Vector2(0, -1), 0.0, false, 20.0)
				enemies._sync_boss_aura(true, boss_cap67["pos"], 0.1)
		for _w in 16:
			await get_tree().process_frame
		if enemies and not boss_cap67.is_empty():
			enemies._spawn_boss_shurikens(boss_cap67["pos"], boss_cap67["facing"], boss_cap67)
			if enemies.enemy_shurikens.size() >= 5:
				var mid_s: Dictionary = enemies.enemy_shurikens[2]
				var mid_n: MeshInstance3D = mid_s["node"]
				mid_n.position = char_pos + Vector3(facing_dir.x * 1.4, 1.1, facing_dir.y * 1.4)
				enemies._deflect_projectile(mid_s, mid_n)
				for si in enemies.enemy_shurikens.size():
					if si != 2:
						var sn: MeshInstance3D = enemies.enemy_shurikens[si]["node"]
						var sd: Vector2 = enemies.enemy_shurikens[si]["dir"]
						sn.position = boss_cap67["pos"] + Vector3(sd.x * 3.6, 1.1, sd.y * 3.6)
			if vfx:
				vfx.spawn_shockwave(char_pos, Color(1.0, 0.85, 0.25), 2.8, 0.35)
				vfx.spawn_damage_num(char_pos, "PARRY x3! +30 CK", Color(1.0, 0.9, 0.3), 1.2)
		for i in 2:
			await get_tree().process_frame
	elif pose_env == "sprint68_multi_deflect":
		cam_zoom = 0.68
		cam_dist_smooth = 24.0 * cam_zoom
		lv = 4; exp_cur = 140; exp_next = 230; max_hp = 140.0; max_ck = 140.0
		hp = 132.0; ck = 125.0; score = 2760; combo_hits = 11; parry_streak = 3; parry_streak_t = 3.5
		skill_cds["kunai"] = get_kunai_cooldown()
		var boss_cap68: Dictionary = {}
		if enemies:
			var b_list68: Array = enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list68.is_empty():
				boss_cap68 = b_list68[0]
				var b_xz68: Vector2 = city.find_clear_ground(Vector2(char_pos.x + 1.6, char_pos.z - 8.2), 0.0, 8.0)
				var b_fy68: float = city.get_floor_height(b_xz68.x, b_xz68.y, char_pos.y)
				boss_cap68["pos"] = Vector3(b_xz68.x, b_fy68, b_xz68.y)
				boss_cap68["node"].position = boss_cap68["pos"]
				boss_cap68["facing"] = Vector2(char_pos.x - b_xz68.x, char_pos.z - b_xz68.y).normalized()
				facing_dir = -boss_cap68["facing"]
				boss_cap68["shuriken_cd"] = 99.0
				enemies._damage_enemy(boss_cap68, float(boss_cap68["max_hp"]) * 0.60, Vector2(0, -1), 0.0, false, 20.0)
				enemies._sync_boss_aura(true, boss_cap68["pos"], 0.1)
		for _w in 16:
			await get_tree().process_frame
		if enemies and not boss_cap68.is_empty():
			enemies._spawn_boss_shurikens(boss_cap68["pos"], boss_cap68["facing"], boss_cap68)
			if enemies.enemy_shurikens.size() >= 5:
				var parry_origin := char_pos + Vector3(facing_dir.x * 1.4, 1.1, facing_dir.y * 1.4)
				var side_dir := Vector2(-facing_dir.y, facing_dir.x)
				enemies.enemy_shurikens[1]["node"].position = parry_origin + Vector3(side_dir.x * -0.55, 0.0, side_dir.y * -0.55)
				enemies.enemy_shurikens[2]["node"].position = parry_origin
				enemies.enemy_shurikens[3]["node"].position = parry_origin + Vector3(side_dir.x * 0.55, 0.0, side_dir.y * 0.55)
				for si in [0, 4]:
					var sn: MeshInstance3D = enemies.enemy_shurikens[si]["node"]
					var sd: Vector2 = enemies.enemy_shurikens[si]["dir"]
					sn.position = boss_cap68["pos"] + Vector3(sd.x * 4.2, 1.1, sd.y * 4.2)
				enemies._deflect_projectile(enemies.enemy_shurikens[2], enemies.enemy_shurikens[2]["node"])
			if vfx:
				vfx.spawn_shockwave(char_pos, Color(1.0, 0.85, 0.25), 2.8, 0.35)
		for i in 2:
			await get_tree().process_frame
	elif pose_env == "sprint11_clones":
		cam_zoom = 0.68
		cam_dist_smooth = 24.0 * cam_zoom
		lv = 3; exp_cur = 65; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 118.0; ck = 80.0; score = 2180; combo_hits = 8; parry_streak = 2; parry_streak_t = 3.2
		best_score = 2640; best_rank = "S"; best_streak = 4; best_combo = 14; best_wave = 3
		facing_dir = Vector2(0.0, -1.0)
		if enemies:
			var melee_list: Array = enemies.enemies.filter(func(x): return not x["dead"] and not x["is_boss"])
			var spots := [Vector2(-1.8, -4.4), Vector2(1.9, -4.8), Vector2(0.2, -5.8)]
			for si in mini(melee_list.size(), spots.size()):
				var ec: Dictionary = melee_list[si]
				var exz: Vector2 = city.find_clear_ground(Vector2(char_pos.x, char_pos.z) + spots[si], 0.0, 8.0)
				var efy: float = city.get_floor_height(exz.x, exz.y, char_pos.y)
				ec["pos"] = Vector3(exz.x, efy, exz.y)
				ec["node"].position = ec["pos"]
				ec["facing"] = Vector2(char_pos.x - exz.x, char_pos.z - exz.y).normalized()
		for _w in 14:
			await get_tree().process_frame
		_spawn_clones()
		skill_cds["clones"] = 7.6
		for _cstep in 8:
			await get_tree().process_frame
		if vfx:
			vfx.spawn_hiraishin_flash(char_pos + Vector3(-1.4, 0.0, 0.4), char_pos + Vector3(0.4, 0.0, -2.0))
			vfx.spawn_shockwave(char_pos, Color(1.0, 0.94, 0.68), 3.4, 0.45)
		if missions:
			missions.show_toast("Shadow Clone Jutsu! (x3 Clones)" if lang_code == "en" else "Ảnh Phân Thân! (x3 Phân thân)", Color(1.0, 0.88, 0.34))
		for _w2 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint13_ramen_drone":
		cam_zoom = 0.62
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = 0.35; cam_yaw_smooth = 0.35; cam_pitch = 0.48
		lv = 3; exp_cur = 72; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 130.0; ck = 130.0; score = 1920; combo_hits = 6; parry_streak = 2; parry_streak_t = 3.2
		best_score = 2640; best_rank = "S"; best_streak = 4; best_combo = 14; best_wave = 3
		ramen_buff_t = 18.4; ramen_cd = 28.4
		if city:
			var r_xz := city.find_clear_ground(Vector2(city.ramen_pos.x - 1.6, city.ramen_pos.z + 2.2), 0.0, 4.0)
			var r_fy := city.get_floor_height(r_xz.x, r_xz.y, 0.25)
			char_pos = Vector3(r_xz.x, r_fy, r_xz.y)
			hero.position = char_pos
			facing_dir = Vector2(city.ramen_pos.x - r_xz.x, city.ramen_pos.z - r_xz.y).normalized()
			cam_look_pos = char_pos + Vector3(0.5, 1.0, -0.8)
		for _w in 12:
			await get_tree().process_frame
		if vfx and city:
			vfx.spawn_shockwave(city.ramen_pos, Color(1.0, 0.72, 0.24), 2.8, 0.50)
			vfx.spawn_damage_num(char_pos + Vector3(0.0, 0.9, 0.0), "+RAMEN BUFF!", Color(1.0, 0.84, 0.30), 1.05)
		if missions:
			var fb := "Ichiraku Ramen: Full HP/CK + Ramen Stamina (%ds)!"
			var msg := (pause_menu.tr_loc("TOAST_RAMEN_BUFF", fb) % int(RAMEN_BUFF_DURATION)) if pause_menu else (fb % int(RAMEN_BUFF_DURATION))
			missions.show_toast(msg, Color(1.0, 0.82, 0.34))
		for _w2 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint14_drone_minimap":
		cam_mode = 1
		drone_dist = 92.0
		cam_dist_smooth = drone_dist
		cam_yaw = 0.42; cam_yaw_smooth = 0.42; cam_pitch = 0.68
		lv = 3; exp_cur = 85; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 130.0; ck = 122.0; score = 2850; combo_hits = 8; parry_streak = 2; parry_streak_t = 3.4
		best_score = 3200; best_rank = "S"; best_streak = 4; best_combo = 14; best_wave = 3
		ramen_buff_t = 14.5
		if city:
			var p_xz := city.find_clear_ground(Vector2(city.ramen_pos.x - 42.0, city.ramen_pos.z + 36.0), 0.0, 8.0)
			var p_fy := city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			hero.position = char_pos
			drone_target = Vector3(city.ramen_pos.x - 16.0, 8.0, city.ramen_pos.z + 12.0)
			clamp_drone_view()
			var h_c := cos(cam_pitch) * drone_dist
			var v_c := sin(cam_pitch) * drone_dist
			cam.position = drone_target + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
			cam_look_pos = drone_target + Vector3(0.0, 1.0, 0.0)
		for _w in 18:
			await get_tree().process_frame
	elif pose_env == "sprint15_minimap_zoom_wp":
		cam_mode = 0
		cam_zoom = 0.85
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = 0.25; cam_yaw_smooth = 0.25; cam_pitch = 0.52
		lv = 3; exp_cur = 92; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 42.0; ck = 96.0; score = 2940; combo_hits = 6; ramen_cd = 0.0; ramen_buff_t = 0.0
		best_score = 3200; best_rank = "S"; best_streak = 4; best_combo = 14; best_wave = 3
		if city:
			var p_xz := city.find_clear_ground(Vector2(city.ramen_pos.x - 96.0, city.ramen_pos.z - 54.0), 0.0, 12.0)
			var p_fy := city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			hero.position = char_pos
			facing_dir = Vector2(0.45, -0.89).normalized()
			var wp_xz := city.find_clear_ground(Vector2(char_pos.x + 11.0, char_pos.z - 16.0), 0.0, 8.0)
			if missions:
				missions.set_minimap_zoom(420.0)
				missions.set_waypoint(Vector3(wp_xz.x, 0.3, wp_xz.y))
				missions.set_low_hp_aid(true)
				missions.show_toast("Minimap Radar: District (420m)", Color(0.36, 0.94, 1.0))
			var h_c := cos(cam_pitch) * cam_dist_smooth
			var v_c := sin(cam_pitch) * cam_dist_smooth
			cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
			cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		for _w in 18:
			await get_tree().process_frame
	elif pose_env == "sprint16_minimap_ping":
		cam_mode = 0
		cam_zoom = 1.0
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = -0.28; cam_yaw_smooth = -0.28; cam_pitch = 0.42
		lv = 3; exp_cur = 96; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 114.0; ck = 104.0; score = 3120; combo_hits = 7; parry_streak = 2; parry_streak_t = 3.2
		best_score = 3200; best_rank = "S"; best_streak = 4; best_combo = 14; best_wave = 3
		if city:
			var p_xz := city.find_clear_ground(Vector2(city.ramen_pos.x - 96.0, city.ramen_pos.z - 54.0), 0.0, 12.0)
			var p_fy := city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			hero.position = char_pos
			facing_dir = Vector2(0.55, -0.83).normalized()
			if missions and missions.minimap_widget:
				missions.player_xz = Vector2(char_pos.x, char_pos.z)
				var mc_p := missions.minimap_widget as MissionSystem.MinimapCanvas
				mc_p.p_xz = missions.player_xz
				missions.set_minimap_zoom(210.0)
				missions._on_minimap_ping(mc_p.size * 0.5 + Vector2(6.5, -5.5))
			var h_c := cos(cam_pitch) * cam_dist_smooth
			var v_c := sin(cam_pitch) * cam_dist_smooth
			cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
			cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		for _w in 18:
			await get_tree().process_frame
	elif pose_env == "sprint17_waypoint_compass":
		cam_mode = 0
		cam_zoom = 1.0
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = -0.25; cam_yaw_smooth = -0.25; cam_pitch = 0.45
		lv = 3; exp_cur = 110; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 118.0; ck = 112.0; score = 3450; combo_hits = 8; parry_streak = 2; parry_streak_t = 3.4
		best_score = 3450; best_rank = "S"; best_streak = 4; best_combo = 14; best_wave = 3
		if city:
			var p_xz := city.find_clear_ground(Vector2(city.ramen_pos.x - 96.0, city.ramen_pos.z - 54.0), 0.0, 12.0)
			var p_fy := city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			hero.position = char_pos
			facing_dir = Vector2(0.55, -0.83).normalized()
			var h_c := cos(cam_pitch) * cam_dist_smooth
			var v_c := sin(cam_pitch) * cam_dist_smooth
			cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
			cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
			cam.look_at(cam_look_pos, Vector3.UP)
			if missions:
				missions.player_xz = Vector2(char_pos.x, char_pos.z)
				missions.set_minimap_zoom(210.0)
				# Place waypoint behind & left of camera so offscreen compass arrow + XXm appears cleanly on screen edge
				var wp_off := Vector3(char_pos.x - 74.0, 0.3, char_pos.z + 52.0)
				missions.set_waypoint(wp_off)
				missions.update_compass(cam)
		for _w in 18:
			await get_tree().process_frame
	elif pose_env == "sprint18_lowhp_compass":
		cam_mode = 0
		cam_zoom = 1.0
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = -0.25; cam_yaw_smooth = -0.25; cam_pitch = 0.45
		lv = 3; exp_cur = 115; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 46.0; ck = 98.0; ramen_cd = 0.0; score = 3620; combo_hits = 8; parry_streak = 2; parry_streak_t = 3.4
		best_score = 3620; best_rank = "S"; best_streak = 4; best_combo = 14; best_wave = 3
		if city:
			var p_xz := city.find_clear_ground(Vector2(city.ramen_pos.x - 96.0, city.ramen_pos.z - 54.0), 0.0, 12.0)
			var p_fy := city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			hero.position = char_pos
			facing_dir = Vector2(0.55, -0.83).normalized()
			var h_c := cos(cam_pitch) * cam_dist_smooth
			var v_c := sin(cam_pitch) * cam_dist_smooth
			cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
			cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
			cam.look_at(cam_look_pos, Vector3.UP)
			if missions:
				missions.player_xz = Vector2(char_pos.x, char_pos.z)
				missions.set_minimap_zoom(210.0)
				var wp_off := Vector3(char_pos.x - 80.0, 0.3, char_pos.z + 45.0)
				missions.set_waypoint(wp_off)
				missions.set_low_hp_aid(true)
				missions.update_compass(cam)
		for _w in 18:
			await get_tree().process_frame
	elif pose_env == "sprint19_objective_compass":
		cam_mode = 0
		cam_zoom = 1.0
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = -0.25; cam_yaw_smooth = -0.25; cam_pitch = 0.45
		lv = 3; exp_cur = 124; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 122.0; ck = 114.0; ramen_cd = 0.0; score = 3840; combo_hits = 9; parry_streak = 2; parry_streak_t = 3.4
		best_score = 3840; best_rank = "S"; best_streak = 4; best_combo = 14; best_wave = 3
		compass_obj = true
		if city:
			var p_xz := city.find_clear_ground(Vector2(city.ramen_pos.x - 96.0, city.ramen_pos.z - 54.0), 0.0, 12.0)
			var p_fy := city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			hero.position = char_pos
			if missions:
				missions.player_xz = Vector2(char_pos.x, char_pos.z)
				missions.set_compass_obj(true)
				var obj_t := missions.get_nearest_objective()
				if not obj_t.is_empty():
					var op: Vector3 = obj_t["pos"]
					var to_obj := Vector2(op.x - char_pos.x, op.z - char_pos.z)
					if to_obj.length_squared() > 0.1:
						# Camera looks along (-sin(yaw), -cos(yaw)); atan2(to_obj.x, to_obj.y) looks AWAY from nearest objective
						var away_yaw := atan2(to_obj.x, to_obj.y) - 0.45
						cam_yaw = away_yaw; cam_yaw_smooth = away_yaw
						facing_dir = Vector2(-sin(away_yaw), -cos(away_yaw)).normalized()
			var h_c := cos(cam_pitch) * cam_dist_smooth
			var v_c := sin(cam_pitch) * cam_dist_smooth
			cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
			cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
			cam.look_at(cam_look_pos, Vector3.UP)
			if missions:
				missions.set_minimap_zoom(210.0)
				var back_dir := Vector2(sin(cam_yaw), cos(cam_yaw)).normalized()
				var left_dir := Vector2(-back_dir.y, back_dir.x)
				var wp_off := Vector3(char_pos.x + (back_dir.x * 64.0 + left_dir.x * 58.0), 0.3, char_pos.z + (back_dir.y * 64.0 + left_dir.y * 58.0))
				missions.set_waypoint(wp_off)
				missions.update_compass(cam)
		for _w in 18:
			await get_tree().process_frame
	elif pose_env == "sprint20_boss_nearest_bgm":
		cam_mode = 0
		cam_zoom = 0.88
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = 0.0; cam_yaw_smooth = 0.0; cam_pitch = 0.44
		lv = 3; exp_cur = 140; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 116.0; ck = 108.0; ramen_cd = 0.0; score = 4120; combo_hits = 10; parry_streak = 2; parry_streak_t = 3.2
		best_score = 4120; best_rank = "S"; best_streak = 4; best_combo = 14; best_wave = 3
		compass_obj = true; bgm_enabled = true
		_sync_settings_ui()
		if city:
			var p_xz := city.find_clear_ground(Vector2(city.ramen_pos.x - 90.0, city.ramen_pos.z - 48.0), 0.0, 12.0)
			var p_fy := city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			hero.position = char_pos
			facing_dir = Vector2(0.0, -1.0)
		if missions:
			missions.player_xz = Vector2(char_pos.x, char_pos.z)
			for s20 in missions.scrolls:
				s20["done"] = true
				if is_instance_valid(s20["node"]): s20["node"].visible = false
			for l20 in missions.landmark_goals:
				l20["done"] = true
				if is_instance_valid(l20["node"]): l20["node"].visible = false
			missions.scrolls_done = missions.scrolls.size()
			missions.landmarks_done = missions.landmark_goals.size()
			missions.set_compass_obj(true)
			missions.clear_waypoint()
		if enemies:
			var b_list20: Array = enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list20.is_empty():
				var boss20: Dictionary = b_list20[0]
				var b_xz20: Vector2 = city.find_clear_ground(Vector2(char_pos.x - 10.0, char_pos.z + 22.0), 0.0, 8.0)
				var b_fy20: float = city.get_floor_height(b_xz20.x, b_xz20.y, char_pos.y)
				boss20["pos"] = Vector3(b_xz20.x, b_fy20, b_xz20.y)
				boss20["node"].position = boss20["pos"]
				boss20["hp"] = float(boss20["max_hp"]) * 0.72
				enemies._set_quad_bar(boss20["hp_bar"], 0.72)
		var h_c := cos(cam_pitch) * cam_dist_smooth
		var v_c := sin(cam_pitch) * cam_dist_smooth
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
		cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		if missions:
			missions._refresh_tracker()
			missions.update_compass(cam)
		for _w in 18:
			await get_tree().process_frame
	elif pose_env == "sprint21_boss_ring_duck":
		cam_mode = 0
		cam_zoom = 0.78
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = 0.14; cam_yaw_smooth = 0.14; cam_pitch = 0.44
		lv = 3; exp_cur = 152; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 114.0; ck = 102.0; ramen_cd = 0.0; score = 4480; combo_hits = 11; parry_streak = 2; parry_streak_t = 3.4
		best_score = 4480; best_rank = "S"; best_streak = 4; best_combo = 14; best_wave = 3
		skill_cds["kunai"] = get_kunai_cooldown()
		if city:
			var p_xz := city.find_clear_ground(Vector2(city.ramen_pos.x - 90.0, city.ramen_pos.z - 48.0), 0.0, 12.0)
			var p_fy := city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			hero.position = char_pos
			facing_dir = Vector2(-0.18, -0.98).normalized()
		if missions:
			missions.player_xz = Vector2(char_pos.x, char_pos.z)
			missions.set_minimap_zoom(210.0)
			missions.clear_waypoint()
		var boss_cap21: Dictionary = {}
		if enemies:
			var b_list21: Array = enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list21.is_empty():
				boss_cap21 = b_list21[0]
				var b_xz21: Vector2 = city.find_clear_ground(Vector2(char_pos.x - 4.0, char_pos.z - 16.0), 0.0, 8.0)
				var b_fy21: float = city.get_floor_height(b_xz21.x, b_xz21.y, char_pos.y)
				boss_cap21["pos"] = Vector3(b_xz21.x, b_fy21, b_xz21.y)
				boss_cap21["node"].position = boss_cap21["pos"]
				boss_cap21["facing"] = Vector2(char_pos.x - b_xz21.x, char_pos.z - b_xz21.y).normalized()
				boss_cap21["hp"] = float(boss_cap21["max_hp"]) * 0.60
			var mob_list21: Array = enemies.enemies.filter(func(x): return not x["is_boss"] and not x["dead"])
			var mob_offsets := [Vector2(48.0, -64.0), Vector2(-72.0, 38.0), Vector2(68.0, 48.0)]
			for mi in mini(mob_list21.size(), mob_offsets.size()):
				var me21: Dictionary = mob_list21[mi]
				var mxz := city.find_clear_ground(Vector2(char_pos.x, char_pos.z) + mob_offsets[mi], 0.0, 10.0)
				var mfy := city.get_floor_height(mxz.x, mxz.y, char_pos.y)
				me21["pos"] = Vector3(mxz.x, mfy, mxz.y)
				me21["node"].position = me21["pos"]
		var h_c := cos(cam_pitch) * cam_dist_smooth
		var v_c := sin(cam_pitch) * cam_dist_smooth
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
		cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		for _w in 12:
			await get_tree().process_frame
		if enemies and not boss_cap21.is_empty():
			enemies._damage_enemy(boss_cap21, float(boss_cap21["max_hp"]) * 0.25, boss_cap21["facing"], 0.0, true, 25.0)
		for _w2 in 8:
			await get_tree().process_frame
	elif pose_env == "sprint22_boss_ping_legend":
		cam_mode = 0
		cam_zoom = 0.80
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = -0.24; cam_yaw_smooth = -0.24; cam_pitch = 0.44
		lv = 3; exp_cur = 158; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 118.0; ck = 104.0; ramen_cd = 0.0; score = 4680; combo_hits = 12; parry_streak = 2; parry_streak_t = 3.4
		best_score = 4680; best_rank = "S"; best_streak = 4; best_combo = 14; best_wave = 3
		skill_cds["kunai"] = get_kunai_cooldown()
		if city:
			var p_xz := city.find_clear_ground(Vector2(city.ramen_pos.x - 90.0, city.ramen_pos.z - 48.0), 0.0, 12.0)
			var p_fy := city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			hero.position = char_pos
			facing_dir = Vector2(0.45, -0.89).normalized()
		if missions:
			missions.player_xz = Vector2(char_pos.x, char_pos.z)
			missions.set_minimap_zoom(210.0)
			missions.clear_waypoint()
		var boss_cap22: Dictionary = {}
		if enemies:
			var b_list22: Array = enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list22.is_empty():
				boss_cap22 = b_list22[0]
				var b_xz22: Vector2 = city.find_clear_ground(Vector2(char_pos.x + 11.0, char_pos.z - 22.0), 0.0, 8.0)
				var b_fy22: float = city.get_floor_height(b_xz22.x, b_xz22.y, char_pos.y)
				boss_cap22["pos"] = Vector3(b_xz22.x, b_fy22, b_xz22.y)
				boss_cap22["node"].position = boss_cap22["pos"]
				boss_cap22["facing"] = Vector2(char_pos.x - b_xz22.x, char_pos.z - b_xz22.y).normalized()
				boss_cap22["hp"] = float(boss_cap22["max_hp"]) * 0.60
		var h_c := cos(cam_pitch) * cam_dist_smooth
		var v_c := sin(cam_pitch) * cam_dist_smooth
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
		cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		for _w in 12:
			await get_tree().process_frame
		if enemies and not boss_cap22.is_empty():
			enemies._damage_enemy(boss_cap22, float(boss_cap22["max_hp"]) * 0.25, boss_cap22["facing"], 0.0, true, 25.0)
		var mc22 := missions.minimap_widget as MissionSystem.MinimapCanvas if (missions and missions.minimap_widget) else null
		for _w2 in 24:
			await get_tree().process_frame
			if mc22 and not mc22.radar_pings.is_empty() and float(mc22.radar_pings[0]["t"]) >= 0.42:
				break
	elif pose_env == "sprint23_vi_ripples":
		cam_mode = 0
		cam_zoom = 0.80
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = -0.24; cam_yaw_smooth = -0.24; cam_pitch = 0.44
		lv = 3; exp_cur = 158; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 118.0; ck = 104.0; ramen_cd = 0.0; score = 4680; combo_hits = 12; parry_streak = 2; parry_streak_t = 3.4
		best_score = 4680; best_rank = "S"; best_streak = 4; best_combo = 14; best_wave = 3
		skill_cds["kunai"] = get_kunai_cooldown()
		if city:
			var p_xz := city.find_clear_ground(Vector2(city.ramen_pos.x - 90.0, city.ramen_pos.z - 48.0), 0.0, 12.0)
			var p_fy := city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			hero.position = char_pos
			facing_dir = Vector2(0.25, -0.97).normalized()
		if missions:
			missions.player_xz = Vector2(char_pos.x, char_pos.z)
			missions.set_minimap_zoom(210.0)
			missions.clear_waypoint()
		var boss_cap23: Dictionary = {}
		if enemies:
			var b_list23: Array = enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list23.is_empty():
				boss_cap23 = b_list23[0]
				var b_xz23: Vector2 = city.find_clear_ground(Vector2(char_pos.x + 28.0, char_pos.z - 42.0), 0.0, 8.0)
				var b_fy23: float = city.get_floor_height(b_xz23.x, b_xz23.y, char_pos.y)
				boss_cap23["pos"] = Vector3(b_xz23.x, b_fy23, b_xz23.y)
				boss_cap23["node"].position = boss_cap23["pos"]
				boss_cap23["facing"] = Vector2(char_pos.x - b_xz23.x, char_pos.z - b_xz23.y).normalized()
		var h_c := cos(cam_pitch) * cam_dist_smooth
		var v_c := sin(cam_pitch) * cam_dist_smooth
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
		cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		_ping_boss_spawns(true)
		if missions:
			var wp_xz23: Vector2 = city.find_clear_ground(Vector2(char_pos.x - 16.0, char_pos.z - 22.0), 0.0, 8.0)
			var wp_fy23: float = city.get_floor_height(wp_xz23.x, wp_xz23.y, char_pos.y)
			missions.toggle_or_set_waypoint(Vector3(wp_xz23.x, wp_fy23, wp_xz23.y), false)
		var mc23 := missions.minimap_widget as MissionSystem.MinimapCanvas if (missions and missions.minimap_widget) else null
		for _w2 in 24:
			await get_tree().process_frame
			if mc23 and mc23.radar_pings.size() >= 2 and float(mc23.radar_pings[0]["t"]) >= 0.34:
				break
	elif pose_env == "sprint24_minimap_hover_ripple":
		if pause_menu and lang_env == "":
			pause_menu.set_language("en")
		cam_mode = 0
		cam_zoom = 0.82
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = -0.22; cam_yaw_smooth = -0.22; cam_pitch = 0.44
		lv = 3; exp_cur = 158; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 122.0; ck = 112.0; ramen_cd = 0.0; score = 5120; combo_hits = 14; parry_streak = 2; parry_streak_t = 3.2
		best_score = 5120; best_rank = "S"; best_streak = 4; best_combo = 14; best_wave = 3
		skill_cds["kunai"] = get_kunai_cooldown()
		if city:
			var p_xz := city.find_clear_ground(Vector2(city.ramen_pos.x - 82.0, city.ramen_pos.z - 42.0), 0.0, 12.0)
			var p_fy := city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			hero.position = char_pos
			facing_dir = Vector2(0.28, -0.96).normalized()
		if missions:
			missions.player_xz = Vector2(char_pos.x, char_pos.z)
			missions.set_minimap_zoom(210.0)
			missions.clear_waypoint()
		var h_c := cos(cam_pitch) * cam_dist_smooth
		var v_c := sin(cam_pitch) * cam_dist_smooth
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
		cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		var mc24 := missions.minimap_widget as MissionSystem.MinimapCanvas if (missions and missions.minimap_widget) else null
		if mc24:
			mc24.clear_radar_pings()
			var defeat_pos := char_pos + Vector3(-42.0, 0.0, 32.0)
			if enemies:
				var b_list24: Array = enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
				if not b_list24.is_empty():
					var boss_cap24: Dictionary = b_list24[0]
					boss_cap24["hp"] = 1.0
					var b_xz24: Vector2 = city.find_clear_ground(Vector2(char_pos.x - 42.0, char_pos.z + 32.0), 0.0, 8.0)
					var b_fy24: float = city.get_floor_height(b_xz24.x, b_xz24.y, char_pos.y)
					boss_cap24["pos"] = Vector3(b_xz24.x, b_fy24, b_xz24.y)
					boss_cap24["node"].position = boss_cap24["pos"]
					defeat_pos = boss_cap24["pos"]
					enemies._damage_enemy(boss_cap24, 50.0, Vector2(0, 1), 0.0, false, 0.0)
				else:
					missions.trigger_radar_ping(defeat_pos, Color(1.0, 0.85, 0.25), 1.4)
			else:
				missions.trigger_radar_ping(defeat_pos, Color(1.0, 0.85, 0.25), 1.4)
			var mm24 := InputEventMouseMotion.new()
			var hover_pt24 := Vector2(142.0, 52.0)
			var win_pt24: Vector2 = get_viewport().get_final_transform() * (mc24.get_global_rect().position + hover_pt24)
			mm24.position = win_pt24
			mm24.global_position = win_pt24
			get_viewport().push_input(mm24)
		for _w2 in 24:
			await get_tree().process_frame
			if mc24 and not mc24.radar_pings.is_empty() and float(mc24.radar_pings[0]["t"]) >= 0.36 and mc24.hover_active:
				break
	elif pose_env == "sprint25_minimap_snap":
		if pause_menu and lang_env == "":
			pause_menu.set_language("en")
		cam_mode = 0
		cam_zoom = 0.82
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = -0.22; cam_yaw_smooth = -0.22; cam_pitch = 0.44
		lv = 3; exp_cur = 158; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 122.0; ck = 112.0; ramen_cd = 0.0; score = 5340; combo_hits = 16; parry_streak = 2; parry_streak_t = 3.2
		best_score = 5340; best_rank = "S"; best_streak = 4; best_combo = 16; best_wave = 3
		skill_cds["kunai"] = get_kunai_cooldown()
		if city:
			var p_xz := city.find_clear_ground(Vector2(city.ramen_pos.x - 86.0, city.ramen_pos.z + 52.0), 0.0, 12.0)
			var p_fy := city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			hero.position = char_pos
			facing_dir = Vector2(0.85, -0.52).normalized()
		if missions:
			missions.player_xz = Vector2(char_pos.x, char_pos.z)
			missions.set_minimap_zoom(210.0)
			missions.clear_waypoint()
		var h_c := cos(cam_pitch) * cam_dist_smooth
		var v_c := sin(cam_pitch) * cam_dist_smooth
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
		cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		var mc25 := missions.minimap_widget as MissionSystem.MinimapCanvas if (missions and missions.minimap_widget) else null
		if mc25 and city:
			mc25.clear_radar_pings()
			var r_proj25 := mc25.world_to_minimap(Vector2(city.ramen_pos.x, city.ramen_pos.z))
			var r_pt25: Vector2 = r_proj25["pos"] if bool(r_proj25["inside"]) else r_proj25["clamped"]
			var mm25 := InputEventMouseMotion.new()
			var win_pt25: Vector2 = get_viewport().get_final_transform() * (mc25.get_global_rect().position + r_pt25 + Vector2(4.0, -3.5))
			mm25.position = win_pt25
			mm25.global_position = win_pt25
			get_viewport().push_input(mm25)
		for _w2 in 24:
			await get_tree().process_frame
			if mc25 and mc25.hover_active and bool(mc25.get_hover_info()["snap_active"]):
				break
	elif pose_env == "sprint26_roof_snap_hint":
		if pause_menu and lang_env == "":
			pause_menu.set_language("en")
		cam_mode = 0
		cam_zoom = 0.84
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = -0.35; cam_yaw_smooth = -0.35; cam_pitch = 0.42
		lv = 3; exp_cur = 158; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 124.0; ck = 116.0; ramen_cd = 0.0; score = 5820; combo_hits = 18; parry_streak = 2; parry_streak_t = 3.2
		best_score = 5820; best_rank = "S"; best_streak = 4; best_combo = 18; best_wave = 3
		skill_cds["kunai"] = get_kunai_cooldown()
		var roof_scroll26 := Vector3.ZERO
		if missions:
			for sc26 in missions.scrolls:
				if not bool(sc26.get("done", false)) and (bool(sc26.get("rooftop", false)) or (sc26["pos"] as Vector3).y >= 3.5):
					roof_scroll26 = sc26["pos"]
					break
		if city:
			var base26 := Vector2(roof_scroll26.x - 52.0, roof_scroll26.z + 36.0) if roof_scroll26 != Vector3.ZERO else city.spawn_xz
			var p_xz26 := city.find_clear_ground(base26, 0.0, 14.0)
			var p_fy26 := city.get_floor_height(p_xz26.x, p_xz26.y, 0.25)
			char_pos = Vector3(p_xz26.x, p_fy26, p_xz26.y)
			hero.position = char_pos
			if roof_scroll26 != Vector3.ZERO:
				var to_s := Vector2(roof_scroll26.x - char_pos.x, roof_scroll26.z - char_pos.z)
				if to_s.length_squared() > 0.01:
					facing_dir = to_s.normalized()
					hero.rotation.y = atan2(-facing_dir.x, -facing_dir.y)
		if missions:
			missions.player_xz = Vector2(char_pos.x, char_pos.z)
			missions.set_minimap_zoom(210.0)
			missions.clear_waypoint()
		var h_c := cos(cam_pitch) * cam_dist_smooth
		var v_c := sin(cam_pitch) * cam_dist_smooth
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
		cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		var mc26 := missions.minimap_widget as MissionSystem.MinimapCanvas if (missions and missions.minimap_widget) else null
		if mc26 and roof_scroll26 != Vector3.ZERO:
			mc26.clear_radar_pings()
			var s_proj26 := mc26.world_to_minimap(Vector2(roof_scroll26.x, roof_scroll26.z))
			var s_pt26: Vector2 = s_proj26["pos"] if bool(s_proj26["inside"]) else s_proj26["clamped"]
			var mm26 := InputEventMouseMotion.new()
			var win_pt26: Vector2 = get_viewport().get_final_transform() * (mc26.get_global_rect().position + s_pt26 + Vector2(5.0, -4.0))
			mm26.position = win_pt26
			mm26.global_position = win_pt26
			get_viewport().push_input(mm26)
		for _w2 in 24:
			await get_tree().process_frame
			if mc26 and mc26.hover_active and bool(mc26.get_hover_info()["snap_active"]) and bool(mc26.get_hover_info()["is_roof"]):
				break
	elif pose_env == "sprint27_card_hover_ping":
		if pause_menu and lang_env == "":
			pause_menu.set_language("en")
		cam_mode = 0
		cam_zoom = 0.84
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = -0.35; cam_yaw_smooth = -0.35; cam_pitch = 0.42
		lv = 3; exp_cur = 158; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 48.0; ck = 112.0; ramen_cd = 0.0; score = 6140; combo_hits = 14; parry_streak = 2; parry_streak_t = 3.0
		best_score = 6140; best_rank = "S"; best_streak = 4; best_combo = 18; best_wave = 3
		skill_cds["kunai"] = get_kunai_cooldown()
		if city:
			var r27 := city.ramen_pos
			var base27 := Vector2(r27.x - 58.0, r27.z + 42.0) if r27 != Vector3.ZERO else city.spawn_xz
			var p_xz27 := city.find_clear_ground(base27, 0.0, 14.0)
			var p_fy27 := city.get_floor_height(p_xz27.x, p_xz27.y, 0.25)
			char_pos = Vector3(p_xz27.x, p_fy27, p_xz27.y)
			hero.position = char_pos
			if r27 != Vector3.ZERO:
				var to_r := Vector2(r27.x - char_pos.x, r27.z - char_pos.z)
				if to_r.length_squared() > 0.01:
					facing_dir = to_r.normalized()
					hero.rotation.y = atan2(-facing_dir.x, -facing_dir.y)
		if missions:
			missions.player_xz = Vector2(char_pos.x, char_pos.z)
			missions.set_minimap_zoom(210.0)
			missions.clear_waypoint()
			missions.set_low_hp_aid(true)
			missions.ping_ichiraku_ramen()
		var h_c := cos(cam_pitch) * cam_dist_smooth
		var v_c := sin(cam_pitch) * cam_dist_smooth
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
		cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		if missions and is_instance_valid(missions.mission_card):
			var cr27: Rect2 = missions.mission_card.get_global_rect()
			var mm27 := InputEventMouseMotion.new()
			var win_pt27: Vector2 = get_viewport().get_final_transform() * (cr27.position + cr27.size * 0.5)
			mm27.position = win_pt27
			mm27.global_position = win_pt27
			get_viewport().push_input(mm27)
		for _w2 in 16:
			await get_tree().process_frame
			if missions and missions.card_hovered:
				break
	elif pose_env == "sprint28_elevation_drone_jump" or pose_env == "sprint29_tracker_alt_jump":
		if pause_menu and lang_env == "":
			pause_menu.set_language("en")
		lv = 3; exp_cur = 158; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 118.0; ck = 114.0; ramen_cd = 0.0; score = 6850; combo_hits = 12; parry_streak = 2; parry_streak_t = 3.0
		best_score = 6850; best_rank = "S"; best_streak = 4; best_combo = 18; best_wave = 3
		skill_cds["kunai"] = get_kunai_cooldown()
		var roof_wp := Vector3(0.0, 12.0, 0.0)
		if missions:
			var best_roof_y := -1.0
			for sc in missions.scrolls:
				var sp: Vector3 = sc.get("pos", Vector3.ZERO)
				if sp.y > best_roof_y:
					best_roof_y = sp.y
					roof_wp = sp
			if best_roof_y < 3.5 and city:
				var p_xz28 := city.find_clear_ground(city.spawn_xz, 0.0, 16.0)
				roof_wp = Vector3(p_xz28.x + 64.0, 14.0, p_xz28.y - 48.0)
			if city:
				var p_xz28 := city.find_clear_ground(Vector2(roof_wp.x - 78.0, roof_wp.z + 52.0), 0.0, 14.0)
				var p_fy28 := city.get_floor_height(p_xz28.x, p_xz28.y, 0.25)
				char_pos = Vector3(p_xz28.x, p_fy28, p_xz28.y)
				hero.position = char_pos
			missions.player_xz = Vector2(char_pos.x, char_pos.z)
			missions.player_y = char_pos.y
			missions.set_minimap_zoom(210.0)
			missions.set_waypoint(roof_wp)
			if pose_env == "sprint29_tracker_alt_jump":
				for sc29 in missions.scrolls:
					if sc29.get("pos", Vector3.ZERO).distance_to(roof_wp) > 1.0:
						sc29["done"] = true
				for lm29 in missions.landmark_goals:
					lm29["done"] = true
				missions.drone_jump_requested.emit()
				missions.set_card_hovered(true)
			else:
				jump_drone_to_waypoint()
		cam_yaw = -0.45; cam_yaw_smooth = -0.45; cam_pitch = 0.48; drone_dist = 46.0
		clamp_drone_view()
		var h_c := cos(cam_pitch) * drone_dist
		var v_c := sin(cam_pitch) * drone_dist
		cam.position = drone_target + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
		cam_look_pos = drone_target + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		for _w in 12:
			await get_tree().process_frame
	elif pose_env == "sprint30_minimap_elev_clear":
		if pause_menu and lang_env == "":
			pause_menu.set_language("en")
		cam_mode = 0
		cam_zoom = 0.84
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = -0.35; cam_yaw_smooth = -0.35; cam_pitch = 0.42
		lv = 3; exp_cur = 158; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 118.0; ck = 114.0; ramen_cd = 0.0; score = 6850; combo_hits = 12; parry_streak = 2; parry_streak_t = 3.0
		best_score = 6850; best_rank = "S"; best_streak = 4; best_combo = 18; best_wave = 3
		skill_cds["kunai"] = get_kunai_cooldown()
		var roof_wp30 := Vector3(0.0, 12.0, 0.0)
		if missions:
			var best_roof_y30 := -1.0
			for sc in missions.scrolls:
				var sp: Vector3 = sc.get("pos", Vector3.ZERO)
				if sp.y > best_roof_y30:
					best_roof_y30 = sp.y
					roof_wp30 = sp
			if best_roof_y30 < 3.5 and city:
				var p_xz30 := city.find_clear_ground(city.spawn_xz, 0.0, 16.0)
				roof_wp30 = Vector3(p_xz30.x + 64.0, 14.0, p_xz30.y - 48.0)
			if city:
				var p_xz30 := city.find_clear_ground(Vector2(roof_wp30.x - 78.0, roof_wp30.z + 52.0), 0.0, 14.0)
				var p_fy30 := city.get_floor_height(p_xz30.x, p_xz30.y, 0.25)
				char_pos = Vector3(p_xz30.x, p_fy30, p_xz30.y)
				hero.position = char_pos
			missions.player_xz = Vector2(char_pos.x, char_pos.z)
			missions.player_y = char_pos.y
			missions.set_minimap_zoom(210.0)
			missions.set_waypoint(roof_wp30)
			missions.set_card_hovered(true)
		var h_c := cos(cam_pitch) * cam_dist_smooth
		var v_c := sin(cam_pitch) * cam_dist_smooth
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
		cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		for _w in 12:
			await get_tree().process_frame
	elif pose_env == "sprint31_radar_obj_elev":
		if pause_menu and lang_env == "":
			pause_menu.set_language("en")
		cam_mode = 0
		cam_zoom = 0.84
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = -0.35; cam_yaw_smooth = -0.35; cam_pitch = 0.42
		lv = 3; exp_cur = 164; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 118.0; ck = 114.0; ramen_cd = 0.0; score = 7120; combo_hits = 14; parry_streak = 2; parry_streak_t = 3.0
		best_score = 7120; best_rank = "S"; best_streak = 4; best_combo = 18; best_wave = 3
		skill_cds["kunai"] = get_kunai_cooldown()
		var roof_sc31 := Vector3(0.0, 12.0, 0.0)
		if missions:
			var best_sy31 := -1.0
			for sc in missions.scrolls:
				var sp: Vector3 = sc.get("pos", Vector3.ZERO)
				if not bool(sc.get("done", false)) and sp.y > best_sy31:
					best_sy31 = sp.y
					roof_sc31 = sp
			if best_sy31 < 3.5:
				roof_sc31 = Vector3(65.0, 14.0, -45.0)
				if not missions.scrolls.is_empty():
					missions.scrolls[0]["pos"] = roof_sc31
					missions.scrolls[0]["done"] = false
			if city:
				var p_xz31 := city.find_clear_ground(Vector2(roof_sc31.x - 75.0, roof_sc31.z + 55.0), 0.0, 14.0)
				var p_fy31 := city.get_floor_height(p_xz31.x, p_xz31.y, 0.25)
				char_pos = Vector3(p_xz31.x, p_fy31, p_xz31.y)
				hero.position = char_pos
			if enemies:
				for e in enemies.enemies:
					if bool(e.get("is_boss", false)) and not bool(e.get("dead", false)):
						var b_pos31 := Vector3(char_pos.x + 70.0, char_pos.y + 12.0, char_pos.z - 55.0)
						e["pos"] = b_pos31
						if is_instance_valid(e.get("root")):
							e["root"].position = b_pos31
						break
			missions.set_minimap_zoom(210.0)
			missions.set_waypoint(Vector3(char_pos.x - 65.0, char_pos.y + 14.0, char_pos.z - 50.0))
			missions.set_card_hovered(true)
			missions.update_missions(0.016, char_pos, Vector2(0, -1), enemies.get_minimap_markers() if enemies else [])
		var h_c := cos(cam_pitch) * cam_dist_smooth
		var v_c := sin(cam_pitch) * cam_dist_smooth
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
		cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		for _w in 12:
			await get_tree().process_frame
	elif pose_env == "sprint32_minimap_mmb_lm":
		if pause_menu and lang_env == "":
			pause_menu.set_language("en")
		cam_mode = 0
		cam_zoom = 0.84
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = -0.35; cam_yaw_smooth = -0.35; cam_pitch = 0.42
		lv = 3; exp_cur = 166; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 122.0; ck = 116.0; ramen_cd = 0.0; score = 7450; combo_hits = 15; parry_streak = 2; parry_streak_t = 3.0
		best_score = 7450; best_rank = "S"; best_streak = 4; best_combo = 18; best_wave = 3
		skill_cds["kunai"] = get_kunai_cooldown()
		var roof_lm32 := Vector3(55.0, 14.0, -45.0)
		if missions and not missions.landmark_goals.is_empty():
			var found_lm32 := false
			for lm32 in missions.landmark_goals:
				var lp32: Vector3 = lm32.get("pos", Vector3.ZERO)
				if not bool(lm32.get("done", false)) and lp32.y >= 3.5:
					roof_lm32 = lp32
					found_lm32 = true
					break
			if not found_lm32:
				missions.landmark_goals[0]["done"] = false
				var bpos32: Vector3 = missions.landmark_goals[0].get("pos", Vector3(55.0, 0.3, -45.0))
				roof_lm32 = Vector3(bpos32.x, 14.0, bpos32.z)
				missions.landmark_goals[0]["pos"] = roof_lm32
		if city:
			var p_xz32 := city.find_clear_ground(Vector2(roof_lm32.x - 52.0, roof_lm32.z + 36.0), 0.0, 14.0)
			var p_fy32 := city.get_floor_height(p_xz32.x, p_xz32.y, 0.25)
			char_pos = Vector3(p_xz32.x, p_fy32, p_xz32.y)
			hero.position = char_pos
		if missions:
			missions.set_minimap_zoom(210.0)
			missions.clear_waypoint()
			missions.update_missions(0.016, char_pos, Vector2(0, -1), enemies.get_minimap_markers() if enemies else [])
		var h_c := cos(cam_pitch) * cam_dist_smooth
		var v_c := sin(cam_pitch) * cam_dist_smooth
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
		cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		var mc32 := missions.minimap_widget as MissionSystem.MinimapCanvas if (missions and missions.minimap_widget) else null
		if mc32:
			mc32.clear_radar_pings()
			var lm_proj32 := mc32.world_to_minimap(Vector2(roof_lm32.x, roof_lm32.z))
			var lm_pt32: Vector2 = lm_proj32["pos"] if bool(lm_proj32["inside"]) else lm_proj32["clamped"]
			var mm32 := InputEventMouseMotion.new()
			var win_pt32: Vector2 = get_viewport().get_final_transform() * (mc32.get_global_rect().position + lm_pt32 + Vector2(5.0, -4.0))
			mm32.position = win_pt32
			mm32.global_position = win_pt32
			get_viewport().push_input(mm32)
		for _w2 in 16:
			await get_tree().process_frame
			if mc32 and mc32.hover_active:
				break
	elif pose_env == "sprint33_zoom_badge_lmb":
		if pause_menu and lang_env == "":
			pause_menu.set_language("en")
		cam_mode = 0
		cam_zoom = 0.84
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = -0.35; cam_yaw_smooth = -0.35; cam_pitch = 0.42
		lv = 3; exp_cur = 166; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 122.0; ck = 116.0; ramen_cd = 0.0; score = 7850; combo_hits = 16; parry_streak = 2; parry_streak_t = 3.0
		best_score = 7850; best_rank = "S"; best_streak = 4; best_combo = 18; best_wave = 3
		skill_cds["kunai"] = get_kunai_cooldown()
		if city:
			var p_xz33 := city.find_clear_ground(Vector2(20.0, -20.0), 0.0, 14.0)
			var p_fy33 := city.get_floor_height(p_xz33.x, p_xz33.y, 0.25)
			char_pos = Vector3(p_xz33.x, p_fy33, p_xz33.y)
			hero.position = char_pos
		if missions:
			missions.set_minimap_zoom(420.0)
			missions.clear_waypoint()
			missions.update_missions(0.016, char_pos, Vector2(0, -1), enemies.get_minimap_markers() if enemies else [])
		var h_c := cos(cam_pitch) * cam_dist_smooth
		var v_c := sin(cam_pitch) * cam_dist_smooth
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
		cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		var mc33 := missions.minimap_widget as MissionSystem.MinimapCanvas if (missions and missions.minimap_widget) else null
		if mc33:
			mc33.clear_radar_pings()
			var badge_center33 := MissionSystem.MinimapCanvas.ZOOM_BADGE_RECT.get_center()
			var mm33 := InputEventMouseMotion.new()
			var win_pt33: Vector2 = get_viewport().get_final_transform() * (mc33.get_global_rect().position + badge_center33)
			mm33.position = win_pt33
			mm33.global_position = win_pt33
			get_viewport().push_input(mm33)
		for _w2 in 16:
			await get_tree().process_frame
			if mc33 and mc33.zoom_badge_hovered:
				break
	elif pose_env == "sprint34_minimap_wheel":
		if pause_menu and lang_env == "":
			pause_menu.set_language("en")
		cam_mode = 0
		cam_zoom = 0.84
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = -0.35; cam_yaw_smooth = -0.35; cam_pitch = 0.42
		lv = 3; exp_cur = 166; exp_next = 182; max_hp = 130.0; max_ck = 130.0
		hp = 122.0; ck = 116.0; ramen_cd = 0.0; score = 7850; combo_hits = 16; parry_streak = 2; parry_streak_t = 3.0
		best_score = 7850; best_rank = "S"; best_streak = 4; best_combo = 18; best_wave = 3
		skill_cds["kunai"] = get_kunai_cooldown()
		if city:
			var p_xz34 := city.find_clear_ground(Vector2(20.0, -20.0), 0.0, 14.0)
			var p_fy34 := city.get_floor_height(p_xz34.x, p_xz34.y, 0.25)
			char_pos = Vector3(p_xz34.x, p_fy34, p_xz34.y)
			hero.position = char_pos
		if missions:
			missions.set_minimap_zoom(210.0, false)
			missions.clear_waypoint()
			missions.update_missions(0.016, char_pos, Vector2(0, -1), enemies.get_minimap_markers() if enemies else [])
		var h_c := cos(cam_pitch) * cam_dist_smooth
		var v_c := sin(cam_pitch) * cam_dist_smooth
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
		cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		var mc34 := missions.minimap_widget as MissionSystem.MinimapCanvas if (missions and missions.minimap_widget) else null
		if mc34:
			mc34.clear_radar_pings()
			var wheel_pt34: Vector2 = get_viewport().get_final_transform() * (mc34.get_global_rect().position + mc34.size * 0.5)
			var wb34 := InputEventMouseButton.new()
			wb34.button_index = MOUSE_BUTTON_WHEEL_DOWN
			wb34.pressed = true
			wb34.position = wheel_pt34
			wb34.global_position = wheel_pt34
			get_viewport().push_input(wb34)
			var badge_center34 := MissionSystem.MinimapCanvas.ZOOM_BADGE_RECT.get_center()
			var mm34 := InputEventMouseMotion.new()
			var win_pt34: Vector2 = get_viewport().get_final_transform() * (mc34.get_global_rect().position + badge_center34)
			mm34.position = win_pt34
			mm34.global_position = win_pt34
			get_viewport().push_input(mm34)
		for _w2 in 16:
			await get_tree().process_frame
			if mc34 and mc34.zoom_badge_hovered and is_equal_approx(missions.get_minimap_radius(), 420.0):
				break
	elif pose_env == "sprint35_legend_filter":
		cam_mode = 0
		cam_yaw = 0.0
		cam_yaw_smooth = 0.0
		cam_pitch = 0.42
		cam_dist_smooth = 18.0
		if city and hero:
			var target_xz := Vector2(20.0, -20.0)
			if missions and not missions.scrolls.is_empty():
				var sp: Vector3 = missions.scrolls[0]["pos"]
				target_xz = Vector2(sp.x - 45.0, sp.z + 45.0)
			var p_xz35 := city.find_clear_ground(target_xz, 0.0, 18.0)
			var p_fy35 := city.get_floor_height(p_xz35.x, p_xz35.y, 0.25)
			char_pos = Vector3(p_xz35.x, p_fy35, p_xz35.y)
			hero.position = char_pos
		if missions:
			missions.set_minimap_zoom(210.0, false)
			missions.clear_waypoint()
			missions.reset_radar_filter()
			missions.update_missions(0.016, char_pos, Vector2(0, -1), enemies.get_minimap_markers() if enemies else [])
		var h_c := cos(cam_pitch) * cam_dist_smooth
		var v_c := sin(cam_pitch) * cam_dist_smooth
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c, v_c, cos(cam_yaw) * h_c)
		cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		if missions:
			missions.set_radar_filter("scroll", true)
			if missions.minimap_widget:
				(missions.minimap_widget as MissionSystem.MinimapCanvas).clear_radar_pings()
		for _w2 in 12:
			await get_tree().process_frame
	elif pose_env == "sprint36_filter_nearest":
		cam_mode = 0
		cam_pitch = 0.42
		cam_dist_smooth = 18.0
		if city and hero:
			var p_xz36 := city.find_clear_ground(Vector2(20.0, -20.0), 0.0, 18.0)
			var p_fy36 := city.get_floor_height(p_xz36.x, p_xz36.y, 0.25)
			char_pos = Vector3(p_xz36.x, p_fy36, p_xz36.y)
			hero.position = char_pos
		if missions:
			missions.set_minimap_zoom(420.0, false)
			missions.clear_waypoint()
			missions.set_compass_obj(true)
			missions.player_xz = Vector2(char_pos.x, char_pos.z)
			missions.player_y = char_pos.y
			missions.set_radar_filter("boss", false)
			var obj36 := missions.get_nearest_objective()
			if not obj36.is_empty():
				var op36: Vector3 = obj36["pos"]
				var to_obj36 := Vector2(op36.x - char_pos.x, op36.z - char_pos.z)
				if to_obj36.length_squared() > 0.1:
					var away_yaw36 := atan2(to_obj36.x, to_obj36.y) - 0.55
					cam_yaw = away_yaw36
					cam_yaw_smooth = away_yaw36
					facing_dir = Vector2(-sin(away_yaw36), -cos(away_yaw36)).normalized()
			missions.update_missions(0.016, char_pos, facing_dir, enemies.get_minimap_markers() if enemies else [])
		var h_c36 := cos(cam_pitch) * cam_dist_smooth
		var v_c36 := sin(cam_pitch) * cam_dist_smooth
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c36, v_c36, cos(cam_yaw) * h_c36)
		cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		if missions:
			missions.set_radar_filter("all", false)
			missions.set_radar_filter("boss", true)
			if missions.minimap_widget:
				(missions.minimap_widget as MissionSystem.MinimapCanvas).clear_radar_pings()
		for _w2 in 12:
			await get_tree().process_frame
	elif pose_env == "sprint37_legend_auto_reset":
		if pause_menu:
			pause_menu.set_language("en")
		cam_mode = 0
		cam_pitch = 0.42
		cam_dist_smooth = 18.0
		if city and hero:
			var p_xz37 := city.find_clear_ground(Vector2(20.0, -20.0), 0.0, 18.0)
			var p_fy37 := city.get_floor_height(p_xz37.x, p_xz37.y, 0.25)
			char_pos = Vector3(p_xz37.x, p_fy37, p_xz37.y)
			hero.position = char_pos
		if missions:
			missions.set_minimap_zoom(420.0, false)
			missions.clear_waypoint()
			missions.set_compass_obj(true)
			missions.player_xz = Vector2(char_pos.x, char_pos.z)
			missions.player_y = char_pos.y
			missions.set_radar_filter("boss", false)
			var obj37 := missions.get_nearest_objective()
			if not obj37.is_empty():
				var op37: Vector3 = obj37["pos"]
				var to_obj37 := Vector2(op37.x - char_pos.x, op37.z - char_pos.z)
				if to_obj37.length_squared() > 0.1:
					var away_yaw37 := atan2(to_obj37.x, to_obj37.y) - 0.55
					cam_yaw = away_yaw37
					cam_yaw_smooth = away_yaw37
					facing_dir = Vector2(-sin(away_yaw37), -cos(away_yaw37)).normalized()
			missions.update_missions(0.016, char_pos, facing_dir, enemies.get_minimap_markers() if enemies else [])
		var h_c37 := cos(cam_pitch) * cam_dist_smooth
		var v_c37 := sin(cam_pitch) * cam_dist_smooth
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c37, v_c37, cos(cam_yaw) * h_c37)
		cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		if missions:
			missions.set_radar_filter("all", false)
			missions.set_radar_filter("boss", true)
			missions.set_legend_hovered(true)
			if missions.minimap_widget:
				(missions.minimap_widget as MissionSystem.MinimapCanvas).clear_radar_pings()
		for _w2 in 12:
			await get_tree().process_frame
	elif pose_env == "sprint38_combo_milestone":
		if pause_menu:
			pause_menu.set_language("en")
		cam_mode = 0
		cam_pitch = 0.36
		cam_zoom = 0.62
		cam_dist_smooth = 24.0 * cam_zoom
		hp = 92.0; ck = 82.0; score = 1240; combo_hits = 9; combo_decay_t = 3.5; max_combo = 9
		best_score = 8120; best_rank = "S"; best_streak = 4; best_combo = 18; best_wave = 3
		cam_yaw = -0.35
		cam_yaw_smooth = -0.35
		facing_dir = Vector2(sin(cam_yaw), cos(cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(cam_yaw), -cos(cam_yaw)).normalized()
		var h_c38 := cos(cam_pitch) * cam_dist_smooth
		var v_c38 := sin(cam_pitch) * cam_dist_smooth
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c38, v_c38, cos(cam_yaw) * h_c38)
		cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		for _w in 12:
			await get_tree().process_frame
		if hero:
			hero.trigger_action("Attack3")
		_on_hit_landed(char_pos + Vector3(facing_dir.x * 2.2, 0.9, facing_dir.y * 2.2), 28.0, true)
		for _w2 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint39_combo_decay_bar":
		if pause_menu:
			pause_menu.set_language("en")
		cam_mode = 0
		cam_pitch = 0.34
		cam_zoom = 0.62
		cam_dist_smooth = 24.0 * cam_zoom
		hp = 112.0; ck = 96.0; score = 2480; combo_hits = 12; combo_decay_t = 0.90; max_combo = 12
		parry_streak = 2; parry_streak_t = 3.2; ramen_buff_t = 8.4
		best_score = 8120; best_rank = "S"; best_streak = 4; best_combo = 18; best_wave = 3
		cam_yaw = -0.35
		cam_yaw_smooth = -0.35
		facing_dir = Vector2(sin(cam_yaw), cos(cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(cam_yaw), -cos(cam_yaw)).normalized()
		var h_c39 := cos(cam_pitch) * cam_dist_smooth
		var v_c39 := sin(cam_pitch) * cam_dist_smooth
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c39, v_c39, cos(cam_yaw) * h_c39)
		cam_look_pos = char_pos + Vector3(0.0, 1.2, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		for _w in 12:
			await get_tree().process_frame
		combo_decay_t = 0.90
		for _w2 in 2:
			await get_tree().process_frame
	elif pose_env == "sprint43_photo_hud_toggle":
		if pause_menu:
			pause_menu.set_language("en")
		cam_mode = 0
		cam_pitch = 0.42
		cam_zoom = 0.54
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = 0.35
		cam_yaw_smooth = 0.35
		facing_dir = Vector2(sin(cam_yaw), cos(cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(cam_yaw), -cos(cam_yaw)).normalized()
		for _w in 12:
			await get_tree().process_frame
		toggle_hud()
		for _w2 in 8:
			await get_tree().process_frame
	elif pose_env == "sprint44_f12_screenshot":
		if pause_menu:
			pause_menu.set_language("en")
		cam_mode = 0
		cam_pitch = 0.42
		cam_zoom = 0.54
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = 0.35
		cam_yaw_smooth = 0.35
		facing_dir = Vector2(sin(cam_yaw), cos(cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(cam_yaw), -cos(cam_yaw)).normalized()
		for _w in 12:
			await get_tree().process_frame
		set_hud_visible(false)
		var tmp_shot := take_user_screenshot()
		var abs_tmp := ProjectSettings.globalize_path(tmp_shot)
		if FileAccess.file_exists(tmp_shot):
			DirAccess.remove_absolute(abs_tmp)
		for _w2 in 6:
			await get_tree().process_frame
	elif pose_env == "sprint45_photo_zoom_flash":
		if pause_menu:
			pause_menu.set_language("en")
		cam_mode = 0
		set_hud_visible(false)
		cam_pitch = 0.30
		cam_zoom = PHOTO_ZOOM_MIN
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = 0.32
		cam_yaw_smooth = 0.32
		facing_dir = Vector2(sin(cam_yaw), cos(cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(cam_yaw), -cos(cam_yaw)).normalized()
		for _w in 12:
			await get_tree().process_frame
		var tmp_shot := take_user_screenshot()
		var abs_tmp := ProjectSettings.globalize_path(tmp_shot)
		if FileAccess.file_exists(tmp_shot):
			DirAccess.remove_absolute(abs_tmp)
		for _w2 in 2:
			await get_tree().process_frame
	elif pose_env == "sprint46_photo_freeze":
		if pause_menu:
			pause_menu.set_language("en")
		cam_mode = 0
		cam_pitch = 0.28
		cam_zoom = PHOTO_ZOOM_MIN
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = 0.36
		cam_yaw_smooth = 0.36
		facing_dir = Vector2(sin(cam_yaw), cos(cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(cam_yaw), -cos(cam_yaw)).normalized()
		var h_c46 := cos(cam_pitch) * cam_dist_smooth
		var v_c46 := sin(cam_pitch) * cam_dist_smooth
		cam.near = 0.25
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c46, v_c46, cos(cam_yaw) * h_c46)
		cam_look_pos = char_pos + Vector3(0.0, 1.05, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		if hero:
			hero.set_rasengan_visible(true)
			hero.trigger_action("Rasengan")
			hero.update_hero(0.05, facing_dir, 0.85, true)
		if vfx:
			vfx.spawn_shockwave(char_pos + Vector3(0.0, 0.8, 0.0), Color(0.28, 0.85, 1.0), 2.8, 0.85)
		for _w in 8:
			await get_tree().process_frame
		set_hud_visible(false)
		set_photo_frozen(true, true)
		for _w2 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint47_photo_roll":
		if pause_menu:
			pause_menu.set_language("en")
		cam_mode = 0
		cam_pitch = 0.26
		cam_zoom = PHOTO_ZOOM_MIN
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = 0.36
		cam_yaw_smooth = 0.36
		cam_roll_deg = 16.0
		facing_dir = Vector2(sin(cam_yaw), cos(cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(cam_yaw), -cos(cam_yaw)).normalized()
		var h_c47 := cos(cam_pitch) * cam_dist_smooth
		var v_c47 := sin(cam_pitch) * cam_dist_smooth
		cam.near = 0.25
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c47, v_c47, cos(cam_yaw) * h_c47)
		cam_look_pos = char_pos + Vector3(0.0, 1.05, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		cam.rotate_object_local(Vector3.FORWARD, deg_to_rad(cam_roll_deg))
		if hero:
			hero.set_rasengan_visible(true)
			hero.trigger_action("Rasengan")
			hero.update_hero(0.05, facing_dir, 0.85, true)
		if vfx:
			vfx.spawn_shockwave(char_pos + Vector3(0.0, 0.8, 0.0), Color(0.28, 0.85, 1.0), 2.8, 0.85)
		for _w in 8:
			await get_tree().process_frame
		set_hud_visible(false)
		set_photo_frozen(true, false)
		for _w2 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint48_photo_fov":
		if pause_menu:
			pause_menu.set_language("en")
		cam_mode = 0
		cam_pitch = 0.24
		cam_zoom = PHOTO_ZOOM_MIN
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = 0.34
		cam_yaw_smooth = 0.34
		cam_roll_deg = 0.0
		cam_fov_deg = 38.0
		cam.fov = cam_fov_deg
		facing_dir = Vector2(sin(cam_yaw), cos(cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(cam_yaw), -cos(cam_yaw)).normalized()
		var h_c48 := cos(cam_pitch) * cam_dist_smooth
		var v_c48 := sin(cam_pitch) * cam_dist_smooth
		cam.near = 0.25
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c48, v_c48, cos(cam_yaw) * h_c48)
		cam_look_pos = char_pos + Vector3(0.0, 1.05, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		if hero:
			hero.set_rasengan_visible(true)
			hero.trigger_action("Rasengan")
			hero.update_hero(0.05, facing_dir, 0.85, true)
		if vfx:
			vfx.spawn_shockwave(char_pos + Vector3(0.0, 0.8, 0.0), Color(0.28, 0.85, 1.0), 2.8, 0.85)
		for _w in 8:
			await get_tree().process_frame
		set_hud_visible(false)
		set_photo_frozen(true, false)
		for _w2 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint49_photo_grid":
		if pause_menu:
			pause_menu.set_language("en")
		cam_mode = 0
		cam_pitch = 0.24
		cam_zoom = PHOTO_ZOOM_MIN
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = 0.34
		cam_yaw_smooth = 0.34
		cam_roll_deg = 14.0
		cam_fov_deg = 38.0
		cam.fov = cam_fov_deg
		facing_dir = Vector2(sin(cam_yaw), cos(cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(cam_yaw), -cos(cam_yaw)).normalized()
		var h_c49 := cos(cam_pitch) * cam_dist_smooth
		var v_c49 := sin(cam_pitch) * cam_dist_smooth
		cam.near = 0.25
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c49, v_c49, cos(cam_yaw) * h_c49)
		cam_look_pos = char_pos + Vector3(0.0, 1.05, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		cam.rotate_object_local(Vector3.FORWARD, deg_to_rad(cam_roll_deg))
		if hero:
			hero.set_rasengan_visible(true)
			hero.trigger_action("Rasengan")
			hero.update_hero(0.05, facing_dir, 0.85, true)
		if vfx:
			vfx.spawn_shockwave(char_pos + Vector3(0.0, 0.8, 0.0), Color(0.28, 0.85, 1.0), 2.8, 0.85)
		for _w in 8:
			await get_tree().process_frame
		set_hud_visible(false)
		set_photo_frozen(true, false)
		set_photo_grid(true)
		for _w2 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint50_photo_dof" or pose_env == "sprint51_photo_filter" or pose_env == "sprint52_photo_ev" or pose_env == "sprint53_photo_letterbox" or pose_env == "sprint54_photo_vignette" or pose_env == "sprint55_photo_preset" or pose_env == "sprint56_photo_angles" or pose_env == "sprint57_photo_pose" or pose_env == "sprint58_photo_hero_turn" or pose_env == "sprint59_photo_pan" or pose_env == "sprint60_photo_sun" or pose_env == "sprint61_photo_sun_elev" or pose_env == "sprint62_photo_mood" or pose_env == "sprint63_photo_sky":
		if pause_menu:
			pause_menu.set_language("en")
		cam_mode = 0
		cam_pitch = 0.24
		cam_zoom = PHOTO_ZOOM_MIN
		cam_dist_smooth = 24.0 * cam_zoom
		cam_yaw = 0.34
		cam_yaw_smooth = 0.34
		cam_roll_deg = 0.0
		cam_fov_deg = 38.0
		cam.fov = cam_fov_deg
		facing_dir = Vector2(sin(cam_yaw), cos(cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(cam_yaw), -cos(cam_yaw)).normalized()
		var h_c50 := cos(cam_pitch) * cam_dist_smooth
		var v_c50 := sin(cam_pitch) * cam_dist_smooth
		cam.near = 0.25
		cam.position = char_pos + Vector3(sin(cam_yaw) * h_c50, v_c50, cos(cam_yaw) * h_c50)
		cam_look_pos = char_pos + Vector3(0.0, 1.05, 0.0)
		cam.look_at(cam_look_pos, Vector3.UP)
		if hero:
			hero.set_rasengan_visible(true)
			hero.trigger_action("Rasengan")
			hero.update_hero(0.05, facing_dir, 0.85, true)
		if vfx:
			vfx.spawn_shockwave(char_pos + Vector3(0.0, 0.8, 0.0), Color(0.28, 0.85, 1.0), 2.8, 0.85)
		for _w in 8:
			await get_tree().process_frame
		set_hud_visible(false)
		set_photo_frozen(true, false)
		set_photo_dof(true)
		if pose_env == "sprint51_photo_filter":
			set_photo_filter(3)
		elif pose_env == "sprint52_photo_ev":
			set_photo_filter(1)
			set_photo_ev(2)
		elif pose_env == "sprint53_photo_letterbox":
			set_photo_filter(1)
			set_photo_letterbox(1)
		elif pose_env == "sprint54_photo_vignette":
			set_photo_filter(2)
			set_photo_letterbox(1)
			set_photo_vignette(true)
		elif pose_env == "sprint55_photo_preset":
			set_photo_look(1, false)
		elif pose_env == "sprint56_photo_angles":
			set_photo_look(0, false)
			apply_photo_angle(1, true)
			_update_camera(0.016)
		elif pose_env == "sprint57_photo_pose":
			set_photo_look(0, false)
			apply_photo_angle(1, false)
			_update_camera(0.016)
			set_photo_pose(2, true)
		elif pose_env == "sprint58_photo_hero_turn":
			set_photo_look(1, false)
			apply_photo_angle(0, false)
			_update_camera(0.016)
			set_photo_pose(1, true)
			if hero:
				var yaw_58 := wrapf(cam_yaw + PI - 0.55, -PI, PI)
				hero.rotation.y = yaw_58
				hero.current_yaw = yaw_58
				hero.prev_yaw = yaw_58
				facing_dir = Vector2(-sin(yaw_58), -cos(yaw_58))
		elif pose_env == "sprint59_photo_pan":
			set_photo_look(0, false)
			apply_photo_angle(0, false)
			set_photo_pose(1, true)
			if hero:
				var yaw_59 := wrapf(cam_yaw + PI - 0.45, -PI, PI)
				hero.rotation.y = yaw_59
				hero.current_yaw = yaw_59
				hero.prev_yaw = yaw_59
				facing_dir = Vector2(-sin(yaw_59), -cos(yaw_59))
			cam_pan_offset = Vector2(-0.85, 0.25)
			var pan_59 := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw)) * cam_pan_offset.x + Vector3(0.0, cam_pan_offset.y, 0.0)
			var h_59 := cos(cam_pitch) * cam_dist_smooth
			var v_59 := sin(cam_pitch) * cam_dist_smooth
			cam.position = char_pos + Vector3(sin(cam_yaw) * h_59, v_59, cos(cam_yaw) * h_59) + pan_59
			cam_look_pos = char_pos + Vector3(0.0, 1.0, 0.0) + pan_59
			cam.look_at(cam_look_pos, Vector3.UP)
			_update_camera(0.016)
		elif pose_env == "sprint60_photo_sun":
			set_photo_look(0, false)
			apply_photo_angle(0, false)
			set_photo_pose(1, true)
			if hero:
				var yaw_60 := wrapf(cam_yaw + PI - 0.35, -PI, PI)
				hero.rotation.y = yaw_60
				hero.current_yaw = yaw_60
				hero.prev_yaw = yaw_60
				facing_dir = Vector2(-sin(yaw_60), -cos(yaw_60))
			photo_sun_offset_deg = 125.0
			_sync_photo_sun()
			_update_camera(0.016)
		elif pose_env == "sprint61_photo_sun_elev":
			set_photo_look(0, false)
			apply_photo_angle(0, false)
			set_photo_pose(1, true)
			if hero:
				var yaw_61 := wrapf(cam_yaw + PI - 0.35, -PI, PI)
				hero.rotation.y = yaw_61
				hero.current_yaw = yaw_61
				hero.prev_yaw = yaw_61
				facing_dir = Vector2(-sin(yaw_61), -cos(yaw_61))
			photo_sun_offset_deg = 135.0
			photo_sun_pitch_deg = -14.0
			_sync_photo_sun()
			_update_camera(0.016)
		elif pose_env == "sprint62_photo_mood":
			set_photo_look(0, false)
			apply_photo_angle(0, false)
			set_photo_pose(1, true)
			if hero:
				var yaw_62 := wrapf(cam_yaw + PI - 0.35, -PI, PI)
				hero.rotation.y = yaw_62
				hero.current_yaw = yaw_62
				hero.prev_yaw = yaw_62
				facing_dir = Vector2(-sin(yaw_62), -cos(yaw_62))
			photo_sun_offset_deg = 135.0
			photo_sun_pitch_deg = -14.0
			set_photo_mood(1)
			_update_camera(0.016)
		elif pose_env == "sprint63_photo_sky":
			set_photo_look(0, false)
			apply_photo_angle(2, false)
			set_photo_pose(1, true)
			cam_pitch = 0.08
			if hero:
				var yaw_63 := wrapf(cam_yaw + PI - 0.35, -PI, PI)
				hero.rotation.y = yaw_63
				hero.current_yaw = yaw_63
				hero.prev_yaw = yaw_63
				facing_dir = Vector2(-sin(yaw_63), -cos(yaw_63))
			photo_sun_offset_deg = 135.0
			photo_sun_pitch_deg = -14.0
			set_photo_mood(2)
			_update_camera(0.016)
		set_photo_grid(true)
		for _w2 in 4:
			await get_tree().process_frame
	else:
		for i in 25:
			await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out)
	print("HERO_SAVED ", out, " ", img.get_size())
	var out2 := OS.get_environment("HERO_OUT2")
	if out2 != "":
		for j in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img2 := get_viewport().get_texture().get_image()
		img2.save_png(out2)
		print("HERO_SAVED ", out2, " ", img2.get_size())
	await _quit_capture()

func _quit_capture() -> void:
	set_process(false)
	if sfx:
		sfx.cleanup()
	if vfx:
		vfx.cleanup()
	if missions:
		missions.clear_waypoint()
		if missions.minimap_widget:
			(missions.minimap_widget as MissionSystem.MinimapCanvas).clear_radar_pings()
	_clear_clones()
	_clear_updraft_pads()
	for item in kunais:
		var kn: Variant = item.get("node")
		if is_instance_valid(kn):
			(kn as Node).queue_free()
	kunais.clear()
	if cam:
		cam.attributes = null
	_sky_mat = null
	var tree := get_tree()
	tree.paused = false
	await tree.create_timer(0.25, true).timeout
	await tree.process_frame
	await tree.process_frame
	tree.quit()

func _spawn_kunai(aim_dir3: Vector3 = Vector3.ZERO) -> void:
	var k := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.06, 0.34, 0.03)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.84, 0.88, 0.94)
	mat.metallic = 0.75; mat.roughness = 0.25
	pm.material = mat
	k.mesh = pm
	k.position = char_pos + Vector3(facing_dir.x * 0.45, 1.15, facing_dir.y * 0.45)
	var yaw := atan2(-facing_dir.x, -facing_dir.y)
	k.rotation = Vector3(-PI * 0.5, yaw, 0.0)
	add_child(k)
	var d3 := aim_dir3 if aim_dir3.length_squared() > 0.01 else Vector3(facing_dir.x, -0.02, facing_dir.y).normalized()
	kunais.append({"node": k, "dir": d3, "life": 1.6})

func _update_kunais(dt: float) -> void:
	for i in range(kunais.size() - 1, -1, -1):
		var item: Dictionary = kunais[i]
		var kn: MeshInstance3D = item["node"]
		var d: Vector3 = item["dir"]
		item["life"] -= dt
		kn.position += d * 28.0 * dt
		kn.rotate_object_local(Vector3.UP, dt * 24.0)
		if item["life"] <= 0.0 or city.is_blocked(kn.position.x, kn.position.z, 0.15, kn.position.y) or (enemies and enemies.check_projectile_hit(kn.position, 0.95, 24.0, 8.0)):
			kn.queue_free()
			kunais.remove_at(i)

func _exit_tree() -> void:
	if missions:
		missions.clear_waypoint()
		if missions.minimap_widget:
			(missions.minimap_widget as MissionSystem.MinimapCanvas).clear_radar_pings()
	_clear_clones()
	_clear_updraft_pads()
	for item in kunais:
		var kn: Variant = item.get("node")
		if is_instance_valid(kn):
			(kn as Node).queue_free()
	kunais.clear()
	if cam:
		cam.attributes = null
	_sky_mat = null

func _build_updraft_pads() -> void:
	_clear_updraft_pads()
	if not city:
		return
	var candidates: Array[Vector2] = []
	if missions:
		for sc in missions.scrolls:
			if bool(sc.get("rooftop", false)):
				var sp: Vector3 = sc["pos"]
				candidates.append(city.find_clear_ground(Vector2(sp.x, sp.z), 4.5, 22.0))
	candidates.append(city.find_clear_ground(city.spawn_xz + Vector2(12.0, -10.0), 3.0, 20.0))
	candidates.append(city.find_clear_ground(city.spawn_xz + Vector2(-18.0, 14.0), 3.0, 20.0))
	if missions:
		for lm in missions.landmark_goals:
			var lp: Vector3 = lm["pos"]
			candidates.append(city.find_clear_ground(Vector2(lp.x, lp.z), 5.0, 24.0))
	_updraft_mesh = TorusMesh.new()
	_updraft_mesh.inner_radius = 1.05
	_updraft_mesh.outer_radius = 1.55
	_updraft_mesh.rings = 24
	_updraft_mesh.ring_segments = 12
	_updraft_mat = StandardMaterial3D.new()
	_updraft_mat.albedo_color = Color(0.22, 0.92, 1.0)
	_updraft_mat.emission_enabled = true
	_updraft_mat.emission = Color(0.18, 0.88, 1.0)
	_updraft_mat.emission_energy_multiplier = 2.4
	_updraft_mat.roughness = 0.2
	_updraft_mat.metallic = 0.3
	for c_xz in candidates:
		if _updraft_pads.size() >= 4:
			break
		var too_close := false
		for pad in _updraft_pads:
			var p: Vector3 = pad["pos"]
			if Vector2(p.x, p.z).distance_to(c_xz) < 16.0:
				too_close = true
				break
		if too_close:
			continue
		var fy := city.get_floor_height(c_xz.x, c_xz.y, 0.3)
		var pos := Vector3(c_xz.x, fy + 0.14, c_xz.y)
		var mi := MeshInstance3D.new()
		mi.mesh = _updraft_mesh
		mi.material_override = _updraft_mat
		mi.position = pos
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var ring2 := MeshInstance3D.new()
		ring2.mesh = _updraft_mesh
		ring2.material_override = _updraft_mat
		ring2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring2.position = Vector3(0.0, 0.08, 0.0)
		ring2.scale = Vector3(0.92, 0.92, 0.92)
		mi.add_child(ring2)
		_updraft_pads.append({"pos": pos, "node": mi, "ring2": ring2, "cd": 0.0, "phase": float(_updraft_pads.size()) * 0.25})
	_sync_updraft_minimap()

func _update_updraft_pads(dt: float, check_trigger: bool = true) -> bool:
	var triggered := false
	for pad in _updraft_pads:
		pad["cd"] = maxf(0.0, float(pad["cd"]) - dt)
		var phase := wrapf(float(pad.get("phase", 0.0)) + dt * 1.15, 0.0, 1.0)
		pad["phase"] = phase
		var nd: Variant = pad.get("node")
		if is_instance_valid(nd):
			var mi := nd as MeshInstance3D
			mi.rotation.y = wrapf(mi.rotation.y + dt * 1.8, -PI, PI)
			var r2_v: Variant = pad.get("ring2")
			if is_instance_valid(r2_v):
				var r2 := r2_v as MeshInstance3D
				r2.position.y = lerpf(0.08, 1.35, phase)
				var s2 := lerpf(0.92, 0.42, phase)
				r2.scale = Vector3(s2, s2, s2)
				r2.rotation.y = -mi.rotation.y * 1.4
		if check_trigger and not triggered and float(pad["cd"]) <= 0.0:
			var p: Vector3 = pad["pos"]
			var d_xz := Vector2(char_pos.x - p.x, char_pos.z - p.z).length()
			if d_xz <= UPDRAFT_RADIUS and absf(char_pos.y - p.y) <= UPDRAFT_HEIGHT_TOL:
				pad["cd"] = UPDRAFT_COOLDOWN
				char_vy = maxf(char_vy, UPDRAFT_LAUNCH_VY)
				is_grounded = false
				is_climbing = false
				air_jumps = 1
				updraft_glide_t = 1.6
				updraft_wind_dash_active = false
				updraft_wind_dash_used = false
				if hero:
					hero.trigger_jump()
				if vfx:
					vfx.spawn_shockwave(p + Vector3(0.0, 0.15, 0.0), Color(0.25, 0.95, 1.0), 4.2, 0.45)
					var lbl := "WIND UPDRAFT!" if lang_code == "en" else "LUỒNG PHONG ĐỘN!"
					vfx.spawn_damage_num(char_pos + Vector3(0.0, 1.4, 0.0), lbl, Color(0.35, 0.95, 1.0), 1.05)
				if sfx:
					sfx.play("jump", 0.06, -5.0, 1.35)
				if missions:
					missions.clear_waypoint_if_near(p, 2.5)
				triggered = true
	return triggered

func _clear_updraft_pads() -> void:
	for pad in _updraft_pads:
		var nd: Variant = pad.get("node")
		if is_instance_valid(nd):
			(nd as Node).queue_free()
	_updraft_pads.clear()
	_updraft_mesh = null
	_updraft_mat = null

func _sync_updraft_minimap() -> void:
	if not missions:
		return
	var pts: Array[Vector3] = []
	for pad in _updraft_pads:
		pts.append(pad["pos"] as Vector3)
	missions.set_updraft_positions(pts)

func _spawn_clones() -> void:
	_clear_clones()
	var offsets := [-1.5, 1.5, 0.0] if lv >= 3 else [-1.5, 1.5]
	var spawn_yaw := atan2(-facing_dir.x, -facing_dir.y)
	if vfx:
		vfx.spawn_shockwave(char_pos, Color(1.0, 0.94, 0.68), 2.8, 0.36)
	for lat_val in offsets:
		var lat: float = float(lat_val)
		var cl := HeroController.new()
		var right := Vector2(-facing_dir.y, facing_dir.x)
		var off: Vector2 = right * lat - facing_dir * 0.9
		var cx: float = char_pos.x + off.x
		var cz: float = char_pos.z + off.y
		if city and city.is_blocked(cx, cz, 0.35, char_pos.y):
			cx = char_pos.x; cz = char_pos.z
		var cy: float = city.get_floor_height(cx, cz, char_pos.y) if city else char_pos.y
		cl.position = Vector3(cx, cy, cz)
		cl.scale = hero.scale if hero else Vector3(1.18, 1.18, 1.18)
		cl.current_yaw = spawn_yaw
		cl.prev_yaw = spawn_yaw
		add_child(cl)
		cl.trigger_smoke_burst()
		cl.trigger_action("KageBunshin")
		if vfx:
			vfx.spawn_shockwave(cl.position, Color(1.0, 0.96, 0.80), 1.5, 0.25)
		clones.append({"node": cl, "lat": lat, "life": 14.0, "atk_cd": 0.4, "atk_step": 0})

func _update_clones(dt: float) -> void:
	var right := Vector2(-facing_dir.y, facing_dir.x)
	var spd_n := hero.blend_speed if hero else 0.0
	for i in range(clones.size() - 1, -1, -1):
		var item: Dictionary = clones[i]
		var cl := item.get("node") as HeroController
		if not is_instance_valid(cl):
			clones.remove_at(i)
			continue
		item["life"] -= dt
		if item["atk_cd"] > 0.0:
			item["atk_cd"] -= dt
		if item["life"] <= 0.0:
			if vfx:
				vfx.spawn_shockwave(cl.position, Color(0.96, 0.94, 0.78), 1.4, 0.24)
			cl.queue_free()
			clones.remove_at(i)
			continue

		var on_water_cl := city.is_in_water(cl.position.x, cl.position.z) if city else false
		var near_e: Variant = enemies.get_nearest_enemy_pos(cl.position, 16.0) if enemies else null
		if near_e != null:
			var ep: Vector3 = near_e
			var to_e := Vector2(ep.x - cl.position.x, ep.z - cl.position.z)
			var d_e := to_e.length()
			var e_dir := to_e.normalized() if d_e > 0.05 else facing_dir
			if d_e > 1.7:
				var nx := cl.position.x + e_dir.x * 8.5 * dt
				var nz := cl.position.z + e_dir.y * 8.5 * dt
				var moved := false
				if not city or not city.is_blocked(nx, cl.position.z, 0.35, cl.position.y):
					cl.position.x = nx
					moved = true
				if not city or not city.is_blocked(cl.position.x, nz, 0.35, cl.position.y):
					cl.position.z = nz
					moved = true
				var fy := city.get_floor_height(cl.position.x, cl.position.z, cl.position.y) if city else cl.position.y
				cl.position.y = lerpf(cl.position.y, fy, 1.0 - exp(-10.0 * dt))
				cl.update_hero(dt, e_dir, 0.85 if moved else 0.0, true, 0.0, on_water_cl, false, false)
			else:
				if item["atk_cd"] <= 0.0:
					item["atk_cd"] = 1.05
					var step_i: int = int(item.get("atk_step", 0)) % 2
					item["atk_step"] = step_i + 1
					cl.trigger_action("Attack_1" if step_i == 0 else "Attack_2")
					if vfx:
						vfx.spawn_slash(cl.position, e_dir, step_i)
					if enemies:
						enemies.apply_melee_hit(cl.position, e_dir, 2.2, 12.0, 3.0, false, 6.0)
				var fy_m := city.get_floor_height(cl.position.x, cl.position.z, cl.position.y) if city else cl.position.y
				cl.position.y = lerpf(cl.position.y, fy_m, 1.0 - exp(-10.0 * dt))
				cl.update_hero(dt, e_dir, 0.0, true, 0.0, on_water_cl, false, false)
		else:
			var target_xz := Vector2(char_pos.x, char_pos.z) + right * float(item["lat"]) - facing_dir * 0.9
			var cur_xz := Vector2(cl.position.x, cl.position.z)
			var next_xz := cur_xz.lerp(target_xz, 1.0 - exp(-7.0 * dt))
			if not city or not city.is_blocked(next_xz.x, cl.position.z, 0.32, cl.position.y):
				cl.position.x = next_xz.x
			if not city or not city.is_blocked(cl.position.x, next_xz.y, 0.32, cl.position.y):
				cl.position.z = next_xz.y
			var fy_f := city.get_floor_height(cl.position.x, cl.position.z, cl.position.y) if city else char_pos.y
			cl.position.y = lerpf(cl.position.y, fy_f, 1.0 - exp(-10.0 * dt))
			var catchup_spd := maxf(spd_n, 0.75 if cur_xz.distance_to(target_xz) > 0.65 else 0.0)
			cl.update_hero(dt, facing_dir, catchup_spd, is_grounded, char_vy, on_water_cl, is_climbing, is_blocking)

func _clear_clones() -> void:
	for item in clones:
		var cl: Variant = item.get("node")
		if is_instance_valid(cl):
			(cl as Node).queue_free()
	clones.clear()
