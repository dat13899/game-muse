extends Node
## Save/records/settings. Extracted from main.gd; m = main scene node, state lives there.

const SAVE_SALT := "MillbrookHokage3D_v1.7_RecordSalt"
const MAX_BEST_SCORE := 9999999
const MAX_BEST_COMBO := 9999
const MAX_BEST_STREAK := 9999
const MAX_BEST_WAVE := 999

var m: Node

func _init(main_node: Node) -> void:
	m = main_node

func _apply_language(code: String) -> void:
	m.lang_code = "en" if code == "en" else "vi"
	if m.enemies:
		m.enemies.set_language(m.lang_code)
	if m.rpg_hud:
		m.rpg_hud.set_language(m.lang_code)
	if m.missions:
		m.missions.set_language(m.lang_code)
	if m.city:
		m.city.set_language(m.lang_code)
func _reset_records() -> void:
	m.best_score = 0
	m.best_rank = "-"
	m.best_streak = 0
	m.best_combo = 0
	m.best_wave = 0
	m.top_runs.clear()
static func _sanitize_run_entry(item: Variant) -> Dictionary:
	if not (item is Dictionary):
		return {}
	var d: Dictionary = item
	var r = str(d.get("rank", "-"))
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
	m.top_runs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa = int(a.get("score", 0))
		var sb = int(b.get("score", 0))
		if sa != sb:
			return sa > sb
		return int(a.get("wave", 0)) > int(b.get("wave", 0))
	)
	if m.top_runs.size() > 3:
		m.top_runs.resize(3)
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
	var payload = "%s|%d|%s|%d|%d|%d|%s|%.2f|%.2f|%d|%d|%s" % [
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
					payload += "|%d" % (1 if bool(rec.get("show_fps", false)) else 0)
	return payload.sha256_text()
static func _is_valid_bound_int(v: Variant, max_v: int) -> bool:
	if not (v is int or v is float):
		return false
	var f = float(v)
	return f >= 0.0 and f <= float(max_v) and floorf(f) == f
func _show_tamper_notice() -> void:
	var fb = "Save file tampered — records reset to 0!" if m.lang_code == "en" else "Phát hiện file kỷ lục bị sửa — đã đặt lại về 0!"
	var msg = m.pause_menu.tr_loc("SAVE_TAMPER_RESET", fb) if m.pause_menu else fb
	if m.missions:
		m.missions.show_toast(msg, Color(1.0, 0.45, 0.38))
	if m.pause_menu:
		m.pause_menu._set_map_status("SAVE_TAMPER_RESET", fb, "", Color(1.0, 0.52, 0.42))
func _sync_settings_ui() -> void:
	if not m.combat_shake:
		m.cam_shake = 0.0
		m.hitstop_t = 0.0
	if m.sfx:
		m.sfx.set_volume(m.audio_vol)
		m.sfx.set_bgm_enabled(m.bgm_enabled)
	if m.missions:
		m.missions.set_compass_obj(m.compass_obj)
	if m.vfx:
		m.vfx.set_damage_numbers_enabled(m.show_dmg_nums)
	if m.rpg_hud:
		m.rpg_hud.set_fps_visible(m.show_fps)
	if m.pause_menu:
		m.pause_menu.sync_sensitivity(m.cam_sens)
		m.pause_menu.sync_volume(m.audio_vol)
		m.pause_menu.sync_invert_y(m.invert_y)
		m.pause_menu.sync_bgm(m.bgm_enabled)
		m.pause_menu.sync_compass_obj(m.compass_obj)
		m.pause_menu.sync_combat_shake(m.combat_shake)
		m.pause_menu.sync_damage_numbers(m.show_dmg_nums)
		m.pause_menu.sync_fps(m.show_fps)
func _handle_save_tamper(warn_msg: String) -> void:
	push_warning(warn_msg)
	m.save_tamper_detected = true
	m.cam_sens = 1.0
	m.audio_vol = 0.85
	m.invert_y = false
	m.compass_obj = true
	m.bgm_enabled = true
	m.combat_shake = true
	m.show_dmg_nums = true
	m.show_fps = false
	_reset_records()
	_sync_settings_ui()
	if not m.is_capture_mode:
		_show_tamper_notice()
func _load_records() -> void:
	m.save_tamper_detected = false
	if not FileAccess.file_exists(m.SAVE_PATH):
		return
	var txt = FileAccess.get_file_as_string(m.SAVE_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		_handle_save_tamper("Save integrity: invalid hokage_records.json format, resetting records to 0.")
		return
	var d: Dictionary = parsed
	var r = str(d.get("best_rank", "-"))
	var lc = str(d.get("lang", "vi"))
	var raw_sens: Variant = d.get("cam_sens", 1.0)
	var sens_ok = (raw_sens is int or raw_sens is float) and not is_nan(float(raw_sens)) and not is_inf(float(raw_sens))
	var raw_vol: Variant = d.get("audio_vol", 0.85)
	var vol_ok = (raw_vol is int or raw_vol is float) and not is_nan(float(raw_vol)) and not is_inf(float(raw_vol)) and float(raw_vol) >= 0.0 and float(raw_vol) <= 1.0
	var raw_inv: Variant = d.get("invert_y", false)
	var inv_ok = raw_inv is bool
	var raw_co: Variant = d.get("compass_obj", true)
	var co_ok = raw_co is bool
	var has_bgm = d.has("bgm_enabled")
	var raw_bgm: Variant = d.get("bgm_enabled", true)
	var bgm_ok = raw_bgm is bool
	var has_shake = d.has("combat_shake")
	var raw_shake: Variant = d.get("combat_shake", true)
	var shake_ok = raw_shake is bool
	var has_dmg_nums = d.has("show_dmg_nums")
	var raw_dmg_nums: Variant = d.get("show_dmg_nums", true)
	var dmg_nums_ok = raw_dmg_nums is bool
	var has_fps = d.has("show_fps")
	var raw_fps: Variant = d.get("show_fps", false)
	var fps_ok = raw_fps is bool
	var raw_runs: Variant = d.get("top_runs", [])
	var clean_runs: Array = []
	var runs_ok = raw_runs is Array and (raw_runs as Array).size() <= 3
	if runs_ok:
		for item in (raw_runs as Array):
			var clean = _sanitize_run_entry(item)
			if clean.is_empty():
				runs_ok = false
				break
			clean_runs.append(clean)
	var bounds_ok = (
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
	var canonical = {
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
	var legacy_no_sig = not d.has("sig")
	if not legacy_no_sig and str(d.get("sig", "")) != _compute_record_sig(canonical, has_bgm, has_shake, has_dmg_nums, has_fps):
		_handle_save_tamper("Save integrity: checksum mismatch in hokage_records.json, resetting records to 0.")
		return
	m.best_score = clampi(int(canonical["best_score"]), 0, MAX_BEST_SCORE)
	m.best_rank = canonical["best_rank"]
	m.best_streak = clampi(int(canonical["best_streak"]), 0, MAX_BEST_STREAK)
	m.best_combo = clampi(int(canonical["best_combo"]), 0, MAX_BEST_COMBO)
	m.best_wave = clampi(int(canonical["best_wave"]), 0, MAX_BEST_WAVE)
	m.lang_code = canonical["lang"]
	m.cam_sens = snappedf(clampf(float(canonical["cam_sens"]), 0.5, 2.0), 0.01)
	m.audio_vol = snappedf(clampf(float(canonical["audio_vol"]), 0.0, 1.0), 0.01)
	m.invert_y = bool(canonical["invert_y"])
	m.compass_obj = bool(canonical["compass_obj"])
	m.bgm_enabled = bool(canonical["bgm_enabled"])
	m.combat_shake = bool(canonical["combat_shake"])
	m.show_dmg_nums = bool(canonical["show_dmg_nums"])
	m.show_fps = bool(canonical["show_fps"])
	_sync_settings_ui()
	m.top_runs = clean_runs
	_sort_and_cap_top_runs()
	if legacy_no_sig or not has_bgm or not has_shake or not has_dmg_nums or not has_fps:
		_save_records()
func _save_records() -> void:
	if m.is_capture_mode:
		return
	m.best_score = clampi(m.best_score, 0, MAX_BEST_SCORE)
	m.best_combo = clampi(m.best_combo, 0, MAX_BEST_COMBO)
	m.best_streak = clampi(m.best_streak, 0, MAX_BEST_STREAK)
	m.best_wave = clampi(m.best_wave, 0, MAX_BEST_WAVE)
	m.best_rank = m.best_rank if m.best_rank in ["S", "A", "B", "C", "-"] else "-"
	m.lang_code = "en" if m.lang_code == "en" else "vi"
	m.cam_sens = snappedf(clampf(m.cam_sens, 0.5, 2.0), 0.01)
	m.audio_vol = snappedf(clampf(m.audio_vol, 0.0, 1.0), 0.01)
	var clean_runs: Array = []
	for item in m.top_runs:
		var clean = _sanitize_run_entry(item)
		if not clean.is_empty():
			clean_runs.append(clean)
	m.top_runs = clean_runs
	_sort_and_cap_top_runs()
	var rec = {
		"best_score": m.best_score,
		"best_rank": m.best_rank,
		"best_streak": m.best_streak,
		"best_combo": m.best_combo,
		"best_wave": m.best_wave,
		"lang": m.lang_code,
		"cam_sens": m.cam_sens,
		"audio_vol": m.audio_vol,
		"invert_y": m.invert_y,
		"compass_obj": m.compass_obj,
		"bgm_enabled": m.bgm_enabled,
		"combat_shake": m.combat_shake,
		"show_dmg_nums": m.show_dmg_nums,
		"show_fps": m.show_fps,
		"top_runs": m.top_runs,
	}
	rec["sig"] = _compute_record_sig(rec, true, true, true, true)
	var tmp_path: String = m.SAVE_PATH + ".tmp"
	var f = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(rec))
		f.close()
		DirAccess.rename_absolute(tmp_path, m.SAVE_PATH)
func _record_run(r_score: int = -1, r_wave: int = -1, r_streak: int = -1, r_rank: String = "") -> void:
	var s_val = clampi(m.score if r_score < 0 else r_score, 0, MAX_BEST_SCORE)
	var w_val = clampi((m.enemies.wave_level if m.enemies else 1) if r_wave < 0 else r_wave, 0, MAX_BEST_WAVE)
	var st_val = clampi(maxi(m.parry_streak, m.run_best_streak) if r_streak < 0 else r_streak, 0, MAX_BEST_STREAK)
	var rk_val = r_rank if r_rank != "" else (m.last_wave_rank if m.last_wave_rank != "-" else m.best_rank)
	rk_val = rk_val if rk_val in ["S", "A", "B", "C", "-"] else "-"
	var dirty = m.max_combo > m.best_combo or st_val > m.best_streak or w_val > m.best_wave
	m.best_combo = maxi(m.best_combo, m.max_combo)
	m.best_streak = maxi(m.best_streak, st_val)
	m.best_wave = maxi(m.best_wave, w_val)
	if s_val > 0:
		m.top_runs.append({"score": s_val, "wave": w_val, "streak": st_val, "rank": rk_val})
		_sort_and_cap_top_runs()
		dirty = true
	if not m.top_runs.is_empty() and int(m.top_runs[0]["score"]) >= m.best_score:
		m.best_score = int(m.top_runs[0]["score"])
		m.best_rank = str(m.top_runs[0]["rank"])
	elif s_val > m.best_score:
		m.best_score = s_val
		m.best_rank = rk_val
		dirty = true
	if dirty:
		_save_records()
func has_hokage_seal() -> bool:
	return m.lv >= 3
func get_kunai_cooldown() -> float:
	return 0.40 * (0.80 if m.lv >= 3 else 1.0)
func get_parry_window() -> float:
	return 0.26 + (0.04 if m.lv >= 3 else 0.0)
func get_move_speed(sprinting: bool = false) -> float:
	var base = 13.2 if sprinting else 9.6
	return base * (m.RAMEN_SPEED_MULT if m.ramen_buff_t > 0.0 else 1.0)
func get_ck_regen_rate(moving: bool = false) -> float:
	var ck_mult: float = float(m.enemies.get_wave_modifier().get("ck_regen_mult", 1.0)) if m.enemies else 1.0
	var base_rate = (6.5 if moving else 14.0) * ck_mult
	return base_rate + (m.RAMEN_CK_REGEN if m.ramen_buff_t > 0.0 else 0.0)
func jump_drone_to_waypoint() -> bool:
	if not m.missions or not m.missions.has_waypoint:
		return false
	m.cam_mode = 1
	m.drone_target = m.missions.waypoint_pos
	clamp_drone_view()
	var en = m.lang_code == "en"
	var fb = "Drone jumped to Cyan Waypoint!" if en else "Drone đã bay tới Điểm hẹn Cyan!"
	var msg = m.pause_menu.tr_loc("TOAST_DRONE_JUMP_WP", fb) if m.pause_menu else fb
	m.missions.show_toast(msg, Color(0.18, 0.96, 1.0))
	return true
func clamp_drone_view() -> void:
	var bnd: float = m.city.get_map_half_bound() if m.city else 710.5
	m.drone_target.x = clampf(m.drone_target.x, -bnd, bnd)
	m.drone_target.z = clampf(m.drone_target.z, -bnd, bnd)
	m.drone_target.y = clampf(m.drone_target.y, m.DRONE_ALT_MIN, m.DRONE_ALT_MAX)
	m.drone_dist = clampf(m.drone_dist, m.DRONE_DIST_MIN, m.DRONE_DIST_MAX)
	m.cam_pitch = clampf(m.cam_pitch, m.DRONE_PITCH_MIN, m.DRONE_PITCH_MAX)
func _wave_score_mult() -> float:
	return float(m.enemies.get_wave_modifier().get("score_mult", 1.0)) if m.enemies else 1.0
func format_records_summary(mode: String, rnk: String = "") -> String:
	var en = m.lang_code == "en"
	var use_rnk = rnk if rnk != "" else (m.last_wave_rank if m.last_wave_rank != "-" else m.best_rank)
	var b_combo = maxi(m.best_combo, m.max_combo)
	var b_streak = maxi(m.best_streak, m.parry_streak)
	var header = ""
	if mode == "victory":
		var w_lv = m.enemies.wave_level if m.enemies else 1
		header = ("Wave %d | Rank %s | %d pts (Best: %d)\nBest Combo: x%d  |  Best Streak: x%d" if en else "Đợt %d | Rank %s | %d điểm (Kỷ lục: %d)\nCombo cao nhất: x%d  |  Chuỗi Parry: x%d") % [w_lv, use_rnk, m.score, m.best_score, b_combo, b_streak]
	elif mode == "defeat":
		header = ("Score: %d | Best: %d (%s)\nBest Combo: x%d  |  Best Streak: x%d" if en else "Điểm hiện tại: %d | Kỷ lục: %d (%s)\nCombo cao nhất: x%d  |  Chuỗi Parry: x%d") % [m.score, m.best_score, m.best_rank, b_combo, b_streak]
	elif mode == "pause":
		header = ("Score: %d | Best: %d (%s)\nBest Combo: x%d  |  Best Streak: x%d" if en else "Điểm: %d | Kỷ lục: %d (%s)\nCombo cao nhất: x%d  |  Chuỗi Parry: x%d") % [m.score, m.best_score, m.best_rank, b_combo, b_streak]
	else:
		var loc = m.city.location_name if m.city else ""
		header = ("%s  •  Best: %d (%s)\nBest Combo: x%d  |  Best Streak: x%d" if en else "%s  •  Kỷ lục: %d (%s)\nCombo cao nhất: x%d  |  Chuỗi Parry: x%d") % [loc, m.best_score, m.best_rank, b_combo, b_streak]
	var hof_hdr = m.pause_menu.tr_loc("MENU_HOF_HDR", "Top 3 Hall of Fame:" if en else "Bảng Vàng Top 3:") if m.pause_menu else ("Top 3 Hall of Fame:" if en else "Bảng Vàng Top 3:")
	var hof_lines: PackedStringArray = [hof_hdr]
	if m.top_runs.is_empty():
		var empty_txt = m.pause_menu.tr_loc("MENU_HOF_EMPTY", "No recorded runs yet" if en else "Chưa có lượt chơi nào") if m.pause_menu else ("No recorded runs yet" if en else "Chưa có lượt chơi nào")
		hof_lines.append(empty_txt)
	else:
		var row_fb = "#%d  %d pts · Wave %d · Streak x%d (%s)" if en else "#%d  %dđ · Đợt %d · Chuỗi x%d (%s)"
		var row_fmt = m.pause_menu.tr_loc("MENU_HOF_ROW", row_fb) if m.pause_menu else row_fb
		for i in mini(3, m.top_runs.size()):
			var tr_item: Dictionary = m.top_runs[i]
			hof_lines.append(row_fmt % [
				i + 1,
				int(tr_item.get("score", 0)),
				int(tr_item.get("wave", 1)),
				int(tr_item.get("streak", 0)),
				str(tr_item.get("rank", "-")),
			])
	return "%s\n%s" % [header, "\n".join(hof_lines)]
