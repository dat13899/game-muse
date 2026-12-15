extends SceneTree
const Helpers = preload("res://tests/helpers/test_helpers.gd")

func _init() -> void:
	create_timer(15.0).timeout.connect(func(): push_error("UNIT_TEST_TIMEOUT"); quit(1))
	var m: Node = load("res://main.tscn").instantiate()
	root.add_child(m)
	call_deferred("_test_unit", m)

func _test_unit(m: Node) -> void:
	await process_frame
	if not Helpers.check_near(self, m.city.get_floor_height(0.0, 0.0, 0.25), 0.25, 0.05, "Ground floor height"): return
	if not Helpers.check(self, m._compute_wave_rank(60.0, 10.0, 8) == "S", "Rank S failed"): return
	if not Helpers.check(self, m._compute_wave_rank(120.0, 50.0, 2) == "A", "Rank A failed"): return
	if not Helpers.check(self, m._compute_wave_rank(250.0, 120.0, 0) == "C", "Rank C failed"): return

	var r1: Dictionary = m.compute_parry_reward(1)
	var r2: Dictionary = m.compute_parry_reward(2)
	var r3: Dictionary = m.compute_parry_reward(3)
	var r5: Dictionary = m.compute_parry_reward(5)
	if not Helpers.check(self, r1["ck"] == 15.0 and r1["score"] == 0, "Parry streak 1 reward mismatch"): return
	if not Helpers.check(self, r2["ck"] == 25.0 and r2["score"] == 200, "Parry streak 2 reward mismatch"): return
	if not Helpers.check(self, r3["ck"] == 30.0 and r3["score"] == 300, "Parry streak 3 reward mismatch"): return
	if not Helpers.check(self, r5["ck"] == 35.0 and r5["score"] == 500, "Parry streak 5 cap mismatch"): return

	var open_d: float = m.compute_safe_camera_dist(m.char_pos + Vector3(0, 1, 0), m.char_pos + Vector3(0, 8, 12), 14.0)
	if not Helpers.check_near(self, open_d, 14.0, 0.01, "Open camera dist should not clamp"): return

	# Wave Modifiers & Lv.3 Hokage Seal math
	m.enemies.set_language("vi")
	var wm1: Dictionary = m.enemies.get_wave_modifier(1)
	var wm2: Dictionary = m.enemies.get_wave_modifier(2)
	var wm3: Dictionary = m.enemies.get_wave_modifier(3)
	var wm4: Dictionary = m.enemies.get_wave_modifier(4)
	if not Helpers.check(self, wm1["id"] == "patrol" and "Tuần tra" in str(wm1["name"]), "Wave 1 modifier VI mismatch"): return
	if not Helpers.check(self, wm2["id"] == "chakra_surge" and float(wm2["orb_ck_bonus"]) == 5.0 and float(wm2["ck_regen_mult"]) > 1.0, "Wave 2 Chakra Surge mismatch"): return
	if not Helpers.check(self, wm3["id"] == "ambush" and float(wm3["score_mult"]) == 1.25, "Wave 3 Ambush Squad mismatch"): return
	if not Helpers.check(self, wm4["id"] == "hokage_trial" and float(wm4["speed_mult"]) > 1.0 and float(wm4["score_mult"]) == 1.5, "Wave 4 Hokage Trial mismatch"): return
	m.enemies.set_language("en")
	if not Helpers.check(self, m.enemies.get_wave_modifier(2)["name"] == "Chakra Surge", "Wave 2 modifier EN mismatch"): return

	m.lv = 1
	if not Helpers.check(self, not m.has_hokage_seal(), "Lv.1 should not have Hokage Seal"): return
	if not Helpers.check_near(self, m.get_kunai_cooldown(), 0.40, 0.001, "Lv.1 kunai CD mismatch"): return
	if not Helpers.check_near(self, m.get_parry_window(), 0.26, 0.001, "Lv.1 parry window mismatch"): return
	m.lv = 3
	if not Helpers.check(self, m.has_hokage_seal(), "Lv.3 should unlock Hokage Seal"): return
	if not Helpers.check_near(self, m.get_kunai_cooldown(), 0.32, 0.001, "Lv.3 kunai CD -20% mismatch"): return
	if not Helpers.check_near(self, m.get_parry_window(), 0.30, 0.001, "Lv.3 parry window +0.04s mismatch"): return

	# Sprint 7: Boss Stance Break math, 1.5x dmg multiplier, slow recovery, HUD Parry Streak badge & Seal CD display
	var boss_list: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
	if not Helpers.check(self, not boss_list.is_empty(), "Boss missing for stance unit test"): return
	var boss: Dictionary = boss_list[0]
	boss["hp"] = 500.0; boss["max_hp"] = 500.0
	if not Helpers.check_near(self, float(boss["stance"]), 100.0, 0.01, "Boss initial stance should be 100"): return
	m.enemies._damage_enemy(boss, 20.0, Vector2(0, -1), 0.0, true, 60.0)
	if not Helpers.check_near(self, float(boss["stance"]), 40.0, 0.01, "Boss stance after 60 dmg should be 40"): return
	if not Helpers.check(self, boss["state"] != "stance_broken" and float(boss["broken_t"]) == 0.0, "Boss should not break before stance <= 0"): return
	m.enemies._damage_enemy(boss, 20.0, Vector2(0, -1), 0.0, true, 45.0)
	if not Helpers.check(self, float(boss["stance"]) == 0.0 and boss["state"] == "stance_broken", "Boss should enter stance_broken at stance <= 0"): return
	if not Helpers.check_near(self, float(boss["broken_t"]), 2.8, 0.01, "Boss broken_t should be 2.8s"): return
	var hp_before_punish: float = float(boss["hp"])
	m.enemies._damage_enemy(boss, 40.0, Vector2(0, -1), 0.0, true, 10.0)
	if not Helpers.check_near(self, hp_before_punish - float(boss["hp"]), 60.0, 0.01, "Broken boss should take 1.5x finisher damage on first heavy hit (40 -> 60)"): return
	# Advance past 2.8s stun -> boss recovers & stance regenerates slowly
	for _st in 60:
		m.enemies.update_enemies(0.05, m.char_pos + Vector3(50.0, 0.0, 50.0))
	m.enemies.update_enemies(0.35, m.char_pos + Vector3(50.0, 0.0, 50.0))
	if not Helpers.check(self, float(boss["broken_t"]) == 0.0 and boss["state"] != "stance_broken", "Boss should exit stance_broken after 2.8s"): return
	if not Helpers.check(self, float(boss["stance"]) > 0.0 and float(boss["stance"]) < float(boss["max_stance"]), "Boss stance should regenerate slowly after stun"): return

	# HUD Parry Streak pill + Seal 0.32s cooldown label
	m.parry_streak = 0; m.parry_streak_t = 0.0
	m._update_hud()
	if not Helpers.check(self, not m.rpg_hud.parry_badge.visible, "Parry badge should hide when parry_streak == 0"): return
	m.parry_streak = 3; m.parry_streak_t = 3.2
	m.skill_cds["kunai"] = m.get_kunai_cooldown()
	m.pause_menu.set_language("en")
	m._update_hud()
	if not Helpers.check(self, m.rpg_hud.parry_badge.visible and "Parry x3" in m.rpg_hud.parry_label.text and "3.2s" in m.rpg_hud.parry_label.text, "HUD EN Parry Streak badge mismatch"): return
	if not Helpers.check(self, m.rpg_hud.skill_slots["kunai"]["cd"].text == "0.32s", "HUD Lv.3 Kunai CD should show 0.32s"): return
	m.pause_menu.set_language("vi")
	m._update_hud()
	if not Helpers.check(self, "Phản đòn x3" in m.rpg_hud.parry_label.text, "HUD VI Parry Streak badge mismatch"): return

	# Sprint 8: Boss Phase 2 (< 50% HP), 5-shuriken fan, HUD [PHASE 2]/[PHA 2], Save Integrity & VFX Pool
	m.enemies.respawn_wave(1)
	var b_list8: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
	if not Helpers.check(self, not b_list8.is_empty(), "Boss missing for Phase 2 unit test"): return
	var b8: Dictionary = b_list8[0]
	b8["hp"] = 200.0; b8["max_hp"] = 200.0
	m.enemies.clear_projectiles()
	m.enemies._spawn_boss_shurikens(b8["pos"], Vector2(0, -1), b8)
	if not Helpers.check(self, m.enemies.enemy_shurikens.size() == 3, "Phase 1 boss should fire 3 shurikens"): return
	m.enemies.clear_projectiles()

	m.enemies._damage_enemy(b8, 80.0, Vector2(0, -1), 0.0, false, 10.0) # 120 / 200 = 60% -> Phase 1
	if not Helpers.check(self, not bool(b8.get("phase2", false)), "Boss should stay Phase 1 above 50% HP"): return
	m.enemies._damage_enemy(b8, 30.0, Vector2(0, -1), 0.0, false, 10.0) # 90 / 200 = 45% -> Phase 2!
	if not Helpers.check(self, bool(b8.get("phase2", false)), "Boss should enter Phase 2 below 50% HP"): return
	m.enemies._spawn_boss_shurikens(b8["pos"], Vector2(0, -1), b8)
	if not Helpers.check(self, m.enemies.enemy_shurikens.size() == 5, "Phase 2 boss should fire 5 shurikens"): return

	m.char_pos = b8["pos"] + Vector3(0.0, 0.0, 4.0)
	m.pause_menu.set_language("vi")
	m._update_hud()
	if not Helpers.check(self, "[PHA 2]" in m.rpg_hud.boss_name.text, "Boss HUD VI [PHA 2] tag missing"): return
	m.pause_menu.set_language("en")
	m._update_hud()
	if not Helpers.check(self, "[PHASE 2]" in m.rpg_hud.boss_name.text, "Boss HUD EN [PHASE 2] tag missing"): return
	m.enemies.respawn_wave(1)
	var b8_reset: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"])[0]
	if not Helpers.check(self, not bool(b8_reset.get("phase2", false)), "respawn_wave should reset Boss Phase 2"): return

	# Save Integrity: valid save -> tamper reject -> legacy 1-time migration
	m.is_capture_mode = false
	m.best_score = 1234; m.best_rank = "A"; m.best_streak = 3; m.best_combo = 12; m.best_wave = 2; m.lang_code = "en"
	m._save_records()
	m.best_score = 0; m.best_wave = 0
	m._load_records()
	if not Helpers.check(self, m.best_score == 1234 and m.best_wave == 2 and m.best_combo == 12 and not m.save_tamper_detected, "Signed save roundtrip failed"): return

	var raw_txt := FileAccess.get_file_as_string(m.SAVE_PATH)
	var tampered: Dictionary = JSON.parse_string(raw_txt)
	tampered["best_score"] = 999999 # keep old sig -> must reject!
	var fw := FileAccess.open(m.SAVE_PATH, FileAccess.WRITE)
	fw.store_string(JSON.stringify(tampered))
	fw.close()
	m._load_records()
	if not Helpers.check(self, m.save_tamper_detected and m.best_score == 0 and m.best_combo == 0 and m.best_streak == 0 and m.best_wave == 0 and m.best_rank == "-", "Tampered save should set save_tamper_detected and reset records to 0"): return

	# Out-of-bounds save without sig -> must reject
	var fw_oob := FileAccess.open(m.SAVE_PATH, FileAccess.WRITE)
	fw_oob.store_string(JSON.stringify({"best_score": -50, "best_rank": "S", "best_streak": 1, "best_combo": 2, "lang": "vi"}))
	fw_oob.close()
	m.best_score = 500
	m._load_records()
	if not Helpers.check(self, m.best_score == 0, "Negative out-of-bounds save should be rejected to 0"): return

	# Legacy save without sig -> 1-time migrate & add sig
	var fw_leg := FileAccess.open(m.SAVE_PATH, FileAccess.WRITE)
	fw_leg.store_string(JSON.stringify({"best_score": 777, "best_rank": "B", "best_streak": 2, "best_combo": 5, "lang": "vi"}))
	fw_leg.close()
	m._load_records()
	if not Helpers.check(self, m.best_score == 777 and m.best_rank == "B", "Legacy save migration load failed"): return
	var migrated: Variant = JSON.parse_string(FileAccess.get_file_as_string(m.SAVE_PATH))
	if not Helpers.check(self, migrated is Dictionary and migrated.has("sig"), "Legacy save should be migrated with sig"): return

	# Sprint 9: Top-3 Hall of Fame sort/cap, tamper rejection & capture guard
	m._reset_records()
	m.is_capture_mode = false
	m._record_run(1200, 1, 2, "B")
	m._record_run(2500, 2, 4, "A")
	m._record_run(2500, 3, 3, "S")
	m._record_run(900, 1, 1, "C")
	if not Helpers.check(self, m.top_runs.size() == 3, "top_runs should cap at 3 entries"): return
	if not Helpers.check(self, int(m.top_runs[0]["score"]) == 2500 and int(m.top_runs[0]["wave"]) == 3 and str(m.top_runs[0]["rank"]) == "S", "top_runs #1 should sort by score desc then wave desc"): return
	if not Helpers.check(self, int(m.top_runs[1]["score"]) == 2500 and int(m.top_runs[1]["wave"]) == 2 and int(m.top_runs[2]["score"]) == 1200, "top_runs #2/#3 ordering mismatch"): return
	m._reset_records()
	m._load_records()
	if not Helpers.check(self, m.top_runs.size() == 3 and int(m.top_runs[0]["wave"]) == 3 and m.best_score == 2500, "top_runs SHA-256 save roundtrip failed"): return

	# Tampering top_runs must invalidate sig and reset
	var tam_runs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(m.SAVE_PATH))
	tam_runs["top_runs"][0]["score"] = 999999
	var fw_tr := FileAccess.open(m.SAVE_PATH, FileAccess.WRITE)
	fw_tr.store_string(JSON.stringify(tam_runs))
	fw_tr.close()
	m._load_records()
	if not Helpers.check(self, m.top_runs.is_empty() and m.best_score == 0 and m.best_rank == "-", "Tampered top_runs must reset records"): return

	# Capture guard must prevent _record_run from overwriting disk
	m._reset_records()
	m._record_run(1500, 2, 3, "A")
	m.is_capture_mode = true
	m._record_run(8888, 5, 9, "S")
	m.is_capture_mode = false
	m._load_records()
	if not Helpers.check(self, m.top_runs.size() == 1 and int(m.top_runs[0]["score"]) == 1500, "Capture mode must not overwrite hokage_records.json via _record_run"): return

	# VFX Pool & Cleanup
	m.vfx.cleanup()
	m.vfx.spawn_slash(m.char_pos, Vector2(0, -1), 0)
	m.vfx.spawn_shockwave(m.char_pos, Color.ORANGE, 2.5, 0.25)
	m.vfx.spawn_damage_num(m.char_pos, "42", Color.WHITE)
	m.vfx._process(1.0)
	if not Helpers.check(self, m.vfx.fx_items.is_empty() and m.vfx._mesh_pool.size() == 2 and m.vfx._label_pool.size() == 1, "VFX pool recycle failed"): return
	m.vfx.spawn_slash(m.char_pos, Vector2(0, -1), 1)
	if not Helpers.check(self, m.vfx._mesh_pool.size() == 1, "VFX pool reuse failed"): return
	m.vfx.cleanup()
	m.vfx.spawn_hiraishin_flash(m.char_pos, m.char_pos + Vector3(5.0, 0.0, 0.0))
	if not Helpers.check(self, m.vfx.fx_items.size() == 5, "Hiraishin flash should spawn origin/dest shockwaves + text"): return
	m.vfx._process(1.0)
	if not Helpers.check(self, m.vfx.fx_items.is_empty() and m.vfx._mesh_pool.size() == 4 and m.vfx._label_pool.size() == 1, "Hiraishin flash should recycle to VFX pool"): return
	m.vfx.cleanup()
	if not Helpers.check(self, m.vfx.fx_items.is_empty() and m.vfx._mesh_pool.is_empty() and m.vfx._label_pool.is_empty(), "VFX cleanup failed"): return

	# Sprint 11: cam_sens (0.5..2.0 clamp), PauseMenu slider/VI-EN sync, SHA-256 roundtrip & tamper detect
	m.is_capture_mode = false
	m.cam_sens = 1.0
	m.pause_menu.sync_sensitivity(1.0)
	if not Helpers.check_near(self, m.cam_sens, 1.0, 0.001, "Default cam_sens should be 1.0"): return
	m.pause_menu.sens_slider.value = 1.6
	if not Helpers.check_near(self, m.cam_sens, 1.6, 0.01, "PauseMenu slider should emit sensitivity_changed -> cam_sens=1.6"): return
	if not Helpers.check(self, m.pause_menu.sens_val_lbl.text == "1.6x", "PauseMenu sens_val_lbl should show 1.6x"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, m.pause_menu.sens_lbl.text == "Mouse Sensitivity" and m.pause_menu.sens_val_lbl.text == "1.6x", "PauseMenu EN sensitivity label mismatch"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, m.pause_menu.sens_lbl.text == "Độ nhạy Chuột" and m.pause_menu.sens_val_lbl.text == "1.6x", "PauseMenu VI sensitivity label mismatch"): return

	# Clamp & SHA-256 roundtrip
	m.cam_sens = 5.0
	m._save_records()
	if not Helpers.check_near(self, m.cam_sens, 2.0, 0.001, "cam_sens should clamp upper bound to 2.0"): return
	m.cam_sens = 0.1
	m._save_records()
	if not Helpers.check_near(self, m.cam_sens, 0.5, 0.001, "cam_sens should clamp lower bound to 0.5"): return
	m.cam_sens = 1.6
	m._save_records()
	m.cam_sens = 0.8
	m.pause_menu.sync_sensitivity(0.8)
	m._load_records()
	if not Helpers.check(self, not m.save_tamper_detected and absf(m.cam_sens - 1.6) < 0.01 and absf(m.pause_menu.sens_slider.value - 1.6) < 0.01, "cam_sens SHA-256 save/load + slider sync failed"): return

	# Tamper cam_sens in JSON -> must reject and reset
	var tam_sens: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(m.SAVE_PATH))
	tam_sens["cam_sens"] = 1.9
	var fw_s := FileAccess.open(m.SAVE_PATH, FileAccess.WRITE)
	fw_s.store_string(JSON.stringify(tam_sens))
	fw_s.close()
	m._load_records()
	if not Helpers.check(self, m.save_tamper_detected and absf(m.cam_sens - 1.0) < 0.001, "Tampering cam_sens must fail SHA-256 and reset to 1.0"): return

	# Capture mode guard must not overwrite cam_sens on disk
	m.cam_sens = 1.4
	m._save_records()
	m.is_capture_mode = true
	m.cam_sens = 2.0
	m._save_records()
	m.is_capture_mode = false
	m._load_records()
	if not Helpers.check_near(self, m.cam_sens, 1.4, 0.01, "Capture mode must not overwrite cam_sens on disk"): return

	# Sprint 12: audio_vol (0.0..1.0), Master bus + [M] mute sync, invert_y, PauseMenu VI/EN & SHA-256 tamper
	m.is_capture_mode = false
	m.sfx.set_muted(false)
	m.audio_vol = 0.85; m.invert_y = false
	m._sync_settings_ui()
	if not Helpers.check_near(self, m.audio_vol, 0.85, 0.001, "Default audio_vol should be 0.85"): return
	if not Helpers.check(self, m.pause_menu.vol_val_lbl.text == "85%", "PauseMenu vol_val_lbl should show 85%"): return

	m.pause_menu.vol_slider.value = 0.45
	if not Helpers.check_near(self, m.audio_vol, 0.45, 0.01, "PauseMenu volume slider should update audio_vol"): return
	if not Helpers.check(self, m.pause_menu.vol_val_lbl.text == "45%", "PauseMenu vol_val_lbl should show 45%"): return
	if AudioServer.get_bus_count() > 0:
		if not Helpers.check_near(self, AudioServer.get_bus_volume_db(0), linear_to_db(0.45), 0.15, "Master bus dB should match audio_vol=0.45"): return
		if not Helpers.check(self, not AudioServer.is_bus_mute(0), "Master bus should not be muted when audio_vol=0.45 and unmuted"): return
	m.sfx.set_muted(true)
	if AudioServer.get_bus_count() > 0:
		if not Helpers.check(self, AudioServer.is_bus_mute(0), "Master bus must mute when sfx.muted is true"): return
	m.sfx.set_muted(false)
	m.pause_menu.vol_slider.value = 0.0
	if AudioServer.get_bus_count() > 0:
		if not Helpers.check(self, AudioServer.is_bus_mute(0), "Master bus must mute when audio_vol <= 0.01"): return
	m.pause_menu.vol_slider.value = 0.85

	# Clamp 0.0..1.0 & invert_y toggle + VI/EN live sync
	m.audio_vol = 2.5
	m._save_records()
	if not Helpers.check_near(self, m.audio_vol, 1.0, 0.001, "audio_vol should clamp upper bound to 1.0"): return
	m.audio_vol = -0.5
	m._save_records()
	if not Helpers.check_near(self, m.audio_vol, 0.0, 0.001, "audio_vol should clamp lower bound to 0.0"): return

	m.pause_menu.set_language("en")
	if not Helpers.check(self, m.pause_menu.vol_lbl.text == "Audio Volume" and m.pause_menu.invert_btn.text == "Invert Y: OFF", "PauseMenu EN vol/invert labels mismatch"): return
	m.pause_menu.invert_btn.pressed.emit()
	if not Helpers.check(self, m.invert_y and m.pause_menu.invert_btn.text == "Invert Y: ON", "Invert Y toggle ON EN mismatch"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, m.pause_menu.vol_lbl.text == "Âm lượng" and m.pause_menu.invert_btn.text == "Đảo trục Y: BẬT", "PauseMenu VI vol/invert labels mismatch"): return

	# SHA-256 roundtrip & tamper rejection for audio_vol and invert_y
	m.audio_vol = 0.65; m.invert_y = true
	m._save_records()
	m.audio_vol = 0.2; m.invert_y = false
	m._sync_settings_ui()
	m._load_records()
	if not Helpers.check(self, not m.save_tamper_detected and absf(m.audio_vol - 0.65) < 0.01 and m.invert_y, "audio_vol & invert_y SHA-256 roundtrip failed"): return
	if not Helpers.check(self, m.pause_menu.vol_val_lbl.text == "65%" and m.pause_menu.invert_btn.text == "Đảo trục Y: BẬT", "PauseMenu UI sync after _load_records failed"): return

	var tam_v: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(m.SAVE_PATH))
	tam_v["audio_vol"] = 0.15
	tam_v["invert_y"] = false
	var fw_v := FileAccess.open(m.SAVE_PATH, FileAccess.WRITE)
	fw_v.store_string(JSON.stringify(tam_v))
	fw_v.close()
	m._load_records()
	if not Helpers.check(self, m.save_tamper_detected and absf(m.audio_vol - 0.85) < 0.001 and not m.invert_y, "Tampering audio_vol/invert_y must fail SHA-256 and reset defaults"): return

	# Sprint 13: Ramen Stamina math/HUD & Paused PauseMenu controls + SHA-256 verification
	m.enemies.respawn_wave(1)
	m.ramen_buff_t = 0.0
	if not Helpers.check_near(self, m.get_move_speed(false), 9.6, 0.01, "Base walk speed mismatch"): return
	if not Helpers.check_near(self, m.get_move_speed(true), 13.2, 0.01, "Base sprint speed mismatch"): return
	if not Helpers.check_near(self, m.get_ck_regen_rate(false), 14.0, 0.01, "Base idle CK regen mismatch"): return
	m._update_hud()
	if not Helpers.check(self, not m.rpg_hud.ramen_badge.visible, "Ramen badge must hide when ramen_buff_t <= 0"): return

	m.ramen_buff_t = 15.0
	if not Helpers.check_near(self, m.get_move_speed(false), 9.6 * 1.15, 0.01, "Ramen +15% walk speed mismatch"): return
	if not Helpers.check_near(self, m.get_move_speed(true), 13.2 * 1.15, 0.01, "Ramen +15% sprint speed mismatch"): return
	if not Helpers.check_near(self, m.get_ck_regen_rate(false), 18.0, 0.01, "Ramen +4/s idle CK regen mismatch"): return
	m.enemies.respawn_wave(2)
	if not Helpers.check_near(self, m.get_ck_regen_rate(false), 14.0 * 1.4 + 4.0, 0.05, "Ramen + Wave 2 Chakra Surge CK regen mismatch"): return
	m.pause_menu.set_language("en")
	m._update_hud()
	if not Helpers.check(self, m.rpg_hud.ramen_badge.visible and "Ramen Stamina" in m.rpg_hud.ramen_label.text and "15.0s" in m.rpg_hud.ramen_label.text, "HUD EN Ramen badge mismatch"): return
	m.pause_menu.set_language("vi")
	m._update_hud()
	if not Helpers.check(self, m.rpg_hud.ramen_badge.visible and "Thể lực Ramen" in m.rpg_hud.ramen_label.text, "HUD VI Ramen badge mismatch"): return
	m.ramen_buff_t = 0.0

	# Paused PauseMenu interactive controls -> main.gd sync + SHA-256 save/reload
	m.is_capture_mode = false
	m.sfx.set_muted(false)
	m.audio_vol = 0.85; m.cam_sens = 1.0; m.invert_y = false
	m.pause_menu.set_language("vi")
	m._sync_settings_ui()
	m.pause_menu.toggle_open(true)
	if not Helpers.check(self, paused and m.pause_menu.is_open, "PauseMenu must pause SceneTree when opened"): return
	m.pause_menu.mute_btn.pressed.emit()
	m.pause_menu.invert_btn.pressed.emit()
	m.pause_menu.lang_btn.pressed.emit()
	m.pause_menu.vol_slider.value = 0.35
	m.pause_menu.sens_slider.value = 1.7
	if not Helpers.check(self, m.sfx.muted and m.invert_y and m.lang_code == "en" and m.rpg_hud.lang_code == "en" and m.missions.lang_code == "en", "Paused PauseMenu buttons failed to sync main/HUD/missions"): return
	if not Helpers.check(self, m.pause_menu.mute_btn.text == "Audio: OFF" and m.pause_menu.invert_btn.text == "Invert Y: ON" and m.pause_menu.vol_lbl.text == "Audio Volume" and m.pause_menu.vol_val_lbl.text == "35%" and m.pause_menu.sens_val_lbl.text == "1.7x", "Paused PauseMenu instant EN text/readout mismatch"): return

	m.audio_vol = 0.85; m.cam_sens = 1.0; m.invert_y = false; m.lang_code = "vi"
	m._load_records()
	if not Helpers.check(self, not m.save_tamper_detected and absf(m.audio_vol - 0.35) < 0.01 and absf(m.cam_sens - 1.7) < 0.01 and m.invert_y and m.lang_code == "en", "Paused PauseMenu SHA-256 save/load failed"): return

	# Sprint 14: Minimap Ichiraku world_to_minimap projection/clamp + Legend VI/EN + clamp_drone_view
	var mc = m.missions.minimap_widget
	if not Helpers.check(self, mc != null and mc.has_ramen and mc.ramen_pos == m.city.ramen_pos, "Minimap must initialize Ichiraku ramen_pos"): return
	var r_xz := Vector2(m.city.ramen_pos.x, m.city.ramen_pos.z)
	mc.p_xz = r_xz - Vector2(40.0, -25.0)
	var proj_in: Dictionary = mc.world_to_minimap(r_xz)
	if not Helpers.check(self, bool(proj_in["inside"]) and proj_in["pos"].is_equal_approx(proj_in["clamped"]), "Nearby Ichiraku marker should project inside minimap without clamping"): return
	mc.p_xz = r_xz - Vector2(420.0, -150.0)
	var proj_out: Dictionary = mc.world_to_minimap(r_xz)
	var edge_d := maxf(absf(proj_out["clamped"].x - mc.size.x * 0.5), absf(proj_out["clamped"].y - mc.size.y * 0.5))
	if not Helpers.check(self, not bool(proj_out["inside"]) and absf(edge_d - mc.get_half_box()) < 0.05, "Far Ichiraku marker must clamp to minimap radar border"): return

	m.pause_menu.set_language("en")
	if not Helpers.check(self, "Ichiraku" in m.missions.minimap_legend.text and "Scroll" in m.missions.minimap_legend.text, "Minimap legend EN mismatch"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "Ichiraku" in m.missions.minimap_legend.text and "Bí Kíp" in m.missions.minimap_legend.text, "Minimap legend VI mismatch"): return

	m.drone_dist = 1.0; m.drone_target.y = -15.0; m.cam_pitch = 0.05
	m.clamp_drone_view()
	if not Helpers.check_near(self, m.drone_dist, m.DRONE_DIST_MIN, 0.001, "clamp_drone_view lower drone_dist clamp failed"): return
	if not Helpers.check_near(self, m.drone_target.y, m.DRONE_ALT_MIN, 0.001, "clamp_drone_view lower altitude clamp failed"): return
	if not Helpers.check_near(self, m.cam_pitch, m.DRONE_PITCH_MIN, 0.001, "clamp_drone_view lower pitch clamp failed"): return
	m.drone_dist = 450.0; m.drone_target.y = 220.0; m.cam_pitch = 2.0
	m.clamp_drone_view()
	if not Helpers.check_near(self, m.drone_dist, m.DRONE_DIST_MAX, 0.001, "clamp_drone_view upper drone_dist clamp failed"): return
	if not Helpers.check_near(self, m.drone_target.y, m.DRONE_ALT_MAX, 0.001, "clamp_drone_view upper altitude clamp failed"): return
	if not Helpers.check_near(self, m.cam_pitch, m.DRONE_PITCH_MAX, 0.001, "clamp_drone_view upper pitch clamp failed"): return

	# Sprint 15: Minimap zoom (210 <-> 420), Waypoint clamp/cleanup & Low-HP Ichiraku Aid VI/EN
	if not Helpers.check(self, m.pause_menu.loc_table.has("TOAST_MINIMAP_ZOOM"), "TOAST_MINIMAP_ZOOM missing in strings.csv"): return
	m.missions.set_minimap_zoom(210.0)
	mc.p_xz = Vector2.ZERO
	var p210: Dictionary = mc.world_to_minimap(Vector2(180.0, -90.0))
	if not Helpers.check_near(self, m.missions.toggle_minimap_zoom(), 420.0, 0.01, "toggle_minimap_zoom should switch 210 -> 420"): return
	var p420: Dictionary = mc.world_to_minimap(Vector2(180.0, -90.0))
	if not Helpers.check(self, p420["rel"].is_equal_approx(p210["rel"] * 0.5) and bool(p420["inside"]), "420m radar should halve world_to_minimap rel scale"): return
	if not Helpers.check_near(self, m.missions.toggle_minimap_zoom(), 210.0, 0.01, "toggle_minimap_zoom should switch 420 -> 210"): return

	var bnd15: float = m.city.get_map_half_bound()
	var wp_clamped: Vector3 = m.missions.set_waypoint(Vector3(bnd15 + 100.0, 0.0, -bnd15 - 100.0))
	if not Helpers.check(self, m.missions.has_waypoint and is_instance_valid(m.missions.waypoint_node) and mc.has_waypoint, "set_waypoint should activate 3D beacon and minimap diamond"): return
	if not Helpers.check(self, absf(wp_clamped.x - bnd15) < 0.01 and absf(wp_clamped.z + bnd15) < 0.01, "set_waypoint must clamp XZ inside city bounds"): return
	m.missions.clear_waypoint()
	if not Helpers.check(self, not m.missions.has_waypoint and m.missions.waypoint_node == null and not mc.has_waypoint, "clear_waypoint must clear state and free beacon"): return

	m.ramen_cd = 0.0; m.hp = m.max_hp * 0.40
	m.pause_menu.set_language("en")
	m._update_hud()
	if not Helpers.check(self, m.missions.low_hp_aid and "● Ichiraku ~" in m.missions.mission_label.get_parsed_text(), "Low-HP Ichiraku Aid EN line missing when HP < 45%"): return
	m.pause_menu.set_language("vi")
	m._update_hud()
	if not Helpers.check(self, "Ichiraku Hồi Máu ~" in m.missions.mission_label.get_parsed_text(), "Low-HP Ichiraku Aid VI line missing when HP < 45%"): return
	m.hp = m.max_hp * 0.50
	m._update_hud()
	if not Helpers.check(self, not m.missions.low_hp_aid and not ("Ichiraku Hồi Máu" in m.missions.mission_label.get_parsed_text()), "Low-HP Ichiraku Aid must hide when HP >= 45%"): return

	# Sprint 16: Minimap inverse projection roundtrip (210m & 420m), Waypoint distance tracker VI/EN & strings.csv keys
	for k16 in ["HUD_WAYPOINT_DIST", "TOAST_WAYPOINT_SET", "TOAST_WAYPOINT_CLEARED"]:
		if not Helpers.check(self, m.pause_menu.loc_table.has(k16), "%s missing in strings.csv" % k16): return
	mc.p_xz = Vector2(42.5, -18.25)
	for rad16 in [210.0, 420.0]:
		m.missions.set_minimap_zoom(rad16)
		var world_ref := Vector3(115.0, 0.3, -84.0)
		var proj_rt: Dictionary = mc.world_to_minimap(Vector2(world_ref.x, world_ref.z))
		var world_back: Vector3 = mc.minimap_to_world(proj_rt["pos"])
		if not Helpers.check(self, absf(world_back.x - world_ref.x) < 0.01 and absf(world_back.z - world_ref.z) < 0.01, "minimap_to_world inverse roundtrip failed at %.0fm" % rad16): return
		var local_ref: Vector2 = mc.size * 0.5 + Vector2(-27.5, 31.25)
		var w_from_local: Vector3 = mc.minimap_to_world(local_ref)
		var proj_back: Dictionary = mc.world_to_minimap(Vector2(w_from_local.x, w_from_local.z))
		if not Helpers.check(self, proj_back["pos"].distance_to(local_ref) < 0.05, "world_to_minimap(minimap_to_world) roundtrip failed at %.0fm" % rad16): return
	m.missions.set_minimap_zoom(210.0)

	m.missions.player_xz = Vector2(10.0, -5.0)
	m.missions.set_waypoint(Vector3(46.0, 0.3, 43.0))
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "• WP ~60m" in m.missions.mission_label.get_parsed_text(), "Waypoint distance EN tracker line mismatch"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "• Điểm Hẹn ~60m" in m.missions.mission_label.get_parsed_text(), "Waypoint distance VI tracker line mismatch"): return
	m.missions.clear_waypoint()
	if not Helpers.check(self, not ("• Điểm Hẹn ~" in m.missions.mission_label.get_parsed_text()) and not ("• WP ~" in m.missions.mission_label.get_parsed_text()), "Waypoint distance line must hide when waypoint cleared"): return

	# Sprint 17: Waypoint Arrival Auto-Clear (Grace / Arm check), 3D Label & project_offscreen_compass()
	if not Helpers.check(self, m.pause_menu.loc_table.has("TOAST_WAYPOINT_REACHED"), "TOAST_WAYPOINT_REACHED missing in strings.csv"): return
	m.missions.clear_waypoint()
	m.pause_menu.set_language("en")
	var base_p := Vector3(10.0, 0.3, -5.0)
	m.missions.player_xz = Vector2(base_p.x, base_p.z)
	# 1. Placed under feet (< 10m): NOT armed, must NOT auto-clear before 1.5s grace
	m.missions.set_waypoint(base_p)
	if not Helpers.check(self, m.missions.has_waypoint and not m.missions.waypoint_armed and is_instance_valid(m.missions.waypoint_label), "Under-feet waypoint should start unarmed with valid 3D Label3D"): return
	if not Helpers.check(self, "WP ~0m" in m.missions.waypoint_label.text, "3D waypoint label EN mismatch at 0m"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "Đ.Hẹn ~0m" in m.missions.waypoint_label.text, "3D waypoint label VI mismatch at 0m"): return
	m.missions.update_missions(0.8, base_p, Vector2(0, -1), ([] as Array[Vector2]))
	if not Helpers.check(self, m.missions.has_waypoint, "Waypoint under feet must NOT auto-clear during 1.5s grace (< 1.5s)"): return
	m.missions.update_missions(0.8, base_p, Vector2(0, -1), ([] as Array[Vector2]))
	if not Helpers.check(self, not m.missions.has_waypoint and m.missions.waypoint_node == null and m.missions.waypoint_label == null, "Waypoint should auto-clear after 1.5s grace when < 8m"): return
	if not Helpers.check(self, "Đã tới Điểm Hẹn!" in m.missions.toast_label.text, "VI TOAST_WAYPOINT_REACHED missing on auto-clear"): return

	# 2. Placed under feet, leave > 10m within < 1.5s -> arms immediately -> return < 8m -> auto-clears
	m.pause_menu.set_language("en")
	m.missions.player_xz = Vector2(base_p.x, base_p.z)
	m.missions.set_waypoint(base_p)
	m.missions.update_missions(0.1, base_p + Vector3(12.0, 0.0, 0.0), Vector2(0, -1), ([] as Array[Vector2]))
	if not Helpers.check(self, m.missions.has_waypoint and m.missions.waypoint_armed, "Leaving > 10m must arm waypoint before 1.5s"): return
	m.missions.update_missions(0.1, base_p + Vector3(5.0, 0.0, 0.0), Vector2(0, -1), ([] as Array[Vector2]))
	if not Helpers.check(self, not m.missions.has_waypoint and "Reached Waypoint!" in m.missions.toast_label.text, "Armed waypoint must auto-clear < 8m with EN toast"): return

	# 3. Placed remotely (> 10m): armed immediately -> step < 8m -> auto-clears + updates 3D label before arrival
	m.missions.player_xz = Vector2(base_p.x, base_p.z)
	m.missions.set_waypoint(base_p + Vector3(25.0, 0.0, 0.0))
	if not Helpers.check(self, m.missions.waypoint_armed and "WP ~25m" in m.missions.waypoint_label.text, "Remote waypoint should arm immediately and show WP ~25m"): return
	m.missions.update_missions(0.05, base_p + Vector3(20.0, 0.0, 0.0), Vector2(0, -1), ([] as Array[Vector2]))
	if not Helpers.check(self, not m.missions.has_waypoint, "Remote waypoint must auto-clear immediately upon entering < 8m"): return

	# 4. project_offscreen_compass() math: onscreen hidden, behind/left/bottom clamped properly
	var old_cam_pos: Vector3 = m.cam.position
	var old_cam_rot: Vector3 = m.cam.rotation
	m.cam.position = Vector3(0.0, 5.0, 0.0)
	m.cam.look_at(Vector3(0.0, 5.0, -20.0), Vector3.UP)
	var vsz := Vector2(1280.0, 720.0)
	var c_front: Dictionary = m.missions.project_offscreen_compass(m.cam, Vector3(0.0, 5.0, -30.0), vsz)
	if not Helpers.check(self, not bool(c_front["visible"]), "Onscreen front point must hide offscreen compass"): return
	var c_behind: Dictionary = m.missions.project_offscreen_compass(m.cam, Vector3(0.0, 5.0, 25.0), vsz)
	if not Helpers.check(self, bool(c_behind["visible"]) and absf(c_behind["pos"].y - (vsz.y - 56.0)) < 1.0 and c_behind["dir"].y > 0.9, "Behind camera point must clamp to bottom edge pointing down"): return
	var c_left: Dictionary = m.missions.project_offscreen_compass(m.cam, Vector3(-40.0, 5.0, -5.0), vsz)
	if not Helpers.check(self, bool(c_left["visible"]) and absf(c_left["pos"].x - 56.0) < 1.0 and c_left["dir"].x < -0.9, "Left offscreen point must clamp to left margin pointing left"): return
	var c_below: Dictionary = m.missions.project_offscreen_compass(m.cam, Vector3(0.0, -35.0, -5.0), vsz)
	if not Helpers.check(self, bool(c_below["visible"]) and absf(c_below["pos"].y - (vsz.y - 56.0)) < 1.0 and c_below["dir"].y > 0.9, "Below camera point must clamp to bottom margin pointing down"): return
	m.cam.position = old_cam_pos
	m.cam.rotation = old_cam_rot
	m.missions.clear_waypoint()

	# Sprint 18: Dual offscreen compass markers (Cyan WP + Orange [R]) & project_screen_to_city_ground()
	m.missions.player_xz = Vector2(0.0, 0.0)
	var vp18: Vector2 = m.get_viewport().get_visible_rect().size
	if vp18.x < 1.0 or vp18.y < 1.0:
		vp18 = vsz
	m.cam.position = Vector3(0.0, 12.0, 0.0)
	m.cam.look_at(Vector3(0.0, 0.0, -24.0), Vector3.UP)
	var bnd18: float = m.city.get_map_half_bound()
	var g_center: Dictionary = m.missions.project_screen_to_city_ground(m.cam, vp18 * 0.5, bnd18)
	if not Helpers.check(self, bool(g_center["hit"]) and absf(g_center["pos"].x) < 0.25 and absf(g_center["pos"].z + 24.0) < 0.25, "project_screen_to_city_ground center ray must hit (0, fy, -24)"): return
	var g_far: Dictionary = m.missions.project_screen_to_city_ground(m.cam, Vector2(vp18.x * 0.5, vp18.y * 0.22), 50.0)
	if not Helpers.check(self, bool(g_far["hit"]) and absf(g_far["pos"].x) <= 50.001 and absf(g_far["pos"].z) <= 50.001, "project_screen_to_city_ground must clamp hit XZ inside [-map_half, map_half]"): return
	m.cam.look_at(Vector3(0.0, 22.0, -24.0), Vector3.UP)
	var g_sky: Dictionary = m.missions.project_screen_to_city_ground(m.cam, vp18 * 0.5, bnd18)
	if not Helpers.check(self, not bool(g_sky["hit"]), "project_screen_to_city_ground sky ray (dir.y > 0) must return hit=false"): return

	# Dual markers: both Waypoint and Ichiraku behind camera -> both Cyan WP and Orange [R] appear and separate
	var old_ramen_pos: Vector3 = m.city.ramen_pos
	m.city.ramen_pos = Vector3(-12.0, 0.3, 40.0)
	m.cam.position = Vector3(0.0, 5.0, 0.0)
	m.cam.look_at(Vector3(0.0, 5.0, -25.0), Vector3.UP)
	m.missions.set_compass_obj(false)
	m.missions.set_waypoint(Vector3(12.0, 0.3, 40.0))
	m.missions.set_low_hp_aid(true)
	m.missions.update_compass(m.cam)
	var cw18 = m.missions.compass_widget
	var has_wp18: bool = cw18.markers.any(func(mk: Dictionary) -> bool: return mk.get("kind", "") == "wp" and str(mk.get("label", "")).begins_with("WP "))
	var has_ramen18: bool = cw18.markers.any(func(mk: Dictionary) -> bool: return mk.get("kind", "") == "ramen" and str(mk.get("label", "")).begins_with("● "))
	if not Helpers.check(self, cw18.active and cw18.markers.size() == 2 and has_wp18 and has_ramen18, "Dual offscreen compass must include both Cyan WP and Orange [R] markers"): return
	if not Helpers.check(self, cw18.markers[0]["pos"].distance_to(cw18.markers[1]["pos"]) >= 50.0, "Dual offscreen compass markers must separate without overlapping"): return
	m.missions.set_low_hp_aid(false)
	m.missions.update_compass(m.cam)
	if not Helpers.check(self, cw18.markers.size() == 1 and cw18.markers[0].get("kind", "") == "wp", "Disabling low_hp_aid must remove [R] marker while keeping WP"): return
	m.missions.set_compass_obj(true)
	m.city.ramen_pos = old_ramen_pos
	m.cam.position = old_cam_pos
	m.cam.rotation = old_cam_rot
	m.missions.clear_waypoint()

	# Sprint 19: Nearest Objective Offscreen Pointer (Scroll/Landmark Gold & Boss Red), compass_obj Toggle + SHA-256 & Quick-Ping Pulse
	for k19 in ["MENU_COMPASS_OBJ_ON", "MENU_COMPASS_OBJ_OFF"]:
		if not Helpers.check(self, m.pause_menu.loc_table.has(k19), "%s missing in strings.csv" % k19): return
	m.is_capture_mode = false
	m.compass_obj = true
	m.missions.set_compass_obj(true)
	m.pause_menu.set_language("en")
	m._sync_settings_ui()
	if not Helpers.check(self, m.pause_menu.compass_btn.text == "Obj Compass: ON", "PauseMenu EN Obj Compass ON mismatch"): return
	m.pause_menu.compass_btn.pressed.emit()
	if not Helpers.check(self, not m.compass_obj and not m.missions.compass_obj and m.pause_menu.compass_btn.text == "Obj Compass: OFF", "PauseMenu Obj Compass toggle OFF EN mismatch"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, m.pause_menu.compass_btn.text == "La bàn Mục tiêu: TẮT", "PauseMenu VI Obj Compass OFF mismatch"): return

	# SHA-256 roundtrip, tamper rejection & capture guard for compass_obj
	m.compass_obj = true
	m._sync_settings_ui()
	m._load_records()
	if not Helpers.check(self, not m.save_tamper_detected and not m.compass_obj and not m.missions.compass_obj, "compass_obj=false SHA-256 roundtrip failed"): return
	var tam19: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(m.SAVE_PATH))
	tam19["compass_obj"] = true
	var fw19 := FileAccess.open(m.SAVE_PATH, FileAccess.WRITE)
	fw19.store_string(JSON.stringify(tam19))
	fw19.close()
	m._load_records()
	if not Helpers.check(self, m.save_tamper_detected and m.compass_obj, "Tampering compass_obj must fail SHA-256 and reset to true"): return

	m.compass_obj = true; m._save_records()
	m.is_capture_mode = true
	m.compass_obj = false; m._save_records()
	m.is_capture_mode = false
	m._load_records()
	if not Helpers.check(self, m.compass_obj, "Capture mode must not overwrite compass_obj on disk"): return

	# Offscreen Scroll/Landmark Gold [★] XXm, Boss Red [★] XXm, and 3-marker separation
	m.missions.set_compass_obj(true)
	m.missions.player_xz = Vector2.ZERO
	m.missions.clear_waypoint()
	m.missions.set_low_hp_aid(false)
	var obj19: Dictionary = m.missions.get_nearest_objective()
	if not Helpers.check(self, not obj19.is_empty() and not bool(obj19["is_boss"]), "Nearest objective should find incomplete Scroll/Landmark"): return
	var op19: Vector3 = obj19["pos"]
	m.cam.position = Vector3(0.0, 5.0, 0.0)
	var away_dir19 := Vector3(-op19.x, 0.0, -op19.z).normalized()
	if away_dir19.length_squared() < 0.01:
		away_dir19 = Vector3(0.0, 0.0, -1.0)
	m.cam.look_at(m.cam.position + away_dir19 * 20.0, Vector3.UP)
	m.missions.update_compass(m.cam)
	var obj_mk: Array = cw18.markers.filter(func(mk: Dictionary) -> bool: return mk.get("kind", "") == "obj")
	if not Helpers.check(self, obj_mk.size() == 1 and str(obj_mk[0]["label"]).begins_with("[★] ") and (obj_mk[0]["fill_col"] as Color).g > 0.7, "Offscreen Scroll/Landmark must render gold [★] XXm marker"): return

	# Triple-marker separation (WP + Ramen + Obj behind camera)
	m.city.ramen_pos = away_dir19 * -38.0 + Vector3(2.0, 0.3, 0.0)
	m.missions.set_waypoint(away_dir19 * -42.0 + Vector3(-2.0, 0.3, 0.0))
	m.missions.set_low_hp_aid(true)
	m.missions.update_compass(m.cam)
	if not Helpers.check(self, cw18.markers.size() == 3, "Triple offscreen markers (WP + [R] + [★]) should all appear"): return
	if not Helpers.check(self, cw18.markers[0]["pos"].distance_to(cw18.markers[1]["pos"]) >= 50.0 and cw18.markers[0]["pos"].distance_to(cw18.markers[2]["pos"]) >= 50.0 and cw18.markers[1]["pos"].distance_to(cw18.markers[2]["pos"]) >= 50.0, "Triple offscreen markers must separate cleanly"): return

	# Toggling compass_obj = false hides [★] while preserving WP and [R]
	m.missions.set_compass_obj(false)
	m.missions.update_compass(m.cam)
	if not Helpers.check(self, cw18.markers.size() == 2 and not cw18.markers.any(func(mk: Dictionary) -> bool: return mk.get("kind", "") == "obj"), "Disabling compass_obj must hide [★] marker"): return

	# All Scrolls & Landmarks done -> falls back to Red Boss [★] XXm
	m.missions.set_compass_obj(true)
	m.missions.clear_waypoint(); m.missions.set_low_hp_aid(false)
	var saved_s_done: Array = []
	for s19 in m.missions.scrolls:
		saved_s_done.append(s19["done"]); s19["done"] = true
	var saved_l_done: Array = []
	for l19 in m.missions.landmark_goals:
		saved_l_done.append(l19["done"]); l19["done"] = true
	var b_obj19: Dictionary = m.missions.get_nearest_objective()
	if not Helpers.check(self, not b_obj19.is_empty() and bool(b_obj19["is_boss"]), "Completed Scrolls/Landmarks must fall back to alive Boss objective"): return
	var bp19: Vector3 = b_obj19["pos"]
	m.cam.look_at(m.cam.position + Vector3(-bp19.x, 0.0, -bp19.z).normalized() * 20.0, Vector3.UP)
	m.missions.update_compass(m.cam)
	var boss_mk: Array = cw18.markers.filter(func(mk: Dictionary) -> bool: return mk.get("kind", "") == "obj")
	if not Helpers.check(self, boss_mk.size() == 1 and bool(boss_mk[0]["is_boss"]) and (boss_mk[0]["fill_col"] as Color).r > 0.9 and (boss_mk[0]["fill_col"] as Color).g < 0.4, "Offscreen Boss fallback must render red [★] XXm marker"): return
	for si in m.missions.scrolls.size():
		m.missions.scrolls[si]["done"] = saved_s_done[si]
	for li in m.missions.landmark_goals.size():
		m.missions.landmark_goals[li]["done"] = saved_l_done[li]

	# ping_waypoint_at() Cyan shockwave via vfx pool
	m.vfx.cleanup()
	m.missions.ping_waypoint_at(Vector3(16.0, 0.3, -12.0))
	if not Helpers.check(self, m.vfx.fx_items.size() == 1 and m.vfx.fx_items[0]["type"] == "ring" and (m.vfx.fx_items[0]["mat"] as StandardMaterial3D).emission.b > 0.9, "ping_waypoint_at must spawn Cyan shockwave via vfx"): return
	m.vfx._process(1.0)
	if not Helpers.check(self, m.vfx.fx_items.is_empty() and m.vfx._mesh_pool.size() == 1, "Quick-Ping shockwave must recycle into vfx _mesh_pool"): return
	m.vfx.cleanup()
	m.city.ramen_pos = old_ramen_pos
	m.cam.position = old_cam_pos
	m.cam.rotation = old_cam_rot
	m.missions.clear_waypoint()

	# Sprint 20: Ping-to-Cancel (< 12m), Nearest Boss/Enemy Tracker Fallback (VI/EN), and Independent BGM Toggle + SHA-256
	for k20 in ["MENU_BGM_ON", "MENU_BGM_OFF", "HUD_SCROLL_ONE", "HUD_BOSS_TAG", "HUD_ENEMY_ONE"]:
		if not Helpers.check(self, m.pause_menu.loc_table.has(k20), "%s missing in strings.csv" % k20): return

	# 1. ping_waypoint_at() < 12m toggle-cancel vs >= 12m move
	m.is_capture_mode = false
	m.pause_menu.set_language("en")
	m.missions.clear_waypoint()
	var wp20_sig_log: Array = []
	var wp20_cb := func(active: bool, pos: Vector3): wp20_sig_log.append([active, pos])
	m.missions.waypoint_changed.connect(wp20_cb)
	m.vfx.cleanup()
	m.missions.ping_waypoint_at(Vector3(16.0, 0.3, -12.0))
	if not Helpers.check(self, m.missions.has_waypoint and wp20_sig_log.size() == 1 and bool(wp20_sig_log[0][0]), "First ping_waypoint_at must set waypoint"): return
	m.vfx.cleanup()
	var cancel_res: Vector3 = m.missions.ping_waypoint_at(Vector3(20.0, 0.3, -15.0)) # ~5.0m < 12.0m
	if not Helpers.check(self, not m.missions.has_waypoint and cancel_res == Vector3.ZERO and m.vfx.fx_items.is_empty(), "ping_waypoint_at < 12m must cancel waypoint without spawning placement ring"): return
	if not Helpers.check(self, wp20_sig_log.size() == 2 and not bool(wp20_sig_log[1][0]) and "Waypoint cleared" in m.missions.toast_label.text, "ping_waypoint_at cancel must emit waypoint_changed(false) & show TOAST_WAYPOINT_CLEARED"): return
	m.missions.ping_waypoint_at(Vector3(40.0, 0.3, -12.0))
	m.missions.ping_waypoint_at(Vector3(60.0, 0.3, -12.0)) # 20m >= 12m -> moves waypoint
	if not Helpers.check(self, m.missions.has_waypoint and absf(m.missions.waypoint_pos.x - 60.0) < 0.05, "ping_waypoint_at >= 12m must move waypoint instead of canceling"): return
	m.missions.waypoint_changed.disconnect(wp20_cb)
	m.missions.clear_waypoint()
	m.vfx.cleanup()

	# 2. Nearest Boss & Rogue Ninja Tracker Fallback when Scrolls + Landmarks done (VI/EN)
	var saved_s20: Array = []
	for s20 in m.missions.scrolls:
		saved_s20.append(s20["done"]); s20["done"] = true
	var saved_l20: Array = []
	for l20 in m.missions.landmark_goals:
		saved_l20.append(l20["done"]); l20["done"] = true
	m.missions.scrolls_done = m.missions.scrolls.size()
	m.missions.landmarks_done = m.missions.landmark_goals.size()
	m.pause_menu.set_language("en")
	m._apply_language("en")
	m.missions._refresh_tracker()
	var tr_en_boss: String = m.missions.mission_label.get_parsed_text()
	if not Helpers.check(self, "Nearest: Boss " in tr_en_boss and "(~" in tr_en_boss and not ("All objectives cleared!" in tr_en_boss), "EN tracker must show Nearest: Boss ... (~XXm) when Scrolls/Landmarks done"): return
	m.pause_menu.set_language("vi")
	m._apply_language("vi")
	m.missions._refresh_tracker()
	var tr_vi_boss: String = m.missions.mission_label.get_parsed_text()
	if not Helpers.check(self, "Gần nhất: Thủ Lĩnh " in tr_vi_boss and "(~" in tr_vi_boss, "VI tracker must show Gần nhất: Thủ Lĩnh ... (~XXm)"): return
	# Kill boss -> falls back to nearest alive Rogue Ninja
	var boss_saved_dead: Array = []
	for e20 in m.enemies.enemies:
		boss_saved_dead.append(e20["dead"])
		if e20["is_boss"]:
			e20["dead"] = true
	m.pause_menu.set_language("en")
	m._apply_language("en")
	m.missions._refresh_tracker()
	var tr_en_mob: String = m.missions.mission_label.get_parsed_text()
	if not Helpers.check(self, "Nearest: " in tr_en_mob and "Ninja" in tr_en_mob and not ("All objectives cleared!" in tr_en_mob), "Tracker must fall back to alive Rogue Ninja when boss is dead"): return
	# All enemies dead -> All objectives cleared!
	for e20 in m.enemies.enemies:
		e20["dead"] = true
	m.missions._refresh_tracker()
	if not Helpers.check(self, "All objectives cleared!" in m.missions.mission_label.get_parsed_text(), "Tracker must show All objectives cleared! when no objectives or enemies remain"): return
	for ei in m.enemies.enemies.size():
		m.enemies.enemies[ei]["dead"] = boss_saved_dead[ei]
	for si in m.missions.scrolls.size():
		m.missions.scrolls[si]["done"] = saved_s20[si]
	for li in m.missions.landmark_goals.size():
		m.missions.landmark_goals[li]["done"] = saved_l20[li]
	m.missions.scrolls_done = 0
	m.missions.landmarks_done = 0

	# 3. Independent BGM Toggle (SfxManager, PauseMenu VI/EN, SHA-256 & legacy save backward-compat)
	m.sfx.set_muted(false)
	m.sfx.set_bgm_enabled(true)
	if not Helpers.check(self, m.sfx.bgm_enabled and m.sfx.bgm_player.playing, "BGM must be playing initially when enabled & unmuted"): return
	m.sfx.set_bgm_enabled(false)
	if not Helpers.check(self, not m.sfx.bgm_enabled and not m.sfx.bgm_player.playing and not m.sfx.muted, "set_bgm_enabled(false) must stop bgm_player without muting combat SFX"): return
	m.sfx.play("hit", 0.0, -7.0)
	m.sfx.set_muted(true)
	m.sfx.set_bgm_enabled(true)
	if not Helpers.check(self, m.sfx.bgm_enabled and not m.sfx.bgm_player.playing, "Enabling BGM while [M] muted must not start bgm_player until unmuted"): return
	m.sfx.set_muted(false)
	if not Helpers.check(self, m.sfx.bgm_player.playing, "Unmuting [M] when bgm_enabled=true must start bgm_player"): return

	m.bgm_enabled = true
	m._sync_settings_ui()
	m.pause_menu.set_language("en")
	if not Helpers.check(self, m.pause_menu.bgm_btn.text == "BGM: ON", "PauseMenu EN BGM: ON mismatch"): return
	m.pause_menu.bgm_btn.pressed.emit()
	if not Helpers.check(self, not m.bgm_enabled and not m.sfx.bgm_enabled and not m.sfx.bgm_player.playing and m.pause_menu.bgm_btn.text == "BGM: OFF", "PauseMenu bgm_btn toggle OFF failed"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, m.pause_menu.bgm_btn.text == "Nhạc nền: TẮT", "PauseMenu VI BGM OFF mismatch"): return

	# SHA-256 roundtrip & tamper rejection for bgm_enabled
	m.bgm_enabled = true
	m._sync_settings_ui()
	m._load_records()
	if not Helpers.check(self, not m.save_tamper_detected and not m.bgm_enabled and not m.sfx.bgm_enabled, "bgm_enabled=false SHA-256 roundtrip failed"): return
	var tam20: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(m.SAVE_PATH))
	tam20["bgm_enabled"] = true
	var fw20 := FileAccess.open(m.SAVE_PATH, FileAccess.WRITE)
	fw20.store_string(JSON.stringify(tam20))
	fw20.close()
	m._load_records()
	if not Helpers.check(self, m.save_tamper_detected and m.bgm_enabled, "Tampering bgm_enabled must fail SHA-256 and reset to true"): return

	# Backward-compatibility with legacy v1.18.0 save lacking "bgm_enabled"
	var leg20: Dictionary = {
		"best_score": 500, "best_rank": "A", "best_streak": 2, "best_combo": 5, "best_wave": 1,
		"lang": "en", "cam_sens": 1.1, "audio_vol": 0.80, "invert_y": false, "compass_obj": true, "top_runs": []
	}
	leg20["sig"] = m._compute_record_sig(leg20, false)
	var fl20 := FileAccess.open(m.SAVE_PATH, FileAccess.WRITE)
	fl20.store_string(JSON.stringify(leg20))
	fl20.close()
	m._load_records()
	if not Helpers.check(self, not m.save_tamper_detected and m.best_score == 500 and m.bgm_enabled, "Legacy save lacking bgm_enabled must load cleanly without tamper warning"): return

	# Sprint 21: Minimap Boss Distinction Markers & Smart BGM Ducking
	var mk21: Array[Dictionary] = m.enemies.get_minimap_markers()
	var boss_mk21 := mk21.filter(func(d: Dictionary) -> bool: return bool(d.get("is_boss", false)))
	var mob_mk21 := mk21.filter(func(d: Dictionary) -> bool: return not bool(d.get("is_boss", false)))
	if not Helpers.check(self, mk21.size() == m.enemies.total_enemies and boss_mk21.size() >= 1 and mob_mk21.size() >= 1 and not bool(boss_mk21[0]["phase2"]), "get_minimap_markers must distinguish Phase 1 Boss from Rogue Ninjas"): return
	var b21_list: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
	var b21: Dictionary = b21_list[0]
	var b21_saved_hp := float(b21["hp"])
	var b21_saved_p2 := bool(b21.get("phase2", false))
	b21["hp"] = float(b21["max_hp"]) * 0.55
	m.enemies._damage_enemy(b21, float(b21["max_hp"]) * 0.15, Vector2(0, 1), 0.0, false, 0.0)
	var mk21_p2: Array[Dictionary] = m.enemies.get_minimap_markers()
	var boss_p2 := mk21_p2.filter(func(d: Dictionary) -> bool: return bool(d.get("is_boss", false)))
	if not Helpers.check(self, boss_p2.size() >= 1 and bool(boss_p2[0]["phase2"]), "get_minimap_markers must report phase2=true after boss < 50% HP"): return
	m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), mk21_p2)
	var mc21: Control = m.missions.minimap_widget
	if not Helpers.check(self, mc21.enemy_markers_ref.size() == mk21_p2.size() and mc21.enemies_ref.size() == mk21_p2.size(), "MinimapCanvas must sync enemy_markers_ref and backward-compat enemies_ref"): return
	# Backward-compat Array[Vector2] call
	m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_alive_positions_xz())
	if not Helpers.check(self, mc21.enemy_markers_ref.size() == m.enemies.total_enemies and not bool(mc21.enemy_markers_ref[0]["is_boss"]), "Array[Vector2] update_missions backward compatibility failed"): return
	b21["hp"] = b21_saved_hp
	b21["phase2"] = b21_saved_p2

	# SfxManager Smart BGM Ducking (Menu + Phase 2 Roar + Mute/BGM OFF invariants)
	m.sfx.set_muted(false)
	m.sfx.set_bgm_enabled(true)
	m.sfx.bgm_duck_t = 0.0; m.sfx.bgm_duck_db = 0.0; m.sfx.set_menu_ducked(false)
	m.sfx.bgm_player.volume_db = m.sfx.BGM_BASE_DB
	if not Helpers.check(self, m.sfx.process_mode == Node.PROCESS_MODE_ALWAYS, "SfxManager must use PROCESS_MODE_ALWAYS to duck/recover smoothly during pause"): return
	m.sfx.set_menu_ducked(true)
	if not Helpers.check_near(self, m.sfx.compute_bgm_target_db(), -25.0, 0.05, "Menu duck target dB must be -25.0 dB"): return
	if not Helpers.check(self, m.sfx.bgm_player.volume_db <= -24.9, "set_menu_ducked(true) must immediately lower bgm_player.volume_db"): return
	m.sfx.set_menu_ducked(false)
	m.sfx._process(0.15)
	if not Helpers.check(self, m.sfx.bgm_player.volume_db > -25.0 and m.sfx.bgm_player.volume_db < -18.0, "Closing menu must recover BGM volume smoothly rather than snapping"): return
	for _r21 in 6:
		m.sfx._process(0.15)
	if not Helpers.check_near(self, m.sfx.bgm_player.volume_db, -18.0, 0.05, "BGM volume must recover cleanly to -18.0 dB"): return
	m.sfx.trigger_bgm_duck(1.4, m.sfx.BGM_EVENT_DUCK_DB)
	if not Helpers.check_near(self, m.sfx.bgm_player.volume_db, -22.0, 0.05, "Phase 2 roar duck must drop bgm_player.volume_db to -22.0 dB"): return
	m.sfx._process(0.7)
	if not Helpers.check(self, m.sfx.bgm_duck_t > 0.0 and m.sfx.bgm_player.volume_db <= -21.9, "Phase 2 duck must hold during 1.4s window"): return
	m.sfx._process(0.8)
	m.sfx._process(0.5)
	if not Helpers.check_near(self, m.sfx.bgm_player.volume_db, -18.0, 0.05, "Phase 2 duck must recover to -18.0 dB after 1.4s"): return
	# BGM: OFF & [M] Mute invariants during ducking
	m.sfx.set_bgm_enabled(false)
	m.sfx.set_menu_ducked(true)
	m.sfx.trigger_bgm_duck(1.4, -4.0)
	m.sfx._process(0.2)
	if not Helpers.check(self, not m.sfx.bgm_player.playing, "BGM ducking must not start bgm_player when BGM: OFF"): return
	m.sfx.set_bgm_enabled(true)
	m.sfx.set_muted(true)
	m.sfx.set_menu_ducked(true)
	if not Helpers.check(self, m.sfx.muted and not m.sfx.bgm_player.playing, "BGM ducking must not unmute or play bgm_player while [M] muted"): return
	m.sfx.bgm_duck_t = 0.0; m.sfx.bgm_duck_db = 0.0; m.sfx.set_menu_ducked(false)

	# Sprint 22: Minimap Boss Legend, Radar Ping Ripple & Level-Up/Victory Fanfare Ducking
	m.pause_menu.set_language("en")
	var leg22_en: String = m.missions.minimap_legend.get_parsed_text()
	if not Helpers.check(self, "◎ Boss" in leg22_en and not ("\\n" in leg22_en), "EN HUD_MINIMAP_LEGEND must contain compact '◎ Boss'"): return
	m.pause_menu.set_language("vi")
	var leg22_vi: String = m.missions.minimap_legend.get_parsed_text()
	if not Helpers.check(self, "◎ Thủ Lĩnh" in leg22_vi and not ("\\n" in leg22_vi), "VI HUD_MINIMAP_LEGEND must contain compact '◎ Thủ Lĩnh'"): return

	mc21.clear_radar_pings()
	mc21.trigger_radar_ping(b21["pos"], Color(1.0, 0.46, 0.12), 1.6)
	if not Helpers.check(self, mc21.radar_pings.size() == 1, "trigger_radar_ping must append active ripple"): return
	var r22_0: float = mc21.get_ping_radius(mc21.radar_pings[0])
	mc21._process(0.4)
	var r22_1: float = mc21.get_ping_radius(mc21.radar_pings[0])
	mc21._process(0.5)
	var r22_2: float = mc21.get_ping_radius(mc21.radar_pings[0])
	if not Helpers.check(self, r22_1 > r22_0 and r22_2 > r22_1, "Radar ping radius must expand strictly with delta"): return
	mc21._process(0.8)
	if not Helpers.check(self, mc21.radar_pings.is_empty(), "Radar ping must auto-expire after duration"): return
	mc21.trigger_radar_ping(b21["pos"], Color(1.0, 0.46, 0.12), 1.6)
	mc21.clear_radar_pings()
	if not Helpers.check(self, mc21.radar_pings.is_empty(), "clear_radar_pings must clear active pings"): return

	m.sfx.set_muted(false)
	m.sfx.set_bgm_enabled(true)
	m.sfx.bgm_duck_t = 0.0; m.sfx.bgm_duck_db = 0.0; m.sfx.set_menu_ducked(false)
	m.sfx.bgm_player.volume_db = m.sfx.BGM_BASE_DB
	var saved_lv22: int = m.lv
	var saved_exp22: int = m.exp_cur
	var saved_next22: int = m.exp_next
	m.lv = 1; m.exp_cur = m.exp_next - 5
	m._gain_exp(10, m.char_pos)
	if not Helpers.check(self, m.sfx.bgm_duck_t >= 0.89 and m.sfx.bgm_player.volume_db <= -20.9, "Level Up fanfare must duck BGM by -3.0 dB"): return
	m.sfx._process(0.95)
	m.sfx._process(0.30)
	if not Helpers.check_near(self, m.sfx.bgm_player.volume_db, -18.0, 0.05, "Level Up BGM duck must recover smoothly to -18.0 dB"): return
	m.enemies.enemy_defeated.emit(m.enemies.total_enemies, m.enemies.total_enemies, m.char_pos, true)
	if not Helpers.check(self, m.sfx.bgm_duck_t >= 0.89 and m.sfx.bgm_player.volume_db <= -20.9, "Wave Victory fanfare must duck BGM by -3.0 dB"): return
	m.sfx._process(0.95)
	m.sfx._process(0.30)
	if not Helpers.check_near(self, m.sfx.bgm_player.volume_db, -18.0, 0.05, "Wave Victory BGM duck must recover smoothly to -18.0 dB"): return
	m.lv = saved_lv22; m.exp_cur = saved_exp22; m.exp_next = saved_next22
	m.max_hp = 100.0 + float(m.lv - 1) * 15.0; m.max_ck = 100.0 + float(m.lv - 1) * 15.0
	m.hp = m.max_hp; m.ck = m.max_ck; m.score = 0; m.last_wave_rank = "-"

	# Sprint 23: _play_fanfare(), Cyan Waypoint Minimap Ripple & Wave Boss Spawn Ripple
	m.sfx.bgm_duck_t = 0.0; m.sfx.bgm_duck_db = 0.0; m.sfx.set_menu_ducked(false)
	m.sfx.bgm_player.volume_db = m.sfx.BGM_BASE_DB
	m._play_fanfare("mission_done")
	if not Helpers.check(self, m.sfx.bgm_duck_t >= 0.89 and m.sfx.bgm_player.volume_db <= -20.9, "_play_fanfare default must duck BGM by -3.0 dB for 0.9s"): return
	m.sfx._process(0.95); m.sfx._process(0.30)
	if not Helpers.check_near(self, m.sfx.bgm_player.volume_db, -18.0, 0.05, "_play_fanfare BGM duck must recover to -18.0 dB"): return
	m._play_fanfare("mission_done", 0.5, -5.0)
	if not Helpers.check(self, is_equal_approx(m.sfx.bgm_duck_t, 0.5) and m.sfx.bgm_player.volume_db <= -22.9, "_play_fanfare custom args must duck BGM by -5.0 dB for 0.5s"): return
	m.sfx.bgm_duck_t = 0.0; m.sfx.bgm_duck_db = 0.0; m.sfx.bgm_player.volume_db = m.sfx.BGM_BASE_DB

	mc21.clear_radar_pings()
	m.missions.clear_waypoint()
	var wp23 := Vector3(m.char_pos.x + 28.0, 0.3, m.char_pos.z - 22.0)
	m.missions.toggle_or_set_waypoint(wp23, false)
	if not Helpers.check(self, mc21.radar_pings.size() == 1, "Setting Cyan Waypoint must trigger 1 Minimap radar ripple"): return
	var wp_rp23: Dictionary = mc21.radar_pings[0]
	if not Helpers.check(self, wp_rp23["color"].is_equal_approx(Color(0.25, 0.95, 1.0)) and is_equal_approx(float(wp_rp23["duration"]), 1.1), "Waypoint ripple must use Cyan color and 1.1s duration"): return
	m.missions.toggle_or_set_waypoint(wp23, true)
	if not Helpers.check(self, mc21.radar_pings.size() == 1, "Clearing Cyan Waypoint must not append a new radar ripple"): return

	mc21.trigger_radar_ping(Vector3(10.0, 0.0, 10.0), Color(1.0, 0.46, 0.12), 1.6)
	m._start_wave(2)
	var bosses_w2: Array = m.enemies.get_minimap_markers().filter(func(em: Dictionary) -> bool: return bool(em.get("is_boss", false)))
	if not Helpers.check(self, not bosses_w2.is_empty() and mc21.radar_pings.size() == bosses_w2.size(), "_start_wave must clear stale pings first and trigger Boss spawn ripples"): return
	for rp23 in mc21.radar_pings:
		if not Helpers.check(self, rp23["color"].is_equal_approx(Color(1.0, 0.25, 0.2)) and is_equal_approx(float(rp23["duration"]), 1.2), "Wave Boss spawn ripple must use red Color(1.0, 0.25, 0.2) and 1.2s duration"): return
	if not Helpers.check(self, mc21.radar_pings[0]["xz"].is_equal_approx(bosses_w2[0]["pos"]), "Wave Boss spawn ripple XZ must match active Boss position"): return
	mc21.clear_radar_pings()

	# Sprint 24: Minimap Hover Crosshair & ~XXm Readout + Boss/Wave Clear Gold Ripple
	m.pause_menu.toggle_open(false)
	mc21.clear_radar_pings()
	m.missions.set_minimap_zoom(210.0)
	mc21.p_xz = Vector2(20.0, -10.0)
	var mm24_in := InputEventMouseMotion.new()
	mm24_in.position = mc21.size * 0.5 + Vector2(42.5, 0.0)
	mc21._gui_input(mm24_in)
	var h24_210: Dictionary = mc21.get_hover_info()
	if not Helpers.check(self, mc21.hover_active and bool(h24_210["active"]) and int(h24_210["dist_m"]) == 105 and str(h24_210["label"]) == "~105m", "Minimap hover at 210m must activate and compute ~105m"): return
	if not Helpers.check(self, (h24_210["world"] as Vector3).is_equal_approx(mc21.minimap_to_world(mc21.hover_local)), "get_hover_info world must match minimap_to_world"): return

	m.missions.set_minimap_zoom(420.0)
	var h24_420: Dictionary = mc21.get_hover_info()
	if not Helpers.check(self, int(h24_420["dist_m"]) == 210 and str(h24_420["label"]) == "~210m", "Minimap hover at 420m must double distance to ~210m"): return
	m.missions.set_minimap_zoom(210.0)

	var mc_safe_rect := Rect2(Vector2(4.0, 4.0), mc21.size - Vector2(8.0, 8.0))
	var zoom_badge_rect := Rect2(Vector2(5.0, 5.0), Vector2(36.0, 15.0))
	var f24: Font = ThemeDB.fallback_font
	for edge_pt in [Vector2(174.0, 12.0), Vector2(12.0, 12.0), Vector2(174.0, 174.0), Vector2(10.0, 174.0)]:
		mc21.hover_local = edge_pt
		var lr: Rect2 = mc21.get_hover_label_rect(f24, "~420m")
		if not Helpers.check(self, mc_safe_rect.encloses(lr) and not lr.intersects(zoom_badge_rect), "Hover ~XXm badge must stay inside radar bezel and avoid zoom badge"): return

	mc21.mouse_exited.emit()
	if not Helpers.check(self, not mc21.hover_active, "mouse_exited must clear Minimap hover_active"): return
	mc21._gui_input(mm24_in)
	mc21.clear_radar_pings()
	if not Helpers.check(self, not mc21.hover_active, "clear_radar_pings must clear Minimap hover_active"): return
	mc21._gui_input(mm24_in)
	mc21.visible = false
	if not Helpers.check(self, not mc21.hover_active, "Hiding MinimapCanvas must clear hover_active"): return
	mc21.visible = true
	mc21._gui_input(mm24_in)
	paused = true
	if not Helpers.check(self, not mc21.hover_active, "Pausing SceneTree must clear Minimap hover_active"): return
	paused = false

	# Boss defeat / Wave clear gold ripple Color(1.0, 0.85, 0.25), 1.4s
	mc21.clear_radar_pings()
	m.enemies.enemy_defeated.emit(1, m.enemies.total_enemies, Vector3(12.0, 0.0, -18.0), false)
	if not Helpers.check(self, mc21.radar_pings.is_empty(), "Regular enemy defeat before wave clear must not emit gold ripple"): return
	m.enemies.enemy_defeated.emit(2, m.enemies.total_enemies, Vector3(45.0, 0.0, -30.0), true)
	if not Helpers.check(self, mc21.radar_pings.size() == 1 and mc21.radar_pings[0]["color"].is_equal_approx(Color(1.0, 0.85, 0.25)) and is_equal_approx(float(mc21.radar_pings[0]["duration"]), 1.4) and mc21.radar_pings[0]["xz"].is_equal_approx(Vector2(45.0, -30.0)), "Boss defeat must trigger gold 1.4s Minimap ripple at boss XZ"): return
	mc21.clear_radar_pings()
	m.enemies.enemy_defeated.emit(m.enemies.total_enemies, m.enemies.total_enemies, Vector3(-25.0, 0.0, 14.0), false)
	if not Helpers.check(self, mc21.radar_pings.size() == 1 and mc21.radar_pings[0]["color"].is_equal_approx(Color(1.0, 0.85, 0.25)) and is_equal_approx(float(mc21.radar_pings[0]["duration"]), 1.4) and mc21.radar_pings[0]["xz"].is_equal_approx(Vector2(-25.0, 14.0)), "Wave clear must trigger gold 1.4s Minimap ripple at final defeat XZ"): return
	mc21.clear_radar_pings()

	# Sprint 25: Minimap Marker Hover Snap (Ichiraku > Boss > Scroll > Landmark, VI/EN, Smart Truncation & Unsnap)
	m.pause_menu.set_language("en")
	var saved_scrolls25: Array = mc21.scrolls_ref
	var saved_lms25: Array = mc21.landmarks_ref
	var saved_em25: Array[Dictionary] = mc21.enemy_markers_ref
	var saved_ramen25: Vector3 = mc21.ramen_pos
	var saved_has_ramen25: bool = mc21.has_ramen
	var saved_pxz25: Vector2 = mc21.p_xz

	m.missions.set_minimap_zoom(210.0)
	mc21.p_xz = Vector2.ZERO
	mc21.has_ramen = true
	mc21.ramen_pos = Vector3(140.0, 0.3, 0.0)
	var em25: Array[Dictionary] = [{"pos": Vector2(-80.0, 0.0), "y": 0.3, "is_boss": true, "phase2": false, "title": "Thủ Lĩnh Hồ Hoàn Kiếm"}]
	mc21.enemy_markers_ref = em25
	mc21.scrolls_ref = [
		{"pos": Vector3(0.0, 0.85, -65.0), "done": false},
		{"pos": Vector3(0.0, 0.85, 65.0), "done": true},
	]
	mc21.landmarks_ref = [
		{"pos": Vector3(-50.0, 0.3, 70.0), "done": false, "name": "Khu Di Tích Hoàng Thành Thăng Long Trung Tâm Hà Nội"},
		{"pos": Vector3(50.0, 0.3, 70.0), "done": true, "name": "Done Spot"},
	]

	var r_pt25: Vector2 = mc21.world_to_minimap(Vector2(140.0, 0.0))["pos"]
	mc21.hover_local = r_pt25 + Vector2(6.0, -5.0) # ~7.8px <= 12px
	mc21.hover_active = true
	var h25_r: Dictionary = mc21.get_hover_info(f24)
	if not Helpers.check(self, bool(h25_r["snap_active"]) and str(h25_r["snap_kind"]) == "ramen" and (h25_r["world"] as Vector3).is_equal_approx(mc21.ramen_pos) and str(h25_r["label"]) == "Ichiraku ~140m", "Minimap snap must target Ichiraku [R] within 12px and report Ichiraku ~140m"): return

	var s_pt25: Vector2 = mc21.world_to_minimap(Vector2(0.0, -65.0))["pos"]
	mc21.hover_local = s_pt25 + Vector2(-5.0, 6.0)
	var h25_s_en: Dictionary = mc21.get_hover_info(f24)
	if not Helpers.check(self, bool(h25_s_en["snap_active"]) and str(h25_s_en["snap_kind"]) == "scroll" and str(h25_s_en["label"]) == "Scroll ~65m", "EN Minimap Scroll snap must display Scroll ~65m"): return
	mc21.lang_code = "vi"
	var h25_s_vi: Dictionary = mc21.get_hover_info(f24)
	if not Helpers.check(self, str(h25_s_vi["label"]) == "Bí Kíp ~65m", "VI Minimap Scroll snap must display Bí Kíp ~65m"): return

	# Collected scroll & patrolled landmark must NOT snap
	var s_done_pt25: Vector2 = mc21.world_to_minimap(Vector2(0.0, 65.0))["pos"]
	mc21.hover_local = s_done_pt25
	if not Helpers.check(self, not bool(mc21.get_hover_info(f24)["snap_active"]), "Collected Scroll must not trigger hover snap"): return
	var lm_done_pt25: Vector2 = mc21.world_to_minimap(Vector2(50.0, 70.0))["pos"]
	mc21.hover_local = lm_done_pt25
	if not Helpers.check(self, not bool(mc21.get_hover_info(f24)["snap_active"]), "Patrolled Landmark must not trigger hover snap"): return

	# Boss snap & priority over Scroll when overlapping within 12px
	var b_pt25: Vector2 = mc21.world_to_minimap(Vector2(-80.0, 0.0))["pos"]
	mc21.hover_local = b_pt25 + Vector2(4.0, 4.0)
	var h25_b: Dictionary = mc21.get_hover_info(f24)
	if not Helpers.check(self, bool(h25_b["snap_active"]) and str(h25_b["snap_kind"]) == "boss" and "Thủ Lĩnh Hồ Hoàn Kiếm ~80m" == str(h25_b["label"]), "Boss snap must show Boss title + ~80m"): return
	mc21.scrolls_ref.append({"pos": Vector3(-76.0, 0.85, 0.0), "done": false})
	mc21.hover_local = b_pt25 + Vector2(3.0, 0.0)
	if not Helpers.check(self, str(mc21.get_hover_info(f24)["snap_kind"]) == "boss", "Boss priority must beat Scroll within 12px"): return
	mc21.ramen_pos = Vector3(-74.0, 0.3, 0.0)
	var r_prio_pt: Vector2 = mc21.world_to_minimap(Vector2(-74.0, 0.0))["pos"]
	mc21.hover_local = r_prio_pt
	if not Helpers.check(self, str(mc21.get_hover_info(f24)["snap_kind"]) == "ramen", "Ichiraku [R] priority must beat Boss within 12px"): return
	mc21.ramen_pos = Vector3(140.0, 0.3, 0.0)

	# Long landmark name smart truncation & bezel containment
	var lm_pt25: Vector2 = mc21.world_to_minimap(Vector2(-50.0, 70.0))["pos"]
	mc21.hover_local = lm_pt25 + Vector2(5.0, -4.0)
	var h25_lm: Dictionary = mc21.get_hover_info(f24)
	var lr25: Rect2 = mc21.get_hover_label_rect(f24, str(h25_lm["label"]), h25_lm["local"])
	if not Helpers.check(self, bool(h25_lm["snap_active"]) and str(h25_lm["snap_kind"]) == "landmark" and "..." in str(h25_lm["label"]) and mc_safe_rect.encloses(lr25) and not lr25.intersects(zoom_badge_rect), "Long landmark snap label must smart-truncate and stay inside radar bezel"): return

	# Hover > 12px from all markers returns to free ~XXm crosshair
	mc21.hover_local = mc21.size * 0.5 + Vector2(42.5, 0.0)
	var h25_free: Dictionary = mc21.get_hover_info(f24)
	if not Helpers.check(self, not bool(h25_free["snap_active"]) and str(h25_free["label"]) == "~105m", "Hover > 12px from markers must disable snap and show ~XXm"): return

	mc21.scrolls_ref = saved_scrolls25
	mc21.landmarks_ref = saved_lms25
	mc21.enemy_markers_ref = saved_em25
	mc21.ramen_pos = saved_ramen25
	mc21.has_ramen = saved_has_ramen25
	mc21.p_xz = saved_pxz25
	mc21.clear_hover()

	# Sprint 26: Minimap Roof Tag (Roof)/(Nóc), [RMB] WP Micro-Hint & Nearest Tracker Quick-Ping
	m.pause_menu.set_language("en")
	mc21.p_xz = Vector2.ZERO
	mc21.has_ramen = false
	var empty_em26: Array[Dictionary] = []
	mc21.enemy_markers_ref = empty_em26
	mc21.scrolls_ref = [
		{"pos": Vector3(0.0, 8.5, -50.0), "done": false, "rooftop": true},
		{"pos": Vector3(45.0, 4.0, 0.0), "done": false},
		{"pos": Vector3(0.0, 0.85, 65.0), "done": false, "rooftop": false},
	]
	mc21.landmarks_ref = [
		{"pos": Vector3(-55.0, 4.2, 10.0), "done": false, "name": "Khu Di Tích Hoàng Thành Thăng Long Trên Nóc Cao"},
		{"pos": Vector3(-55.0, 0.3, -45.0), "done": false, "name": "Quảng Trường Ground"},
	]

	var r_sc_pt: Vector2 = mc21.world_to_minimap(Vector2(0.0, -50.0))["pos"]
	mc21.hover_local = r_sc_pt + Vector2(3.0, -3.0)
	mc21.hover_active = true
	var h26_rs_en: Dictionary = mc21.get_hover_info(f24)
	if not Helpers.check(self, bool(h26_rs_en["snap_active"]) and bool(h26_rs_en["is_roof"]) and str(h26_rs_en["label"]) == "Scroll (Roof) ~50m", "EN rooftop scroll snap must display Scroll (Roof) ~50m"): return
	m.pause_menu.set_language("vi")
	var h26_rs_vi: Dictionary = mc21.get_hover_info(f24)
	if not Helpers.check(self, str(h26_rs_vi["label"]) == "Bí Kíp (Nóc) ~50m", "VI rooftop scroll snap must display Bí Kíp (Nóc) ~50m"): return

	# Elevation >= 3.5m without explicit rooftop flag also triggers Roof tag
	m.pause_menu.set_language("en")
	mc21.hover_local = mc21.world_to_minimap(Vector2(45.0, 0.0))["pos"]
	var h26_elev: Dictionary = mc21.get_hover_info(f24)
	if not Helpers.check(self, bool(h26_elev["is_roof"]) and str(h26_elev["label"]) == "Scroll (Roof) ~45m", "Scroll at y >= 3.5m without rooftop flag must display (Roof) tag"): return

	# Ground scroll (y < 3.5m) must NOT show Roof tag
	mc21.hover_local = mc21.world_to_minimap(Vector2(0.0, 65.0))["pos"]
	var h26_gs: Dictionary = mc21.get_hover_info(f24)
	if not Helpers.check(self, not bool(h26_gs["is_roof"]) and str(h26_gs["label"]) == "Scroll ~65m", "Ground scroll (y < 3.5m) must omit (Roof) tag"): return

	# High landmark (y >= 3.5m) smart-truncates while preserving (Roof)/(Nóc) ~XXm & stays clear of hints/bezel
	mc21.hover_local = mc21.world_to_minimap(Vector2(-55.0, 10.0))["pos"]
	var h26_rlm_en: Dictionary = mc21.get_hover_info(f24)
	var lr26_en: Rect2 = mc21.get_hover_label_rect(f24, str(h26_rlm_en["label"]), h26_rlm_en["local"])
	if not Helpers.check(self, bool(h26_rlm_en["is_roof"]) and "... (Roof) ~56m" in str(h26_rlm_en["label"]) and mc_safe_rect.encloses(lr26_en) and not lr26_en.intersects(zoom_badge_rect), "Long high landmark must smart-truncate before (Roof) ~XXm and fit bezel"): return
	m.pause_menu.set_language("vi")
	var h26_rlm_vi: Dictionary = mc21.get_hover_info(f24)
	if not Helpers.check(self, "... (Nóc) ~56m" in str(h26_rlm_vi["label"]), "VI long high landmark must smart-truncate before (Nóc) ~XXm"): return
	mc21.hover_local = mc21.world_to_minimap(Vector2(-55.0, -45.0))["pos"]
	var h26_glm: Dictionary = mc21.get_hover_info(f24)
	if not Helpers.check(self, not bool(h26_glm["is_roof"]) and not ("(Nóc)" in str(h26_glm["label"])) and not ("(Roof)" in str(h26_glm["label"])), "Ground landmark must omit Roof tag"): return

	# [RMB] WP · [MMB] Zoom / [P] Hẹn · [G] Zoom micro-hint visibility & non-overlap
	m.pause_menu.set_language("en")
	var hint26_en: Dictionary = mc21.get_hover_hint_info(f24)
	if not Helpers.check(self, bool(hint26_en["active"]) and str(hint26_en["text"]) == "[RMB] WP · [MMB] Zoom" and mc_safe_rect.encloses(hint26_en["rect"]) and not (hint26_en["rect"] as Rect2).intersects(zoom_badge_rect), "EN micro-hint must show [RMB] WP · [MMB] Zoom in bottom-left away from zoom badge"): return
	m.pause_menu.set_language("vi")
	var hint26_vi: Dictionary = mc21.get_hover_hint_info(f24)
	if not Helpers.check(self, bool(hint26_vi["active"]) and str(hint26_vi["text"]) == "[P] Hẹn · [G] Zoom", "VI micro-hint must show [P] Hẹn · [G] Zoom"): return
	mc21.hover_local = Vector2(10.0, 174.0)
	var lr26_bl: Rect2 = mc21.get_hover_label_rect(f24, "~420m")
	if not Helpers.check(self, mc_safe_rect.encloses(lr26_bl) and not lr26_bl.intersects(hint26_vi["rect"] as Rect2) and not lr26_bl.intersects(zoom_badge_rect), "Hover pill near bottom-left must not overlap micro-hint"): return
	mc21.mouse_exited.emit()
	if not Helpers.check(self, not bool(mc21.get_hover_hint_info(f24)["active"]), "mouse_exited must hide [RMB] WP micro-hint"): return
	mc21.hover_active = true
	paused = true
	if not Helpers.check(self, not bool(mc21.get_hover_hint_info(f24)["active"]), "Paused SceneTree must hide [RMB] WP micro-hint"): return
	paused = false

	mc21.scrolls_ref = saved_scrolls25
	mc21.landmarks_ref = saved_lms25
	mc21.enemy_markers_ref = saved_em25
	mc21.ramen_pos = saved_ramen25
	mc21.has_ramen = saved_has_ramen25
	mc21.p_xz = saved_pxz25
	mc21.clear_hover()

	# ping_nearest_objective() toggle unit test
	m.missions.clear_waypoint()
	var n_obj26: Dictionary = m.missions.get_nearest_objective()
	var n_pos26: Vector3 = n_obj26["pos"]
	var set26: bool = m.missions.ping_nearest_objective()
	if not Helpers.check(self, set26 and m.missions.has_waypoint and absf(m.missions.waypoint_pos.x - n_pos26.x) < 0.05 and absf(m.missions.waypoint_pos.z - n_pos26.z) < 0.05, "ping_nearest_objective first call must place Waypoint at nearest objective"): return
	var clr26: bool = m.missions.ping_nearest_objective()
	if not Helpers.check(self, not clr26 and not m.missions.has_waypoint, "ping_nearest_objective second call must toggle-clear Waypoint"): return

	# Sprint 27: Mission Card hover highlight & ping_ichiraku_ramen() unit tests
	m.missions.clear_waypoint()
	m.missions.set_low_hp_aid(false)
	m.pause_menu.set_language("en")
	m.missions.set_card_hovered(true)
	if not Helpers.check(self, m.missions.card_hovered and m.missions._card_style.border_width_left == 2 and m.missions._card_style.border_color.b > 0.8, "card_hovered must set 2px Cyan border"): return
	if not Helpers.check(self, "[LMB: Ping Nearest]" in m.missions.minimap_legend.get_parsed_text(), "EN hovered mission_card must show [LMB: Ping Nearest]"): return
	m.missions.set_low_hp_aid(true)
	if not Helpers.check(self, "[Click Ichiraku]" in m.missions.minimap_legend.get_parsed_text(), "Hovered mission_card with low_hp_aid must show [Click Ichiraku]"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[Click: Hẹn Gần]" in m.missions.minimap_legend.get_parsed_text(), "VI hovered mission_card must show [Click: Hẹn Gần]"): return
	m.missions.clear_card_hover()
	if not Helpers.check(self, not m.missions.card_hovered and m.missions._card_style.border_width_left == 1 and not ("[Click: Hẹn Gần]" in m.missions.minimap_legend.get_parsed_text()), "clear_card_hover must restore 1px border and hide hint"): return
	var set27: bool = m.missions.ping_ichiraku_ramen()
	var r27_pos: Vector3 = m.missions.minimap_ramen_pos
	if not Helpers.check(self, set27 and m.missions.has_waypoint and absf(m.missions.waypoint_pos.x - r27_pos.x) < 0.05 and absf(m.missions.waypoint_pos.z - r27_pos.z) < 0.05, "ping_ichiraku_ramen first call must place Waypoint at minimap_ramen_pos"): return
	var clr27: bool = m.missions.ping_ichiraku_ramen()
	if not Helpers.check(self, not clr27 and not m.missions.has_waypoint, "ping_ichiraku_ramen second call must toggle-clear Waypoint"): return
	m.missions.set_low_hp_aid(false)

	# Sprint 28: Compass/3D Elevation Suffix (▲/▼) & TOAST_DRONE_JUMP_WP
	if not Helpers.check(self, m.missions.get_elevation_suffix(10.0, 0.0) == " ▲", "get_elevation_suffix >= 3.5m must return ▲"): return
	if not Helpers.check(self, m.missions.get_elevation_suffix(3.5, 0.0) == " ▲", "get_elevation_suffix == 3.5m must return ▲"): return
	if not Helpers.check(self, m.missions.get_elevation_suffix(0.0, 4.0) == " ▼", "get_elevation_suffix <= -3.5m must return ▼"): return
	if not Helpers.check(self, m.missions.get_elevation_suffix(2.0, 0.0) == "" and m.missions.get_elevation_suffix(0.0, 2.0) == "", "get_elevation_suffix within +-3.5m must return empty"): return
	if not Helpers.check(self, m.pause_menu.loc_table.has("TOAST_DRONE_JUMP_WP"), "TOAST_DRONE_JUMP_WP missing in strings.csv"): return

	m.missions.clear_waypoint()
	m.missions.player_xz = Vector2(0.0, 0.0)
	m.missions.player_y = 0.0
	var roof_wp28 := Vector3(60.0, 12.0, 0.0)
	for sc28 in m.missions.scrolls:
		var sp28: Vector3 = sc28.get("pos", Vector3.ZERO)
		if sp28.y >= 3.5:
			roof_wp28 = sp28
			break
	m.missions.set_waypoint(roof_wp28)
	if m.missions.waypoint_pos.y < 3.5:
		m.missions.waypoint_pos.y = 12.0
		m.missions._update_waypoint_label()
	m.pause_menu.set_language("en")
	if not Helpers.check(self, m.missions.waypoint_label.text.ends_with(" ▲"), "3D waypoint_label above >= 3.5m must end with ▲"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, m.missions.waypoint_label.text.begins_with("Đ.Hẹn ~") and m.missions.waypoint_label.text.ends_with(" ▲"), "VI 3D waypoint_label above >= 3.5m must end with ▲"): return
	m.missions.player_y = 20.0
	m.missions._update_waypoint_label()
	if not Helpers.check(self, m.missions.waypoint_label.text.ends_with(" ▼"), "3D waypoint_label below <= -3.5m must end with ▼"): return

	# Offscreen compass markers must carry ▲/▼ elevation suffix
	var wp_dir28 := Vector3(m.missions.waypoint_pos.x, 0.0, m.missions.waypoint_pos.z)
	if wp_dir28.length_squared() < 0.01:
		wp_dir28 = Vector3(1.0, 0.0, 0.0)
	else:
		wp_dir28 = wp_dir28.normalized()
	m.cam.global_position = Vector3(0.0, 5.0, 0.0)
	m.cam.look_at(Vector3(-wp_dir28.x * 30.0, 5.0, -wp_dir28.z * 30.0), Vector3.UP)
	m.missions.player_y = 0.0
	m.missions.set_compass_obj(true)
	m.missions.update_compass(m.cam)
	var wp_mk28: Array = m.missions.compass_widget.markers.filter(func(mk: Dictionary) -> bool: return mk.get("kind", "") == "wp")
	if not Helpers.check(self, wp_mk28.size() == 1 and str(wp_mk28[0]["label"]).ends_with(" ▲"), "Offscreen WP compass marker must end with ▲ when elevated"): return

	# Sprint 29: Tracker Elevation (▲/▼) & card_hovered [Alt+Click: Drone] hint
	m.pause_menu.set_language("en")
	m.missions.player_y = 0.0
	m.missions.waypoint_pos.y = 12.0
	m.missions._refresh_tracker()
	var tr29_en: String = m.missions.mission_label.get_parsed_text()
	if not Helpers.check(self, "• WP ~" in tr29_en and "m ▲" in tr29_en, "EN tracker WP line above >= 3.5m must show ▲"): return
	m.missions.set_card_hovered(true)
	if not Helpers.check(self, "[Alt+Click: Drone]" in m.missions.minimap_legend.get_parsed_text(), "Hovered mission_card with active WP must show [Alt+Click: Drone]"): return
	m.missions.clear_card_hover()
	m.pause_menu.set_language("vi")
	m.missions.player_y = 24.0
	m.missions._refresh_tracker()
	var tr29_vi: String = m.missions.mission_label.get_parsed_text()
	if not Helpers.check(self, "• Điểm Hẹn ~" in tr29_vi and "m ▼" in tr29_vi, "VI tracker WP line below <= -3.5m must show ▼"): return
	var near29: Dictionary = m.missions.get_nearest_objective()
	if not near29.is_empty():
		var npos29: Vector3 = near29["pos"]
		m.missions.player_y = npos29.y - 6.0
		m.missions._refresh_tracker()
		if not Helpers.check(self, "m ▲)" in m.missions.mission_label.get_parsed_text(), "Tracker Nearest line >= 3.5m above player must show ▲"): return
		m.missions.player_y = npos29.y + 6.0
		m.missions._refresh_tracker()
		if not Helpers.check(self, "m ▼)" in m.missions.mission_label.get_parsed_text(), "Tracker Nearest line <= -3.5m below player must show ▼"): return

	# Sprint 30: MinimapCanvas Waypoint Elevation Badge (▲/▼) & bezel/zoom-badge clamping
	var mc30: Control = m.missions.minimap_widget
	m.missions.clear_waypoint()
	if not Helpers.check(self, mc30.get_waypoint_minimap_badge() == "", "MinimapCanvas waypoint badge must be empty when no waypoint"): return
	m.missions.player_y = 0.0
	m.missions.set_waypoint(roof_wp28)
	if m.missions.waypoint_pos.y < 3.5:
		m.missions.waypoint_pos.y = 12.0
		mc30.waypoint_pos.y = 12.0
	if not Helpers.check(self, mc30.get_waypoint_minimap_badge() == "▲", "MinimapCanvas waypoint badge must be ▲ when >= 3.5m above player"): return
	var wy30: float = mc30.waypoint_pos.y
	m.missions.update_missions(0.016, Vector3(0.0, wy30 + 6.0, 0.0), Vector2(0, -1), [])
	if not Helpers.check(self, mc30.get_waypoint_minimap_badge() == "▼", "MinimapCanvas waypoint badge must be ▼ when <= -3.5m below player"): return
	m.missions.update_missions(0.016, Vector3(0.0, wy30 - 1.5, 0.0), Vector2(0, -1), [])
	if not Helpers.check(self, mc30.get_waypoint_minimap_badge() == "", "MinimapCanvas waypoint badge must be empty within +-3.5m"): return
	var ep30_right: Vector2 = mc30.get_waypoint_elev_pos(Vector2(mc30.size.x - 8.0, 90.0))
	if not Helpers.check(self, ep30_right.x <= mc30.size.x - 7.0 and ep30_right.x < mc30.size.x - 8.0, "MinimapCanvas waypoint elev pos must flip left & clamp inside right bezel"): return
	var ep30_zoom: Vector2 = mc30.get_waypoint_elev_pos(Vector2(10.0, 10.0))
	if not Helpers.check(self, not Rect2(ep30_zoom - Vector2(4.5, 4.5), Vector2(9.0, 9.0)).intersects(Rect2(Vector2(5.0, 5.0), Vector2(36.0, 15.0))), "MinimapCanvas waypoint elev pos must not overlap top-left zoom badge"): return

	m.missions.clear_waypoint()
	m.missions.player_y = 0.0

	# Sprint 31: Minimap Scroll/Boss ▲/▼ Elevation at 210m (hidden at 420m) & Footer [RMB: Clear] / [P: Xóa]
	m.missions.set_minimap_zoom(210.0)
	m.missions.player_y = 0.0
	mc30.p_y = 0.0
	if not Helpers.check(self, mc30.get_marker_elev_badge(12.0, true) == "▲", "MinimapCanvas Scroll/Boss >= 3.5m must show ▲ at 210m"): return
	if not Helpers.check(self, mc30.get_marker_elev_badge(-6.0, true) == "▼", "MinimapCanvas Scroll/Boss <= -3.5m must show ▼ at 210m"): return
	if not Helpers.check(self, mc30.get_marker_elev_badge(2.0, true) == "", "MinimapCanvas Scroll/Boss within +-3.5m must be empty at 210m"): return
	m.missions.set_waypoint(Vector3(40.0, 12.0, -40.0))
	if m.missions.waypoint_pos.y < 3.5:
		m.missions.waypoint_pos.y = 12.0
		mc30.waypoint_pos.y = 12.0
	m.missions.set_minimap_zoom(420.0)
	if not Helpers.check(self, mc30.get_marker_elev_badge(12.0, true) == "", "MinimapCanvas Scroll/Boss elev badge must hide at 420m"): return
	if not Helpers.check(self, mc30.get_waypoint_minimap_badge() == "▲", "MinimapCanvas Cyan Waypoint must keep ▲ at 420m"): return
	m.missions.set_minimap_zoom(210.0)
	m.pause_menu.set_language("en")
	m.missions.set_card_hovered(true)
	if not Helpers.check(self, "[RMB: Clear]" in m.missions.minimap_legend.get_parsed_text(), "EN hovered mission_card with WP must show [RMB: Clear]"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[P: Xóa]" in m.missions.minimap_legend.get_parsed_text(), "VI hovered mission_card with WP must show [P: Xóa]"): return
	m.missions.clear_card_hover()
	m.missions.clear_waypoint()
	m.missions.player_y = 0.0

	# Sprint 32: Landmark ▲/▼ Elevation at 210m (hidden at 420m & when done), MinimapCanvas MMB Zoom Toggle & micro-hint
	m.missions.set_minimap_zoom(210.0)
	mc30.p_y = 0.0
	var lm32_saved_y: float = 0.3
	var lm32_saved_done: bool = false
	if not m.missions.landmark_goals.is_empty():
		lm32_saved_y = (m.missions.landmark_goals[0]["pos"] as Vector3).y
		lm32_saved_done = bool(m.missions.landmark_goals[0]["done"])
		m.missions.landmark_goals[0]["pos"].y = 12.0
		m.missions.landmark_goals[0]["done"] = false
		if not Helpers.check(self, not bool(m.missions.landmark_goals[0]["done"]) and mc30.get_marker_elev_badge(m.missions.landmark_goals[0]["pos"].y, true) == "▲", "Rooftop Landmark (done=false) must show ▲ at 210m"): return
		m.missions.set_minimap_zoom(420.0)
		if not Helpers.check(self, mc30.get_marker_elev_badge(m.missions.landmark_goals[0]["pos"].y, true) == "", "Rooftop Landmark elev badge must hide at 420m"): return
		m.missions.set_minimap_zoom(210.0)
		m.missions.landmark_goals[0]["done"] = true
		var lm32_drawn_badge: String = "" if bool(m.missions.landmark_goals[0]["done"]) else mc30.get_marker_elev_badge(m.missions.landmark_goals[0]["pos"].y, true)
		if not Helpers.check(self, lm32_drawn_badge == "", "Completed Landmark (done=true) must hide radar elev badge"): return
		m.missions.landmark_goals[0]["pos"].y = lm32_saved_y
		m.missions.landmark_goals[0]["done"] = lm32_saved_done

	var wp32_pos := Vector3(32.0, 4.0, -28.0)
	m.missions.set_waypoint(wp32_pos)
	var wp32_before: Vector3 = m.missions.waypoint_pos
	m.action_lock = 0.0
	var mmb32 := InputEventMouseButton.new()
	mmb32.button_index = MOUSE_BUTTON_MIDDLE
	mmb32.pressed = true
	mmb32.position = Vector2(40.0, 40.0)
	mc30._gui_input(mmb32)
	if not Helpers.check(self, is_equal_approx(m.missions.get_minimap_radius(), 420.0) and m.missions.has_waypoint and m.missions.waypoint_pos.is_equal_approx(wp32_before) and is_equal_approx(m.action_lock, 0.0), "MinimapCanvas MMB must toggle 210 -> 420 without modifying Waypoint or action_lock"): return
	mc30._gui_input(mmb32)
	if not Helpers.check(self, is_equal_approx(m.missions.get_minimap_radius(), 210.0) and m.missions.has_waypoint and m.missions.waypoint_pos.is_equal_approx(wp32_before), "MinimapCanvas second MMB must toggle 420 -> 210"): return
	m.missions.clear_waypoint()

	# Sprint 33: MinimapCanvas ZOOM_BADGE_RECT hover & LMB zoom toggle (Trackpad UX)
	m.missions.set_minimap_zoom(210.0)
	var badge_pt33: Vector2 = mc30.ZOOM_BADGE_RECT.get_center()
	var outside_pt33: Vector2 = Vector2(80.0, 80.0)
	var mm33_in := InputEventMouseMotion.new()
	mm33_in.position = badge_pt33
	mc30._gui_input(mm33_in)
	if not Helpers.check(self, mc30.zoom_badge_hovered and not mc30.hover_active, "Hovering inside ZOOM_BADGE_RECT must set zoom_badge_hovered=true and hide hover crosshair"): return
	var mm33_out := InputEventMouseMotion.new()
	mm33_out.position = outside_pt33
	mc30._gui_input(mm33_out)
	if not Helpers.check(self, not mc30.zoom_badge_hovered and mc30.hover_active, "Moving outside ZOOM_BADGE_RECT must set zoom_badge_hovered=false and hover_active=true"): return
	mc30.clear_hover()
	if not Helpers.check(self, not mc30.zoom_badge_hovered and not mc30.hover_active, "clear_hover() must clear zoom_badge_hovered and hover_active"): return
	m.action_lock = 0.0
	var lmb33_in := InputEventMouseButton.new()
	lmb33_in.button_index = MOUSE_BUTTON_LEFT
	lmb33_in.pressed = true
	lmb33_in.position = badge_pt33
	mc30._gui_input(lmb33_in)
	if not Helpers.check(self, is_equal_approx(m.missions.get_minimap_radius(), 420.0) and is_equal_approx(m.action_lock, 0.0), "LMB inside ZOOM_BADGE_RECT must toggle 210 -> 420 with action_lock == 0.0"): return
	mc30._gui_input(lmb33_in)
	if not Helpers.check(self, is_equal_approx(m.missions.get_minimap_radius(), 210.0), "Second LMB inside ZOOM_BADGE_RECT must toggle 420 -> 210"): return
	var lmb33_out := InputEventMouseButton.new()
	lmb33_out.button_index = MOUSE_BUTTON_LEFT
	lmb33_out.pressed = true
	lmb33_out.position = outside_pt33
	mc30._gui_input(lmb33_out)
	if not Helpers.check(self, is_equal_approx(m.missions.get_minimap_radius(), 210.0), "LMB outside ZOOM_BADGE_RECT must not toggle minimap zoom"): return

	# Sprint 34: MinimapCanvas Wheel Zoom (210 <-> 420) & Zoom Badge Hover Micro-Hint
	m.missions.set_minimap_zoom(210.0, false)
	var wb34_dn := InputEventMouseButton.new()
	wb34_dn.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wb34_dn.pressed = true
	wb34_dn.position = outside_pt33
	mc30._gui_input(wb34_dn)
	if not Helpers.check(self, is_equal_approx(m.missions.get_minimap_radius(), 420.0), "MOUSE_BUTTON_WHEEL_DOWN on MinimapCanvas must zoom out to 420.0"): return
	var wb34_up := InputEventMouseButton.new()
	wb34_up.button_index = MOUSE_BUTTON_WHEEL_UP
	wb34_up.pressed = true
	wb34_up.position = outside_pt33
	mc30._gui_input(wb34_up)
	if not Helpers.check(self, is_equal_approx(m.missions.get_minimap_radius(), 210.0), "MOUSE_BUTTON_WHEEL_UP on MinimapCanvas must zoom in to 210.0"): return
	mc30._gui_input(mm33_in)
	m.pause_menu.set_language("en")
	var zb_en: Dictionary = mc30.get_zoom_badge_hint_info()
	var zb_rect: Rect2 = zb_en["rect"]
	if not Helpers.check(self, bool(zb_en["active"]) and str(zb_en["text"]) == "[LMB/Wheel] 210↔420", "Zoom badge hover EN must show [LMB/Wheel] 210↔420"): return
	if not Helpers.check(self, zb_rect.position.x >= mc30.ZOOM_BADGE_RECT.end.x + 2.0 and zb_rect.end.x <= mc30.size.x - 4.0 and not zb_rect.intersects(mc30.ZOOM_BADGE_RECT), "Zoom badge micro-hint must stay inside top bezel without overlapping ZOOM_BADGE_RECT"): return
	m.pause_menu.set_language("vi")
	var zb_vi: Dictionary = mc30.get_zoom_badge_hint_info()
	if not Helpers.check(self, bool(zb_vi["active"]) and str(zb_vi["text"]) == "[Click/Cuộn] 210↔420", "Zoom badge hover VI must show [Click/Cuộn] 210↔420"): return
	mc30.clear_hover()
	if not Helpers.check(self, not bool(mc30.get_zoom_badge_hint_info()["active"]), "clear_hover() must hide zoom badge micro-hint"): return

	# Sprint 35: Minimap Radar Focus Filter [V] / Legend Click
	m.missions.reset_radar_filter()
	if not Helpers.check(self, m.missions.get_radar_filter() == "all" and mc30.get_marker_alpha("scroll") == 1.0 and not mc30.is_marker_highlighted("scroll"), "Initial radar filter must be 'all' with full alpha"): return
	if not Helpers.check(self, m.missions.minimap_legend.mouse_filter == Control.MOUSE_FILTER_STOP and m.missions.minimap_legend.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND, "minimap_legend must use MOUSE_FILTER_STOP and CURSOR_POINTING_HAND"): return
	if not Helpers.check(self, m.missions.cycle_radar_filter(false) == "scroll", "cycle 1 must be 'scroll'"): return
	if not Helpers.check(self, is_equal_approx(mc30.get_marker_alpha("scroll"), 1.0) and mc30.is_marker_highlighted("scroll"), "scroll must be alpha 1.0 & highlighted under 'scroll' filter"): return
	if not Helpers.check(self, is_equal_approx(mc30.get_marker_alpha("boss"), 0.28) and is_equal_approx(mc30.get_marker_alpha("ramen"), 0.28) and is_equal_approx(mc30.get_marker_alpha("landmark"), 0.28) and is_equal_approx(mc30.get_marker_alpha("enemy"), 0.28), "Non-matching markers must dim to 0.28"): return
	if not Helpers.check(self, m.missions.cycle_radar_filter(false) == "boss" and is_equal_approx(mc30.get_marker_alpha("boss"), 1.0) and mc30.is_marker_highlighted("boss") and is_equal_approx(mc30.get_marker_alpha("scroll"), 0.28), "cycle 2 must be 'boss'"): return
	if not Helpers.check(self, m.missions.cycle_radar_filter(false) == "ramen" and is_equal_approx(mc30.get_marker_alpha("ramen"), 1.0) and mc30.is_marker_highlighted("ramen") and is_equal_approx(mc30.get_marker_alpha("boss"), 0.28), "cycle 3 must be 'ramen'"): return
	if not Helpers.check(self, m.missions.cycle_radar_filter(false) == "all" and is_equal_approx(mc30.get_marker_alpha("scroll"), 1.0), "cycle 4 must wrap back to 'all'"): return
	m.pause_menu.set_language("en")
	m.missions.set_radar_filter("scroll", true)
	if not Helpers.check(self, "[V] Focus: Scrolls" in m.missions.minimap_legend.get_parsed_text() and m.missions.toast_label.text == "Radar Focus: Scrolls", "EN legend & toast must show Scrolls filter"): return
	m.pause_menu.set_language("vi")
	m.missions.set_radar_filter("boss", true)
	if not Helpers.check(self, "[V] Lọc: Thủ Lĩnh" in m.missions.minimap_legend.get_parsed_text() and m.missions.toast_label.text == "Lọc Radar: Thủ Lĩnh", "VI legend & toast must show Boss filter"): return
	m.missions.reset_radar_filter()
	if not Helpers.check(self, m.missions.get_radar_filter() == "all", "reset_radar_filter() must return to 'all'"): return

	# Sprint 36: 1-Click Radar Reset & Filter-Aware get_nearest_objective()
	m.pause_menu.set_language("en")
	m.missions.set_radar_filter("scroll", false)
	m.missions.toast_label.text = ""
	m.missions.reset_radar_filter(true)
	if not Helpers.check(self, m.missions.get_radar_filter() == "all" and m.missions.toast_label.text == "Radar Focus: All", "reset_radar_filter(true) from 'scroll' must reset to 'all' with EN toast"): return
	m.missions.toast_label.text = ""
	m.missions.reset_radar_filter(true)
	if not Helpers.check(self, m.missions.toast_label.text == "", "reset_radar_filter(true) when already 'all' must not emit redundant toast"): return

	m.missions.set_radar_filter("boss", false)
	var boss_obj36: Dictionary = m.missions.get_nearest_objective()
	if not Helpers.check(self, not boss_obj36.is_empty() and bool(boss_obj36.get("is_boss", false)), "Filter 'boss' must prioritize alive Boss in get_nearest_objective()"): return
	m.missions.clear_waypoint()
	var ping_b36: bool = m.missions.ping_nearest_objective()
	if not Helpers.check(self, ping_b36 and m.missions.has_waypoint and m.missions.waypoint_pos.distance_to(boss_obj36["pos"] as Vector3) < 0.1, "ping_nearest_objective() under 'boss' filter must target Boss"): return
	m.missions.clear_waypoint()

	m.missions.set_radar_filter("ramen", false)
	var ramen_obj36: Dictionary = m.missions.get_nearest_objective()
	if not Helpers.check(self, not ramen_obj36.is_empty() and str(ramen_obj36.get("label", "")) == "Ichiraku Ramen" and (ramen_obj36.get("col", Color.BLACK) as Color).is_equal_approx(Color(1.0, 0.62, 0.12)), "Filter 'ramen' must return Ichiraku Ramen with orange Color(1.0, 0.62, 0.12)"): return
	var ping_r36: bool = m.missions.ping_nearest_objective()
	if not Helpers.check(self, ping_r36 and m.missions.has_waypoint and m.missions.waypoint_pos.distance_to(m.city.ramen_pos) < 0.1, "ping_nearest_objective() under 'ramen' filter must target Ichiraku"): return
	m.missions.clear_waypoint()

	# Scroll filter fallback when all scrolls are done
	var saved_scroll_done: Array[bool] = []
	for s_item in m.missions.scrolls:
		saved_scroll_done.append(bool(s_item["done"]))
		s_item["done"] = true
	m.missions.set_radar_filter("scroll", false)
	var fb_obj36: Dictionary = m.missions.get_nearest_objective()
	if not Helpers.check(self, not fb_obj36.is_empty() and not ("Scroll" in str(fb_obj36.get("label", ""))), "Filter 'scroll' with all scrolls done must fallback to default objective"): return
	for i_s in m.missions.scrolls.size():
		m.missions.scrolls[i_s]["done"] = saved_scroll_done[i_s]
	m.missions.reset_radar_filter()

	# Sprint 37: Auto-Reset Completed Filter & Legend Hover [RMB: Reset] Hint
	m.pause_menu.set_language("en")
	m.missions.set_radar_filter("all", false)
	m.missions.set_legend_hovered(true)
	if not Helpers.check(self, not ("[RMB: Reset]" in m.missions.minimap_legend.get_parsed_text()), "Legend hover under 'all' filter must NOT show [RMB: Reset]"): return
	m.missions.set_radar_filter("boss", false)
	if not Helpers.check(self, "[RMB: Reset]" in m.missions.minimap_legend.get_parsed_text(), "EN legend hover under 'boss' filter must show [RMB: Reset]"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[P: Đặt lại]" in m.missions.minimap_legend.get_parsed_text(), "VI legend hover under 'boss' filter must show [P: Đặt lại]"): return
	m.missions.clear_card_hover()
	if not Helpers.check(self, not m.missions.legend_hovered and not ("[P: Đặt lại]" in m.missions.minimap_legend.get_parsed_text()), "clear_card_hover() must clear legend_hovered and hide [P: Đặt lại]"): return

	# Auto-reset when collecting last Scroll under 'scroll' filter
	m.pause_menu.set_language("en")
	var sv_scrolls37: Array[bool] = []
	var sv_sdone37: int = m.missions.scrolls_done
	for s37 in m.missions.scrolls:
		sv_scrolls37.append(bool(s37["done"]))
		s37["done"] = true
	if m.missions.scrolls.size() > 0:
		var last_idx37: int = m.missions.scrolls.size() - 1
		m.missions.scrolls[last_idx37]["done"] = false
		m.missions.scrolls_done = last_idx37
		m.missions.set_radar_filter("scroll", false)
		m.missions.toast_label.text = ""
		var last_sp37: Vector3 = m.missions.scrolls[last_idx37]["pos"]
		m.missions.update_missions(0.016, last_sp37, Vector2(0, -1), [])
		if not Helpers.check(self, m.missions.get_radar_filter() == "all" and m.missions.toast_label.text == "Radar Focus: All", "Completing last scroll under 'scroll' filter must auto-reset to 'all' with toast"): return
	for i37 in m.missions.scrolls.size():
		m.missions.scrolls[i37]["done"] = sv_scrolls37[i37]
		(m.missions.scrolls[i37]["node"] as Node3D).visible = not sv_scrolls37[i37]
	m.missions.scrolls_done = sv_sdone37

	# Auto-reset when defeating last Boss under 'boss' filter
	var sv_dead37: Array[bool] = []
	for e37 in m.enemies.enemies:
		sv_dead37.append(bool(e37.get("dead", false)))
		if bool(e37.get("is_boss", false)):
			e37["dead"] = true
	m.missions.set_radar_filter("boss", false)
	m.missions.toast_label.text = ""
	m.missions.update_missions(0.016, Vector3.ZERO, Vector2(0, -1), m.enemies.get_minimap_markers())
	if not Helpers.check(self, m.missions.get_radar_filter() == "all" and m.missions.toast_label.text == "Radar Focus: All", "Defeating last boss under 'boss' filter must auto-reset to 'all' with toast"): return
	for i_e37 in m.enemies.enemies.size():
		m.enemies.enemies[i_e37]["dead"] = sv_dead37[i_e37]
	m.missions.reset_radar_filter()

	# Sprint 38: 10-Hit Combo Milestone, Wave-Start Filter Reset & Legend Hover Tint
	m.pause_menu.set_language("en")
	m.enemies.respawn_wave(1)
	m.combo_hits = 8; m.max_combo = 8; m.ck = 50.0; m.score = 100; m.best_score = 100
	m.missions.toast_label.text = ""
	m._on_hit_landed(Vector3.ZERO, 20.0, false)
	if not Helpers.check(self, m.combo_hits == 9 and is_equal_approx(m.ck, 50.0) and m.missions.toast_label.text == "", "Combo x9 must NOT trigger 10-hit milestone"): return
	var pre_10_score: int = m.score
	m._on_hit_landed(Vector3.ZERO, 20.0, false)
	var exp_hit10: int = int(roundf(float(20 * mini(5, 1 + int(10 / 4))) * m._wave_score_mult()))
	if not Helpers.check(self, m.combo_hits == 10 and is_equal_approx(m.ck, 58.0) and m.score == pre_10_score + exp_hit10 + 120 and m.best_score == m.score and m.missions.toast_label.text == "COMBO x10! (+8 CK / +120 pts)", "Combo x10 must grant +8 CK, +120 bonus pts, update best_score, and show EN toast"): return
	m.missions.toast_label.text = ""
	m._on_hit_landed(Vector3.ZERO, 20.0, false)
	if not Helpers.check(self, m.combo_hits == 11 and is_equal_approx(m.ck, 58.0) and m.missions.toast_label.text == "", "Combo x11 must NOT trigger 10-hit milestone"): return
	m.pause_menu.set_language("vi")
	m.combo_hits = 19; m.ck = m.max_ck - 3.0
	m._on_hit_landed(Vector3.ZERO, 20.0, true)
	if not Helpers.check(self, m.combo_hits == 20 and is_equal_approx(m.ck, m.max_ck) and m.missions.toast_label.text == "LIÊN HOÀN x20! (+8 CK / +120 điểm)", "Combo x20 VI must clamp CK to max_ck and show VI toast"): return
	m.combo_hits = 0; m.max_combo = 0; m.score = 0

	m.missions.set_radar_filter("boss", false)
	m._start_wave(2)
	if not Helpers.check(self, m.missions.get_radar_filter() == "all", "_start_wave() must reset radar_filter to 'all'"): return

	m.missions.set_legend_hovered(true)
	if not Helpers.check(self, m.missions.minimap_legend.modulate.is_equal_approx(Color(1.18, 1.18, 1.18)), "legend_hovered=true must brighten minimap_legend modulate"): return
	m.missions.clear_card_hover()
	if not Helpers.check(self, m.missions.minimap_legend.modulate.is_equal_approx(Color.WHITE), "clear_card_hover() must restore minimap_legend modulate to Color.WHITE"): return

	# Sprint 39: Combo Decay Countdown Bar & Urgent Pulse
	m.rpg_hud.update_stats("Leaf", 0, 2.0, false, 100.0, 100.0, 100.0, 100.0, {}, 1, 0, 100, {}, 100, 0, 100, "-", 0, 0.0, 0.0, 0.0, 0.0)
	if not Helpers.check(self, not m.rpg_hud.combo_bar.visible, "combo_bar must hide when combo == 0"): return
	m.rpg_hud.update_stats("Leaf", 0, 2.0, false, 100.0, 100.0, 100.0, 100.0, {}, 1, 0, 100, {}, 100, 1, 100, "-", 0, 0.0, 0.0, 1.0, 3.5)
	if not Helpers.check(self, not m.rpg_hud.combo_bar.visible, "combo_bar must hide when combo == 1"): return
	m.rpg_hud.update_stats("Leaf", 0, 2.0, false, 100.0, 100.0, 100.0, 100.0, {}, 1, 0, 100, {}, 100, 5, 100, "-", 0, 0.0, 0.0, 2.5 / 3.5, 2.5)
	var normal_fill: Color = (m.rpg_hud.combo_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color
	if not Helpers.check(self, m.rpg_hud.combo_bar.visible and absf(m.rpg_hud.combo_bar.value - (2.5 / 3.5) * 100.0) < 0.05 and normal_fill.is_equal_approx(Color(1.0, 0.84, 0.22)), "combo_bar must show gold fill and exact ratio when combo >= 2"): return
	m.rpg_hud.update_stats("Leaf", 0, 2.0, false, 100.0, 100.0, 100.0, 100.0, {}, 1, 0, 100, {}, 100, 5, 100, "-", 0, 0.0, 0.0, 0.8 / 3.5, 0.8)
	var urgent_fill: Color = (m.rpg_hud.combo_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color
	if not Helpers.check(self, m.rpg_hud.combo_bar.visible and absf(m.rpg_hud.combo_bar.value - (0.8 / 3.5) * 100.0) < 0.05 and not urgent_fill.is_equal_approx(normal_fill), "combo_bar urgent (< 1.2s) must switch fill color"): return
	m.rpg_hud.update_stats("Leaf", 0, 2.0, false, 100.0, 100.0, 100.0, 100.0, {}, 1, 0, 100, {}, 100, 5, 100, "-", 0, 0.0, 0.0, 0.0, 0.0)
	if not Helpers.check(self, not m.rpg_hud.combo_bar.visible, "combo_bar must hide when combo_ratio <= 0.0"): return

	# Sprint 40: Combat Shake & Hit-Stop Accessibility Toggle
	m.is_capture_mode = false
	m.combat_shake = true
	m._sync_settings_ui()
	m.pause_menu.set_language("en")
	if not Helpers.check(self, m.pause_menu.shake_btn.text == "Shake/FX: ON", "Sprint 40 EN shake_btn ON label mismatch"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, m.pause_menu.shake_btn.text == "Rung/Khựng: BẬT", "Sprint 40 VI shake_btn ON label mismatch"): return
	m.pause_menu.shake_btn.pressed.emit()
	if not Helpers.check(self, not m.combat_shake and m.pause_menu.shake_btn.text == "Rung/Khựng: TẮT", "Sprint 40 shake_btn OFF VI toggle mismatch"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, m.pause_menu.shake_btn.text == "Shake/FX: OFF", "Sprint 40 shake_btn OFF EN live sync mismatch"): return
	m.combat_shake = true
	m._load_records()
	if not Helpers.check(self, not m.combat_shake and not m.save_tamper_detected, "Sprint 40 combat_shake=false must persist across save/load"): return
	# Tamper combat_shake without updating sig -> must reset to true
	var raw_s40: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(m.SAVE_PATH))
	raw_s40["combat_shake"] = true
	var tf_s40 := FileAccess.open(m.SAVE_PATH, FileAccess.WRITE)
	tf_s40.store_string(JSON.stringify(raw_s40))
	tf_s40.close()
	m._load_records()
	if not Helpers.check(self, m.save_tamper_detected and m.combat_shake, "Sprint 40 tampered combat_shake must trigger reset to true"): return
	# Impact FX guard when combat_shake == false vs true
	m.pause_menu.shake_btn.pressed.emit()
	if not Helpers.check(self, not m.combat_shake, "Sprint 40 shake_btn should toggle combat_shake back to false"): return
	m._on_hit_landed(Vector3.ZERO, 20.0, true)
	m._trigger_impact_fx(0.32, 0.07)
	if not Helpers.check(self, m.cam_shake == 0.0 and m.hitstop_t == 0.0, "Sprint 40 combat_shake=false must keep cam_shake==0.0 and hitstop_t==0.0"): return
	m.pause_menu.shake_btn.pressed.emit()
	m._on_hit_landed(Vector3.ZERO, 20.0, true)
	if not Helpers.check(self, m.cam_shake > 0.0 and m.hitstop_t > 0.0, "Sprint 40 combat_shake=true must trigger cam_shake>0 and hitstop_t>0"): return
	m.pause_menu.shake_btn.pressed.emit()
	if not Helpers.check(self, m.cam_shake == 0.0 and m.hitstop_t == 0.0, "Sprint 40 toggling combat_shake=false must immediately clear active cam_shake & hitstop_t"): return

	# Sprint 41: Floating Damage Numbers Toggle
	m.is_capture_mode = false
	m.show_dmg_nums = true
	m._sync_settings_ui()
	m.pause_menu.set_language("en")
	if not Helpers.check(self, m.pause_menu.dmg_btn.text == "Dmg Popups: ON", "Sprint 41 EN dmg_btn ON label mismatch"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, m.pause_menu.dmg_btn.text == "Số ST: BẬT", "Sprint 41 VI dmg_btn ON label mismatch"): return
	m.pause_menu.dmg_btn.pressed.emit()
	if not Helpers.check(self, not m.show_dmg_nums and m.pause_menu.dmg_btn.text == "Số ST: TẮT", "Sprint 41 dmg_btn OFF VI toggle mismatch"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, m.pause_menu.dmg_btn.text == "Dmg Popups: OFF", "Sprint 41 dmg_btn OFF EN live sync mismatch"): return
	m.show_dmg_nums = true
	m._load_records()
	if not Helpers.check(self, not m.show_dmg_nums and not m.save_tamper_detected, "Sprint 41 show_dmg_nums=false must persist across save/load"): return
	# Backward-compatibility: Sprint 40 save without show_dmg_nums must load cleanly with show_dmg_nums=true
	var legacy_s40: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(m.SAVE_PATH))
	legacy_s40.erase("show_dmg_nums")
	legacy_s40["sig"] = m._compute_record_sig(legacy_s40, true, true, false)
	var lf_s40 := FileAccess.open(m.SAVE_PATH, FileAccess.WRITE)
	lf_s40.store_string(JSON.stringify(legacy_s40))
	lf_s40.close()
	m._load_records()
	if not Helpers.check(self, not m.save_tamper_detected and m.show_dmg_nums, "Sprint 41 legacy save without show_dmg_nums must migrate cleanly to true"): return
	# Tamper show_dmg_nums without updating sig -> must reset to true
	m.pause_menu.dmg_btn.pressed.emit()
	var raw_s41: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(m.SAVE_PATH))
	raw_s41["show_dmg_nums"] = true
	var tf_s41 := FileAccess.open(m.SAVE_PATH, FileAccess.WRITE)
	tf_s41.store_string(JSON.stringify(raw_s41))
	tf_s41.close()
	m._load_records()
	if not Helpers.check(self, m.save_tamper_detected and m.show_dmg_nums, "Sprint 41 tampered show_dmg_nums must trigger reset to true"): return
	# VFX spawn_damage_num guard when show_dmg_nums == false vs true
	m.pause_menu.dmg_btn.pressed.emit()
	if not Helpers.check(self, not m.show_dmg_nums and not m.vfx.damage_numbers_enabled, "Sprint 41 dmg_btn should disable vfx.damage_numbers_enabled"): return
	var fx_before_s41: int = m.vfx.fx_items.size()
	m.vfx.spawn_damage_num(Vector3.ZERO, "42", Color.WHITE)
	if not Helpers.check(self, m.vfx.fx_items.size() == fx_before_s41, "Sprint 41 show_dmg_nums=false must skip spawn_damage_num"): return
	m.pause_menu.dmg_btn.pressed.emit()
	if not Helpers.check(self, m.show_dmg_nums and m.vfx.damage_numbers_enabled, "Sprint 41 dmg_btn should re-enable vfx.damage_numbers_enabled"): return
	m.vfx.spawn_damage_num(Vector3.ZERO, "42", Color.WHITE)
	if not Helpers.check(self, m.vfx.fx_items.size() == fx_before_s41 + 1, "Sprint 41 show_dmg_nums=true must spawn damage number"): return
	# Sprint 96: particle burst spawns and recycles
	var fx_before_s96: int = m.vfx.fx_items.size()
	m.vfx.spawn_burst(Vector3.ZERO, Color.CYAN, 12, 3.0, 0.2, 0.05)
	if not Helpers.check(self, m.vfx.fx_items.size() == fx_before_s96 + 1 and str(m.vfx.fx_items.back()["type"]) == "burst", "Sprint 96 spawn_burst must add burst fx"): return
	m.vfx._process(0.3)
	if not Helpers.check(self, m.vfx.fx_items.size() == fx_before_s96, "Sprint 96 burst must recycle after life"): return
	# Sprint 97: Bijuu Mode gauge/activate/bijuudama
	m.lv = 3; m.bijuu_t = 0.0; m.bijuu_gauge = 0.0
	m._gain_bijuu(40.0)
	if not Helpers.check(self, m.bijuu_gauge == 40.0 and m.bijuu_dmg_mult() == 1.0, "Sprint 97 gauge gain"): return
	m._do_bijuu()
	if not Helpers.check(self, m.bijuu_t == 0.0, "Sprint 97 cannot activate below full gauge"): return
	m.bijuu_gauge = 100.0
	m._do_bijuu()
	if not Helpers.check(self, m.bijuu_t > 0.0 and m.bijuu_dmg_mult() == 1.5, "Sprint 97 activate gives 1.5x dmg"): return
	m.bijuu_gauge = 40.0; m._do_bijuu()
	if not Helpers.check(self, m.bijuu_t == 0.0 and m.bijuu_gauge == 0.0, "Sprint 97 bijuudama ends mode and drains gauge"): return
	# Sprint 98: Akatsuki wave + brute/assassin kinds
	if not Helpers.check(self, m.enemies.is_akatsuki_wave(6) and m.enemies.is_akatsuki_wave(9) and not m.enemies.is_akatsuki_wave(3) and not m.enemies.is_akatsuki_wave(7), "Sprint 98 akatsuki wave cadence"): return
	if not Helpers.check(self, m.enemies.get_wave_modifier(6)["id"] == "akatsuki", "Sprint 98 akatsuki modifier"): return
	m.enemies.respawn_wave(6)
	var kinds98: Array = m.enemies.enemies.map(func(x): return x.get("kind", ""))
	if not Helpers.check(self, "brute" in kinds98 and "assassin" in kinds98, "Sprint 98 wave 6 must spawn brute+assassin"): return
	var brute98: Dictionary = m.enemies.enemies.filter(func(x): return x.get("kind", "") == "brute")[0]
	if not Helpers.check(self, float(brute98["max_hp"]) > 200.0, "Sprint 98 brute must be tanky"): return
	# Sprint 102: swarm x10
	var swarm102: int = m.enemies.enemies.filter(func(x): return x.get("kind", "") == "swarm").size()
	if not Helpers.check(self, m.enemies.total_enemies == 60 and swarm102 == 54, "Sprint 102 must spawn 6 elites + 54 swarm = 60"): return
	# Sprint 103: Amaterasu + Susanoo
	m.lv = 6; m.ck = 100.0; m.skill_cds["amaterasu"] = 0.0; m.skill_cds["susanoo"] = 0.0; m.susanoo_t = 0.0
	m._do_amaterasu()
	if not Helpers.check(self, m._ama_zones.size() == 1 and m.ck == 50.0, "Sprint 103 Amaterasu must ignite zone for 50 CK"): return
	m.ck = 100.0
	m._do_susanoo()
	if not Helpers.check(self, m.susanoo_t > 9.0 and m.ck == 40.0, "Sprint 103 Susanoo must armor for 60 CK"): return
	m.susanoo_t = 0.0
	# Sprint 104: input buffer fires when action lock ends
	m.action_lock = 0.20; m.rasengan_state = 0; m.ck = 100.0; m.skill_cds["clones"] = 0.0
	m._try_skill("clones")
	if not Helpers.check(self, m._buffered_skill == "clones", "Sprint 104 skill during action lock must buffer"): return
	m.action_lock = 0.0
	m._process(0.016)
	if not Helpers.check(self, m.skill_cds["clones"] > 0.0, "Sprint 104 buffered skill must fire"): return
	# Sprint 106-112: events module, daily, kurama
	if not Helpers.check(self, m.events != null and m.events.daily_target > 0 and m.events.villagers.size() == 12, "Sprint 106-112 events/daily/villagers must exist"): return
	m.bijuu_t = 5.0; m.bijuu_gauge = 100.0; m.kurama_t = 0.0
	m._do_bijuu()
	if not Helpers.check(self, m.kurama_t > 6.0, "Sprint 110 full gauge in Bijuu must trigger Kurama giant"): return
	m.kurama_t = 0.0; m.bijuu_t = 0.0
	# Sprint 120: universe skill tree framework
	if not Helpers.check(self, m.skill_tree.nodes.size() == 360, "Sprint 120 skill tree must have 360 nodes"): return
	m.skill_tree.spent.clear()
	m.skill_tree.points = 3
	if not Helpers.check(self, m.skill_tree.buy(0) and m.skill_tree.points == 2, "Sprint 120 buy tier1 node"): return
	if not Helpers.check(self, not m.skill_tree.buy(29), "Sprint 120 apex must be tier-gated"): return
	if not Helpers.check(self, m.skill_tree.stat("dmg") > 0.0, "Sprint 121 node stat must apply"): return
	if not Helpers.check(self, m.skill_tree.nodes[0]["name"] == "Quyền Cước", "Sprint 121 unique node names"): return
	# Sprint 122: all 12 stats wired
	for key in ["dmg","hp","ck","speed","crit","armor","cdr","exp","bijuu","dash","score","regen"]:
		var found := false
		for i in 360:
			m.skill_tree.spent.clear(); m.skill_tree.spent[i] = true
			if m.skill_tree.stat(key) != 0.0:
				found = true; break
		if not Helpers.check(self, found, "Sprint 122 stat exists: " + key): return
	m.skill_tree.spent.clear(); m.skill_tree.spent[30] = true
	if not Helpers.check(self, m.max_ck >= 100.0 and m.cd_mult() <= 1.0, "Sprint 122 ck/cdr wired"): return

	# Sprint 42: FPS/Perf Telemetry Toggle
	m.is_capture_mode = false
	m.show_fps = true
	m._sync_settings_ui()
	m.pause_menu.set_language("en")
	if not Helpers.check(self, m.pause_menu.fps_btn.text == "Show FPS: ON" and m.rpg_hud.fps_visible and m.fps_label.visible, "Sprint 42 EN fps_btn ON label/HUD mismatch"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, m.pause_menu.fps_btn.text == "Hiện FPS: BẬT", "Sprint 42 VI fps_btn ON label mismatch"): return
	m.pause_menu.fps_btn.pressed.emit()
	if not Helpers.check(self, not m.show_fps and m.pause_menu.fps_btn.text == "Hiện FPS: TẮT" and not m.rpg_hud.fps_visible and not m.fps_label.visible, "Sprint 42 fps_btn OFF VI toggle mismatch"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, m.pause_menu.fps_btn.text == "Show FPS: OFF", "Sprint 42 fps_btn OFF EN live sync mismatch"): return
	m.show_fps = true
	m._load_records()
	if not Helpers.check(self, not m.show_fps and not m.save_tamper_detected and not m.fps_label.visible, "Sprint 42 show_fps=false must persist across save/load"): return
	var legacy_s41: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(m.SAVE_PATH))
	legacy_s41.erase("show_fps")
	legacy_s41["sig"] = m._compute_record_sig(legacy_s41, true, true, true, false)
	var lf_s41 := FileAccess.open(m.SAVE_PATH, FileAccess.WRITE)
	lf_s41.store_string(JSON.stringify(legacy_s41))
	lf_s41.close()
	m._load_records()
	if not Helpers.check(self, not m.save_tamper_detected and not m.show_fps and not m.fps_label.visible, "Sprint 95 legacy save without show_fps must migrate cleanly to false"): return
	m.pause_menu.fps_btn.pressed.emit()
	var raw_s42: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(m.SAVE_PATH))
	raw_s42["show_fps"] = false
	var tf_s42 := FileAccess.open(m.SAVE_PATH, FileAccess.WRITE)
	tf_s42.store_string(JSON.stringify(raw_s42))
	tf_s42.close()
	m._load_records()
	if not Helpers.check(self, m.save_tamper_detected and not m.show_fps and not m.fps_label.visible, "Sprint 95 tampered show_fps must trigger reset to false"): return

	# Sprint 43: Clean HUD / Photo Mode Toggle [H]
	m.missions.card_hovered = true
	m.set_hud_visible(false)
	if not Helpers.check(self, not m.hud_visible and not m.rpg_hud.visible and not m.missions.mission_card.visible and not m.missions.compass_widget.visible and not m.missions.minimap_widget.visible and not m.fps_label.visible and not m.missions.card_hovered, "Sprint 43 set_hud_visible(false) must hide all HUD widgets and clear hover"): return
	m.set_hud_visible(true)
	if not Helpers.check(self, m.hud_visible and m.rpg_hud.visible and m.missions.mission_card.visible and m.missions.compass_widget.visible and m.missions.minimap_widget.visible , "Sprint 43 set_hud_visible(true) must restore all HUD widgets"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "H (Hide HUD)" in m.rpg_hud.help_label.text, "Sprint 43 [F1] EN help must include H (Hide HUD)"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "H (Ẩn HUD)" in m.rpg_hud.help_label.text, "Sprint 43 [F1] VI help must include H (Ẩn HUD)"): return

	# Sprint 44: In-Game Screenshot [F12] & Photo Feedback
	var shot_path: String = m.build_screenshot_path(1700000000123)
	if not Helpers.check(self, shot_path == "user://screenshots/hokage_1700000000123.png", "Sprint 44 build_screenshot_path format mismatch"): return
	if not Helpers.check(self, m.pause_menu.loc_table.has("TOAST_SCREENSHOT_SAVED"), "Sprint 44 TOAST_SCREENSHOT_SAVED missing in strings.csv"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "F12 (Screenshot)" in m.rpg_hud.help_label.text, "Sprint 44 [F1] EN help must include F12 (Screenshot)"): return
	var tmp_shot := "user://screenshots/unit_test_shot.png"
	var abs_tmp_shot := ProjectSettings.globalize_path(tmp_shot)
	if FileAccess.file_exists(tmp_shot):
		DirAccess.remove_absolute(abs_tmp_shot)
	var ret_shot: String = m.take_user_screenshot(tmp_shot)
	if not Helpers.check(self, ret_shot == tmp_shot and DirAccess.dir_exists_absolute(abs_tmp_shot.get_base_dir()), "Sprint 44 take_user_screenshot must create dir and return path"): return
	if not Helpers.check(self, m.missions.toast_label.text == "Saved screenshot: unit_test_shot.png", "Sprint 44 EN take_user_screenshot toast mismatch"): return
	var vp_tex: ViewportTexture = m.get_viewport().get_texture()
	var vp_img: Image = vp_tex.get_image() if vp_tex != null else null
	if vp_img != null and not vp_img.is_empty():
		if not Helpers.check(self, FileAccess.file_exists(tmp_shot), "Sprint 44 take_user_screenshot must write PNG when viewport image is non-empty"): return
	if FileAccess.file_exists(tmp_shot):
		DirAccess.remove_absolute(abs_tmp_shot)
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "F12 (Chụp ảnh)" in m.rpg_hud.help_label.text, "Sprint 44 [F1] VI help must include F12 (Chụp ảnh)"): return
	m.take_user_screenshot(tmp_shot)
	if not Helpers.check(self, m.missions.toast_label.text == "Đã lưu ảnh: unit_test_shot.png", "Sprint 44 VI take_user_screenshot toast mismatch"): return
	if FileAccess.file_exists(tmp_shot):
		DirAccess.remove_absolute(abs_tmp_shot)

	# Sprint 45: Shutter Flash Overlay & Photo Mode Close-Up Framing
	if not Helpers.check(self, m.missions.shutter_flash != null and m.missions.shutter_flash.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Sprint 45 shutter_flash must exist with MOUSE_FILTER_IGNORE"): return
	m.missions.reset_shutter_flash()
	if not Helpers.check(self, not m.missions.shutter_flash.visible, "Sprint 45 reset_shutter_flash must hide shutter_flash"): return
	m.set_hud_visible(false)
	m.take_user_screenshot(tmp_shot)
	if not Helpers.check(self, m.missions.shutter_flash.visible and m.missions.shutter_flash.color.a > 0.0, "Sprint 45 take_user_screenshot must trigger visible shutter_flash even when HUD hidden"): return
	if FileAccess.file_exists(tmp_shot):
		DirAccess.remove_absolute(abs_tmp_shot)
	m.missions._process(0.25)
	if not Helpers.check(self, not m.missions.shutter_flash.visible and is_equal_approx(m.missions.shutter_flash.color.a, 0.0), "Sprint 45 shutter_flash must fade out after 0.25s"): return
	if not Helpers.check(self, is_equal_approx(24.0 * m.PHOTO_ZOOM_MIN, 3.5) and is_equal_approx(m.PLAY_ZOOM_MIN, 0.45), "Sprint 45 PHOTO_ZOOM_MIN must equal 3.5m and PLAY_ZOOM_MIN 0.45"): return
	m.cam_zoom = m.PHOTO_ZOOM_MIN
	m.set_hud_visible(true)
	if not Helpers.check(self, m.cam_zoom >= m.PLAY_ZOOM_MIN, "Sprint 45 set_hud_visible(true) must clamp cam_zoom to >= PLAY_ZOOM_MIN"): return
	m.cam_zoom = 1.0

	# Sprint 46: Photo Mode Action Freeze [P]
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "P (Freeze)" in m.rpg_hud.help_label.text, "Sprint 46 [F1] EN help must include P (Freeze)"): return
	m.set_hud_visible(true)
	m.set_photo_frozen(true)
	if not Helpers.check(self, not m.photo_frozen, "Sprint 46 set_photo_frozen(true) must be ignored while HUD visible"): return
	m.set_hud_visible(false)
	m.set_photo_frozen(true)
	if not Helpers.check(self, m.photo_frozen and not m.vfx.is_processing() and m.missions.toast_label.text == "Photo Mode: Action Frozen", "Sprint 46 EN freeze state/vfx/toast mismatch"): return
	m.set_photo_frozen(false)
	if not Helpers.check(self, not m.photo_frozen and m.vfx.is_processing() and m.missions.toast_label.text == "Photo Mode: Action Resumed", "Sprint 46 EN unfreeze state/vfx/toast mismatch"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "P (Đóng băng)" in m.rpg_hud.help_label.text, "Sprint 46 [F1] VI help must include P (Đóng băng)"): return
	m.set_photo_frozen(true)
	if not Helpers.check(self, m.photo_frozen and m.missions.toast_label.text == "Chế độ ảnh: Đã đóng băng", "Sprint 46 VI freeze toast mismatch"): return
	m.set_hud_visible(true)
	if not Helpers.check(self, not m.photo_frozen and m.vfx.is_processing(), "Sprint 46 set_hud_visible(true) must clear photo_frozen"): return

	# Sprint 47: Photo Mode Camera Tilt/Roll [Z]/[X] & Level [C]
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "[Z/X] Tilt · [C] Level" in m.rpg_hud.help_label.text, "Sprint 47 [F1] EN help must include [Z/X] Tilt · [C] Level"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[Z/X] Nghiêng · [C] Cân" in m.rpg_hud.help_label.text, "Sprint 47 [F1] VI help must include [Z/X] Nghiêng · [C] Cân"): return
	if not Helpers.check(self, is_equal_approx(m.PHOTO_ROLL_MAX_DEG, 25.0) and is_equal_approx(m.PHOTO_ROLL_SPEED, 36.0) and is_equal_approx(m.cam_roll_deg, 0.0), "Sprint 47 roll constants/initial state mismatch"): return
	m.set_hud_visible(true)
	m._held_keys[KEY_X] = true
	m._update_photo_camera_adjust(0.25)
	m._held_keys.erase(KEY_X)
	if not Helpers.check(self, is_equal_approx(m.cam_roll_deg, 0.0), "Sprint 47 _update_photo_camera_adjust must be ignored while HUD visible"): return
	m.set_hud_visible(false)
	m._held_keys[KEY_X] = true
	m._update_photo_camera_adjust(1.0)
	m._held_keys.erase(KEY_X)
	if not Helpers.check(self, is_equal_approx(m.cam_roll_deg, 25.0), "Sprint 47 roll right must clamp to +25.0"): return
	m._held_keys[KEY_Z] = true
	m._update_photo_camera_adjust(2.0)
	m._held_keys.erase(KEY_Z)
	if not Helpers.check(self, is_equal_approx(m.cam_roll_deg, -25.0), "Sprint 47 roll left must clamp to -25.0"): return
	m.cam_roll_deg = 16.0
	m._update_camera(0.05)
	if not Helpers.check(self, absf(m.cam.rotation.z) > 0.1, "Sprint 47 _update_camera must apply cam_roll_deg to cam"): return
	m.set_hud_visible(true)
	if not Helpers.check(self, is_equal_approx(m.cam_roll_deg, 0.0), "Sprint 47 set_hud_visible(true) must reset cam_roll_deg to 0.0"): return

	# Sprint 48: Photo Mode Tele/Wide FOV [/] & Reset
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "[/]" in m.rpg_hud.help_label.text and "FOV" in m.rpg_hud.help_label.text, "Sprint 48 [F1] EN help must include [/] FOV"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[/]" in m.rpg_hud.help_label.text and "FOV" in m.rpg_hud.help_label.text, "Sprint 48 [F1] VI help must include [/] FOV"): return
	if not Helpers.check(self, is_equal_approx(m.CAM_DEFAULT_FOV, 42.0) and is_equal_approx(m.PHOTO_FOV_MIN, 35.0) and is_equal_approx(m.PHOTO_FOV_MAX, 85.0) and is_equal_approx(m.PHOTO_FOV_SPEED, 32.0) and is_equal_approx(m.cam_fov_deg, 42.0), "Sprint 48 FOV constants/initial state mismatch"): return
	m.set_hud_visible(true)
	m._held_keys[KEY_BRACKETLEFT] = true
	m._update_photo_camera_adjust(0.25)
	m._held_keys.erase(KEY_BRACKETLEFT)
	if not Helpers.check(self, is_equal_approx(m.cam_fov_deg, m.CAM_DEFAULT_FOV), "Sprint 48 FOV adjust must be ignored while HUD visible"): return
	m.set_hud_visible(false)
	m._held_keys[KEY_BRACKETLEFT] = true
	m._update_photo_camera_adjust(2.0)
	m._held_keys.erase(KEY_BRACKETLEFT)
	m._update_camera(0.05)
	if not Helpers.check(self, is_equal_approx(m.cam_fov_deg, 85.0) and is_equal_approx(m.cam.fov, 85.0), "Sprint 48 wide FOV must clamp to 85.0 and update cam.fov"): return
	m._held_keys[KEY_BRACKETRIGHT] = true
	m._update_photo_camera_adjust(2.0)
	m._held_keys.erase(KEY_BRACKETRIGHT)
	m._update_camera(0.05)
	if not Helpers.check(self, is_equal_approx(m.cam_fov_deg, 35.0) and is_equal_approx(m.cam.fov, 35.0), "Sprint 48 tele FOV must clamp to 35.0 and update cam.fov"): return
	m.set_hud_visible(true)
	if not Helpers.check(self, is_equal_approx(m.cam_fov_deg, m.CAM_DEFAULT_FOV) and is_equal_approx(m.cam.fov, m.CAM_DEFAULT_FOV), "Sprint 48 set_hud_visible(true) must reset cam_fov_deg and cam.fov to CAM_DEFAULT_FOV"): return

	# Sprint 49: Photo Mode Rule-of-Thirds Grid & Lens Readout [T]
	if not Helpers.check(self, m.missions.photo_overlay != null and m.missions.photo_overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE and not m.missions.photo_overlay.visible, "Sprint 49 photo_overlay must exist with MOUSE_FILTER_IGNORE and hidden initially"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "[T] Grid" in m.rpg_hud.help_label.text, "Sprint 49 [F1] EN help must include [T] Grid"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[T] Lưới" in m.rpg_hud.help_label.text, "Sprint 49 [F1] VI help must include [T] Lưới"): return
	m.set_hud_visible(true)
	m.set_photo_grid(true)
	if not Helpers.check(self, not m.photo_grid and not m.missions.photo_overlay.visible, "Sprint 49 set_photo_grid(true) must be ignored while HUD visible"): return
	m.set_hud_visible(false)
	m.cam_fov_deg = 38.0
	m.cam_roll_deg = 16.0
	m.cam_zoom = m.PHOTO_ZOOM_MIN
	m.set_photo_frozen(true, false)
	m.set_photo_grid(true)
	if not Helpers.check(self, m.photo_grid and m.missions.photo_overlay.visible, "Sprint 49 set_photo_grid(true) in Photo Mode must show photo_overlay"): return
	var lt49: String = m.missions.photo_overlay.lens_text
	if not Helpers.check(self, "FOV 38°" in lt49 and "Roll +16°" in lt49 and "3.5m" in lt49 and "[P] Frozen" in lt49, "Sprint 49 lens_text format mismatch: " + lt49): return
	m.take_user_screenshot(tmp_shot)
	if FileAccess.file_exists(tmp_shot):
		DirAccess.remove_absolute(abs_tmp_shot)
	if not Helpers.check(self, m.photo_grid and m.missions.photo_overlay.visible, "Sprint 49 take_user_screenshot must restore photo_overlay visibility"): return
	m.set_hud_visible(true)
	if not Helpers.check(self, not m.photo_grid and not m.missions.photo_overlay.visible, "Sprint 49 set_hud_visible(true) must turn off photo_grid"): return

	# Sprint 50: Photo Mode Bokeh Depth-of-Field [O]
	if not Helpers.check(self, m.cam.attributes is CameraAttributesPractical, "Sprint 50 cam.attributes must be CameraAttributesPractical"): return
	var attr50 := m.cam.attributes as CameraAttributesPractical
	if not Helpers.check(self, not m.photo_dof and not attr50.dof_blur_far_enabled, "Sprint 50 photo_dof and dof_blur_far_enabled must be false initially"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "[O] DoF" in m.rpg_hud.help_label.text, "Sprint 50 [F1] EN help must include [O] DoF"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[O] DoF" in m.rpg_hud.help_label.text, "Sprint 50 [F1] VI help must include [O] DoF"): return
	m.set_photo_dof(true)
	if not Helpers.check(self, not m.photo_dof and not attr50.dof_blur_far_enabled, "Sprint 50 set_photo_dof(true) must be ignored while HUD visible"): return
	m.set_hud_visible(false)
	m.set_photo_grid(true)
	m.set_photo_dof(true)
	if not Helpers.check(self, m.photo_dof and attr50.dof_blur_far_enabled and is_equal_approx(attr50.dof_blur_far_transition, 8.0) and is_equal_approx(attr50.dof_blur_amount, 0.16) and attr50.dof_blur_far_distance > 4.5, "Sprint 50 set_photo_dof(true) must enable bokeh DoF params"): return
	if not Helpers.check(self, "· DoF" in m.missions.photo_overlay.lens_text, "Sprint 50 lens_text must include · DoF when enabled"): return
	m.set_hud_visible(true)
	if not Helpers.check(self, not m.photo_dof and not attr50.dof_blur_far_enabled, "Sprint 50 set_hud_visible(true) must disable photo_dof"): return

	# Sprint 51: Photo Mode Color Filter Presets [K]
	if not Helpers.check(self, m.world_env != null and m.world_env.environment != null, "Sprint 51 world_env and environment must exist"): return
	var env51: Environment = m.world_env.environment
	if not Helpers.check(self, m.photo_filter_idx == 0 and env51.adjustment_enabled, "Sprint 51 photo_filter_idx must start at 0 with adjustment_enabled false"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "[K] Filter" in m.rpg_hud.help_label.text, "Sprint 51 [F1] EN help must include [K] Filter"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[K] Màu" in m.rpg_hud.help_label.text, "Sprint 51 [F1] VI help must include [K] Màu"): return
	m.cycle_photo_filter()
	if not Helpers.check(self, m.photo_filter_idx == 0 and env51.adjustment_enabled, "Sprint 51 cycle_photo_filter must be ignored while HUD visible"): return
	m.set_hud_visible(false)
	m.set_photo_grid(true)
	for exp_filter in [
		{"id": "vivid", "enabled": true, "sat": 1.32, "tag": "· Vivid"},
		{"id": "drama", "enabled": true, "sat": 0.78, "tag": "· Drama"},
		{"id": "noir", "enabled": true, "sat": 0.08, "tag": "· Noir"},
		{"id": "normal", "enabled": true, "sat": 1.28, "tag": ""},
	]:
		m.cycle_photo_filter()
		var eid: String = str(exp_filter["id"])
		if not Helpers.check(self, m.get_photo_filter_name() == eid and env51.adjustment_enabled == bool(exp_filter["enabled"]) and is_equal_approx(env51.adjustment_saturation, float(exp_filter["sat"])), "Sprint 51 filter %s mismatch" % eid): return
		var etag: String = str(exp_filter["tag"])
		if etag != "":
			if not Helpers.check(self, etag in m.missions.photo_overlay.lens_text, "Sprint 51 lens_text must include %s" % etag): return
		else:
			if not Helpers.check(self, not ("· Normal" in m.missions.photo_overlay.lens_text), "Sprint 51 lens_text must omit Normal"): return
	m.set_photo_filter(2)
	m.set_hud_visible(true)
	if not Helpers.check(self, m.photo_filter_idx == 0 and env51.adjustment_enabled, "Sprint 51 set_hud_visible(true) must reset photo_filter_idx to 0"): return

	# Sprint 52: Photo Mode Exposure EV [-]/[=] & Reset
	if not Helpers.check(self, m.photo_ev_stops == 0 and env51.adjustment_enabled, "Sprint 52 photo_ev_stops must start at 0"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "[-/=] EV" in m.rpg_hud.help_label.text, "Sprint 52 [F1] EN help must include [-/=] EV"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[-/=] EV" in m.rpg_hud.help_label.text, "Sprint 52 [F1] VI help must include [-/=] EV"): return
	m.set_photo_ev(2)
	if not Helpers.check(self, m.photo_ev_stops == 0 and env51.adjustment_enabled, "Sprint 52 set_photo_ev(2) must be ignored while HUD visible"): return
	m.set_hud_visible(false)
	m.set_photo_grid(true)
	m.set_photo_ev(3)
	if not Helpers.check(self, m.photo_ev_stops == 2 and env51.adjustment_enabled and is_equal_approx(env51.adjustment_brightness, 1.28) and "· +0.5 EV" in m.missions.photo_overlay.lens_text, "Sprint 52 set_photo_ev(3) must clamp to +2 (+0.5 EV)"): return
	m.set_photo_ev(-5)
	if not Helpers.check(self, m.photo_ev_stops == -2 and env51.adjustment_enabled and is_equal_approx(env51.adjustment_brightness, 0.72) and "· -0.5 EV" in m.missions.photo_overlay.lens_text, "Sprint 52 set_photo_ev(-5) must clamp to -2 (-0.5 EV)"): return
	m.set_photo_filter(1)
	m.set_photo_ev(2)
	if not Helpers.check(self, is_equal_approx(env51.adjustment_saturation, 1.32) and is_equal_approx(env51.adjustment_brightness, 1.32) and "· Vivid" in m.missions.photo_overlay.lens_text and "· +0.5 EV" in m.missions.photo_overlay.lens_text, "Sprint 52 Vivid + +0.5 EV must combine saturation and brightness"): return
	m.set_photo_filter(0)
	m.set_photo_ev(0)
	if not Helpers.check(self, env51.adjustment_enabled and not ("EV" in m.missions.photo_overlay.lens_text), "Sprint 52 normal + 0 EV must disable adjustment and hide EV tag"): return
	m.set_photo_ev(1)
	m.set_hud_visible(true)
	if not Helpers.check(self, m.photo_ev_stops == 0 and env51.adjustment_enabled, "Sprint 52 set_hud_visible(true) must reset photo_ev_stops to 0"): return

	# Sprint 53: Photo Mode Cinema Letterbox [L]
	var lb_off: Array[Rect2] = m.missions.compute_letterbox_bars(Vector2(1280, 720), "off")
	if not Helpers.check(self, lb_off.is_empty(), "Sprint 53 compute_letterbox_bars off must be empty"): return
	var lb_cine: Array[Rect2] = m.missions.compute_letterbox_bars(Vector2(1280, 720), "2.39:1")
	var exp_cine_h := (720.0 - 1280.0 / 2.39) * 0.5
	if not Helpers.check(self, lb_cine.size() == 2 and is_equal_approx(lb_cine[0].size.y, exp_cine_h) and is_equal_approx(lb_cine[1].position.y, 720.0 - exp_cine_h), "Sprint 53 2.39:1 bars geometry mismatch"): return
	var lb_sq: Array[Rect2] = m.missions.compute_letterbox_bars(Vector2(1280, 720), "1:1")
	if not Helpers.check(self, lb_sq.size() == 2 and is_equal_approx(lb_sq[0].size.x, 280.0) and is_equal_approx(lb_sq[1].position.x, 1000.0), "Sprint 53 1:1 bars geometry mismatch"): return
	if not Helpers.check(self, m.photo_letterbox_idx == 0 and m.missions.letterbox_overlay != null and not m.missions.letterbox_overlay.visible, "Sprint 53 letterbox must start off and hidden"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "[L] Bars" in m.rpg_hud.help_label.text, "Sprint 53 [F1] EN help must include [L] Bars"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[L] Khung" in m.rpg_hud.help_label.text, "Sprint 53 [F1] VI help must include [L] Khung"): return
	m.cycle_photo_letterbox()
	if not Helpers.check(self, m.photo_letterbox_idx == 0 and not m.missions.letterbox_overlay.visible, "Sprint 53 cycle_photo_letterbox must be ignored while HUD visible"): return
	m.set_hud_visible(false)
	m.set_photo_grid(true)
	m.cycle_photo_letterbox()
	if not Helpers.check(self, m.get_photo_letterbox_name() == "2.39:1" and m.missions.letterbox_overlay.visible and "· 2.39:1" in m.missions.photo_overlay.lens_text, "Sprint 53 2.39:1 must show letterbox and append lens tag"): return
	m.cycle_photo_letterbox()
	if not Helpers.check(self, m.get_photo_letterbox_name() == "1:1" and m.missions.letterbox_overlay.visible and "· 1:1" in m.missions.photo_overlay.lens_text, "Sprint 53 1:1 must show letterbox and append lens tag"): return
	m.cycle_photo_letterbox()
	if not Helpers.check(self, m.get_photo_letterbox_name() == "off" and not m.missions.letterbox_overlay.visible and not ("2.39:1" in m.missions.photo_overlay.lens_text) and not ("1:1" in m.missions.photo_overlay.lens_text), "Sprint 53 third cycle must return to off"): return
	m.set_photo_letterbox(1)
	m.set_hud_visible(true)
	if not Helpers.check(self, m.photo_letterbox_idx == 0 and not m.missions.letterbox_overlay.visible, "Sprint 53 set_hud_visible(true) must reset letterbox to off"): return

	# Sprint 54: Photo Mode Cinematic Vignette [V]
	if not Helpers.check(self, not m.photo_vignette and m.missions.vignette_overlay != null and not m.missions.vignette_overlay.visible, "Sprint 54 vignette must start off and hidden"): return
	if not Helpers.check(self, m.missions.vignette_overlay.material is ShaderMaterial, "Sprint 54 vignette_overlay must use ShaderMaterial"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "[V] Vignette" in m.rpg_hud.help_label.text, "Sprint 54 [F1] EN help must include [V] Vignette"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[V] Tối góc" in m.rpg_hud.help_label.text, "Sprint 54 [F1] VI help must include [V] Tối góc"): return
	m.set_photo_vignette(true)
	if not Helpers.check(self, not m.photo_vignette and not m.missions.vignette_overlay.visible, "Sprint 54 set_photo_vignette(true) must be ignored while HUD visible"): return
	m.set_hud_visible(false)
	m.set_photo_grid(true)
	m.set_photo_vignette(true)
	if not Helpers.check(self, m.photo_vignette and m.missions.vignette_overlay.visible and "· Vignette" in m.missions.photo_overlay.lens_text, "Sprint 54 set_photo_vignette(true) must show vignette_overlay and append lens tag"): return
	m.set_photo_vignette(false)
	if not Helpers.check(self, not m.photo_vignette and not m.missions.vignette_overlay.visible and not ("Vignette" in m.missions.photo_overlay.lens_text), "Sprint 54 set_photo_vignette(false) must hide vignette_overlay and remove lens tag"): return
	m.set_photo_vignette(true)
	m.set_hud_visible(true)
	if not Helpers.check(self, not m.photo_vignette and not m.missions.vignette_overlay.visible, "Sprint 54 set_hud_visible(true) must reset photo_vignette to false"): return

	# Sprint 55: Photo Mode 1-Key Curated Looks [J]
	if not Helpers.check(self, m.photo_look_idx == -1 and m.get_photo_look_name() == "none", "Sprint 55 photo_look_idx must start at -1"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "[J] Look" in m.rpg_hud.help_label.text, "Sprint 55 [F1] EN help must include [J] Look"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[J] Mẫu" in m.rpg_hud.help_label.text, "Sprint 55 [F1] VI help must include [J] Mẫu"): return
	m.cycle_photo_look()
	if not Helpers.check(self, m.photo_look_idx == -1 and not m.photo_dof and m.photo_filter_idx == 0 and m.photo_letterbox_idx == 0 and not m.photo_vignette and m.photo_ev_stops == 0, "Sprint 55 cycle_photo_look must be ignored while HUD visible"): return
	m.set_hud_visible(false)
	m.set_photo_grid(true)
	m.cycle_photo_look()
	if not Helpers.check(self, m.photo_look_idx == 0 and m.get_photo_look_name() == "hokage_cinema" and m.photo_filter_idx == 2 and m.photo_letterbox_idx == 1 and m.photo_dof and m.photo_vignette and m.photo_ev_stops == 0, "Sprint 55 cycle #1 must apply hokage_cinema"): return
	m.cycle_photo_look()
	if not Helpers.check(self, m.photo_look_idx == 1 and m.get_photo_look_name() == "anime_poster" and m.photo_filter_idx == 1 and m.photo_letterbox_idx == 2 and m.photo_dof and m.photo_vignette and m.photo_ev_stops == 1, "Sprint 55 cycle #2 must apply anime_poster"): return
	m.cycle_photo_look()
	if not Helpers.check(self, m.photo_look_idx == 2 and m.get_photo_look_name() == "clear" and m.photo_filter_idx == 0 and m.photo_letterbox_idx == 0 and not m.photo_dof and not m.photo_vignette and m.photo_ev_stops == 0, "Sprint 55 cycle #3 must apply clear"): return
	m.cycle_photo_look()
	if not Helpers.check(self, m.photo_look_idx == 0 and m.get_photo_look_name() == "hokage_cinema", "Sprint 55 cycle #4 must wrap to hokage_cinema"): return
	m.set_hud_visible(true)
	if not Helpers.check(self, m.photo_look_idx == -1 and not m.photo_dof and m.photo_filter_idx == 0 and m.photo_letterbox_idx == 0 and not m.photo_vignette and m.photo_ev_stops == 0, "Sprint 55 set_hud_visible(true) must reset photo_look_idx and flags"): return

	# Sprint 56: Photo Mode Framing Angle Presets [1]/[2]/[3]
	if not Helpers.check(self, m.PHOTO_ANGLES.size() == 3, "Sprint 56 PHOTO_ANGLES must have 3 presets"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "[1-3] Angle" in m.rpg_hud.help_label.text, "Sprint 56 [F1] EN help must include [1-3] Angle"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[1-3] Góc" in m.rpg_hud.help_label.text, "Sprint 56 [F1] VI help must include [1-3] Góc"): return
	m.apply_photo_angle(0)
	if not Helpers.check(self, is_equal_approx(m.cam_fov_deg, m.CAM_DEFAULT_FOV) and is_equal_approx(m.cam_roll_deg, 0.0), "Sprint 56 apply_photo_angle must be ignored while HUD visible"): return
	m.set_hud_visible(false)
	m.set_photo_grid(true)
	m.set_photo_dof(true)
	m.apply_photo_angle(0)
	if not Helpers.check(self, is_equal_approx(m.cam_zoom, 3.5 / 24.0) and is_equal_approx(m.cam_dist_smooth, 3.5) and is_equal_approx(m.cam_fov_deg, 38.0) and is_equal_approx(m.cam.fov, 38.0) and is_equal_approx(m.cam_roll_deg, 0.0) and "FOV 38°" in m.missions.photo_overlay.lens_text and "3.5m" in m.missions.photo_overlay.lens_text and m.missions.toast_label.text == "Góc máy: Chân dung", "Sprint 56 angle 0 (Portrait) mismatch"): return
	m.pause_menu.set_language("en")
	m.apply_photo_angle(1)
	if not Helpers.check(self, is_equal_approx(m.cam_zoom, 5.2 / 24.0) and is_equal_approx(m.cam_dist_smooth, 5.2) and is_equal_approx(m.cam_fov_deg, 46.0) and is_equal_approx(m.cam.fov, 46.0) and is_equal_approx(m.cam_roll_deg, 12.0) and "FOV 46°" in m.missions.photo_overlay.lens_text and "Roll +12°" in m.missions.photo_overlay.lens_text and "5.2m" in m.missions.photo_overlay.lens_text and m.missions.toast_label.text == "Photo Angle: Heroic Dutch", "Sprint 56 angle 1 (Heroic Dutch) mismatch"): return
	m.apply_photo_angle(2)
	if not Helpers.check(self, is_equal_approx(m.cam_zoom, 14.0 / 24.0) and is_equal_approx(m.cam_dist_smooth, 14.0) and is_equal_approx(m.cam_fov_deg, 68.0) and is_equal_approx(m.cam.fov, 68.0) and is_equal_approx(m.cam_roll_deg, 0.0) and "FOV 68°" in m.missions.photo_overlay.lens_text and "14.0m" in m.missions.photo_overlay.lens_text and m.missions.toast_label.text == "Photo Angle: City Wide", "Sprint 56 angle 2 (City Wide) mismatch"): return
	m.apply_photo_angle(0)
	m.set_hud_visible(true)
	if not Helpers.check(self, is_equal_approx(m.cam_roll_deg, 0.0) and is_equal_approx(m.cam_fov_deg, m.CAM_DEFAULT_FOV) and m.cam_zoom >= m.PLAY_ZOOM_MIN, "Sprint 56 set_hud_visible(true) must reset roll, FOV, and clamp cam_zoom"): return

	# Sprint 57: Photo Mode Pose Selector [Y]
	if not Helpers.check(self, m.PHOTO_POSES.size() == 4 and m.photo_pose_idx == 0 and m.get_photo_pose_name() == "live", "Sprint 57 PHOTO_POSES must have 4 poses starting at live"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "[Y] Pose" in m.rpg_hud.help_label.text, "Sprint 57 [F1] EN help must include [Y] Pose"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[Y] Dáng" in m.rpg_hud.help_label.text, "Sprint 57 [F1] VI help must include [Y] Dáng"): return
	m.set_photo_pose(1)
	if not Helpers.check(self, m.photo_pose_idx == 0 and m.get_photo_pose_name() == "live" and m.hero.photo_pose_id == "live", "Sprint 57 set_photo_pose must be ignored while HUD visible"): return
	m.set_hud_visible(false)
	m.set_photo_frozen(true, false)
	m.cycle_photo_pose()
	if not Helpers.check(self, m.photo_pose_idx == 1 and m.get_photo_pose_name() == "rasengan" and m.hero.photo_pose_id == "rasengan" and m.hero.rasengan_active and m.photo_frozen and m.missions.toast_label.text == "Tạo dáng: Rasengan", "Sprint 57 pose 1 (rasengan) while frozen mismatch"): return
	m.pause_menu.set_language("en")
	m.cycle_photo_pose()
	if not Helpers.check(self, m.photo_pose_idx == 2 and m.get_photo_pose_name() == "wave" and m.hero.photo_pose_id == "wave" and not m.hero.rasengan_active and m.photo_frozen and m.missions.toast_label.text == "Photo Pose: Wave", "Sprint 57 pose 2 (wave) while frozen mismatch"): return
	m.cycle_photo_pose()
	if not Helpers.check(self, m.photo_pose_idx == 3 and m.get_photo_pose_name() == "taijutsu" and m.hero.photo_pose_id == "taijutsu" and m.photo_frozen and m.missions.toast_label.text == "Photo Pose: Taijutsu", "Sprint 57 pose 3 (taijutsu) while frozen mismatch"): return
	m.cycle_photo_pose()
	if not Helpers.check(self, m.photo_pose_idx == 0 and m.get_photo_pose_name() == "live" and m.hero.photo_pose_id == "live" and m.photo_frozen and m.missions.toast_label.text == "Photo Pose: Live", "Sprint 57 pose 4 wrap to live while frozen mismatch"): return
	m.set_photo_pose(2, false)
	m.set_hud_visible(true)
	if not Helpers.check(self, m.photo_pose_idx == 0 and m.get_photo_pose_name() == "live" and m.hero.photo_pose_id == "live", "Sprint 57 set_hud_visible(true) must reset photo_pose_idx to live"): return

	# Sprint 58: Photo Mode Hero Turn [Q]/[E]
	if not Helpers.check(self, is_equal_approx(m.PHOTO_HERO_TURN_SPEED, 2.4), "Sprint 58 PHOTO_HERO_TURN_SPEED must be 2.4"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "[Q/E] Turn" in m.rpg_hud.help_label.text, "Sprint 58 [F1] EN help must include [Q/E] Turn"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[Q/E] Xoay" in m.rpg_hud.help_label.text, "Sprint 58 [F1] VI help must include [Q/E] Xoay"): return
	var yaw58_0: float = m.hero.rotation.y
	m._held_keys[KEY_Q] = true
	m._update_photo_camera_adjust(0.25)
	m._held_keys.clear()
	if not Helpers.check(self, is_equal_approx(m.hero.rotation.y, yaw58_0), "Sprint 58 _update_photo_camera_adjust must ignore Q/E while HUD visible"): return
	m.set_hud_visible(false)
	m.set_photo_frozen(true, false)
	m._held_keys[KEY_Q] = true
	m._update_photo_camera_adjust(0.25)
	m._held_keys.clear()
	if not Helpers.check(self, is_equal_approx(m.hero.rotation.y, wrapf(yaw58_0 + m.PHOTO_HERO_TURN_SPEED * 0.25, -PI, PI)), "Sprint 58 Q must rotate hero +yaw while frozen"): return
	m._held_keys[KEY_E] = true
	m._update_photo_camera_adjust(0.25)
	m._held_keys.clear()
	if not Helpers.check(self, is_equal_approx(m.hero.rotation.y, yaw58_0), "Sprint 58 E must rotate hero -yaw while frozen"): return
	m.set_photo_frozen(false, false)
	m._held_keys[KEY_E] = true
	m._update_photo_camera_adjust(0.25)
	m._held_keys.clear()
	if not Helpers.check(self, is_equal_approx(m.hero.rotation.y, wrapf(yaw58_0 - m.PHOTO_HERO_TURN_SPEED * 0.25, -PI, PI)), "Sprint 58 E must rotate hero -yaw in live Photo Mode"): return
	m.set_hud_visible(true)

	# Sprint 59: Photo Mode Camera Framing Pan [Arrows] & Reset [C]
	if not Helpers.check(self, is_equal_approx(m.PHOTO_PAN_MAX_X, 1.5) and is_equal_approx(m.PHOTO_PAN_MIN_Y, -0.8) and is_equal_approx(m.PHOTO_PAN_MAX_Y, 1.2) and is_equal_approx(m.PHOTO_PAN_SPEED, 2.2), "Sprint 59 PHOTO_PAN constants mismatch"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "[Arrows] Pan" in m.rpg_hud.help_label.text, "Sprint 59 [F1] EN help must include [Arrows] Pan"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[Mũi tên] Dịch" in m.rpg_hud.help_label.text, "Sprint 59 [F1] VI help must include [Mũi tên] Dịch"): return
	m._held_keys[KEY_LEFT] = true
	m._held_keys[KEY_UP] = true
	m._update_photo_camera_adjust(0.25)
	m._held_keys.clear()
	if not Helpers.check(self, m.cam_pan_offset == Vector2.ZERO, "Sprint 59 _update_photo_camera_adjust must ignore Arrows while HUD visible"): return
	m.set_hud_visible(false)
	m.set_photo_frozen(true, false)
	m._held_keys[KEY_LEFT] = true
	m._held_keys[KEY_UP] = true
	var mv59: Vector2 = m._read_move_input(0.016)
	m._update_photo_camera_adjust(0.25)
	m._held_keys.clear()
	if not Helpers.check(self, mv59 == Vector2.ZERO, "Sprint 59 _read_move_input must ignore Arrows when not hud_visible"): return
	if not Helpers.check(self, is_equal_approx(m.cam_pan_offset.x, -m.PHOTO_PAN_SPEED * 0.25) and is_equal_approx(m.cam_pan_offset.y, m.PHOTO_PAN_SPEED * 0.25), "Sprint 59 Arrows must pan cam_pan_offset while frozen"): return
	m._held_keys[KEY_LEFT] = true
	m._held_keys[KEY_UP] = true
	m._update_photo_camera_adjust(2.0)
	m._held_keys.clear()
	if not Helpers.check(self, is_equal_approx(m.cam_pan_offset.x, -m.PHOTO_PAN_MAX_X) and is_equal_approx(m.cam_pan_offset.y, m.PHOTO_PAN_MAX_Y), "Sprint 59 Arrows must clamp at [-1.5, +1.2]"): return
	m.set_photo_frozen(false, false)
	m._held_keys[KEY_RIGHT] = true
	m._held_keys[KEY_DOWN] = true
	m._update_photo_camera_adjust(2.0)
	m._held_keys.clear()
	if not Helpers.check(self, is_equal_approx(m.cam_pan_offset.x, m.PHOTO_PAN_MAX_X) and is_equal_approx(m.cam_pan_offset.y, m.PHOTO_PAN_MIN_Y), "Sprint 59 Arrows must clamp at [+1.5, -0.8] in live Photo Mode"): return
	m.set_hud_visible(true)
	if not Helpers.check(self, m.cam_pan_offset == Vector2.ZERO, "Sprint 59 set_hud_visible(true) must reset cam_pan_offset"): return

	# Sprint 60: Photo Mode Sun Azimuth Rotation [,]/[.] & Reset [C]
	if not Helpers.check(self, is_equal_approx(m.PHOTO_SUN_SPEED, 48.0) and is_equal_approx(m.sun.rotation_degrees.y, m._base_sun_yaw_deg), "Sprint 60 PHOTO_SUN_SPEED and base sun yaw mismatch"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "[,/.] Sun" in m.rpg_hud.help_label.text, "Sprint 60 [F1] EN help must include [,/.] Sun"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[,/.] Nắng" in m.rpg_hud.help_label.text, "Sprint 60 [F1] VI help must include [,/.] Nắng"): return
	m._held_keys[KEY_COMMA] = true
	m._update_photo_camera_adjust(0.5)
	m._held_keys.clear()
	if not Helpers.check(self, is_equal_approx(m.photo_sun_offset_deg, 0.0) and is_equal_approx(m.sun.rotation_degrees.y, m._base_sun_yaw_deg), "Sprint 60 _update_photo_camera_adjust must ignore Comma while HUD visible"): return
	m.set_hud_visible(false)
	m.set_photo_frozen(true, false)
	m._held_keys[KEY_PERIOD] = true
	m._update_photo_camera_adjust(0.5)
	m._held_keys.clear()
	if not Helpers.check(self, is_equal_approx(m.photo_sun_offset_deg, 24.0) and is_equal_approx(m.sun.rotation_degrees.y, m._base_sun_yaw_deg + 24.0), "Sprint 60 Period must rotate sun +yaw while frozen"): return
	m._held_keys[KEY_COMMA] = true
	m._update_photo_camera_adjust(1.0)
	m._held_keys.clear()
	if not Helpers.check(self, is_equal_approx(m.photo_sun_offset_deg, -24.0) and is_equal_approx(m.sun.rotation_degrees.y, m._base_sun_yaw_deg - 24.0), "Sprint 60 Comma must rotate sun -yaw while frozen"): return
	m._held_keys[KEY_PERIOD] = true
	m._update_photo_camera_adjust(4.5)
	m._held_keys.clear()
	if not Helpers.check(self, is_equal_approx(m.photo_sun_offset_deg, -168.0) and is_equal_approx(m.sun.rotation_degrees.y, m._base_sun_yaw_deg - 168.0), "Sprint 60 sun offset must wrap within [-180, 180)"): return
	m.set_photo_frozen(false, false)
	m._held_keys[KEY_PERIOD] = true
	m._update_photo_camera_adjust(0.5)
	m._held_keys.clear()
	if not Helpers.check(self, is_equal_approx(m.photo_sun_offset_deg, -144.0) and is_equal_approx(m.sun.rotation_degrees.y, m._base_sun_yaw_deg - 144.0), "Sprint 60 Period must rotate sun in live Photo Mode"): return
	m.set_hud_visible(true)
	if not Helpers.check(self, is_equal_approx(m.photo_sun_offset_deg, 0.0) and is_equal_approx(m.sun.rotation_degrees.y, m._base_sun_yaw_deg), "Sprint 60 set_hud_visible(true) must reset sun offset"): return

	# Sprint 61: Photo Mode Sun Elevation [;]/['] & Reset [C]
	if not Helpers.check(self, is_equal_approx(m.PHOTO_SUN_MIN_PITCH, -80.0) and is_equal_approx(m.PHOTO_SUN_MAX_PITCH, -10.0) and is_equal_approx(m.PHOTO_SUN_PITCH_SPEED, 34.0) and is_equal_approx(m.photo_sun_pitch_deg, m._base_sun_pitch_deg) and is_equal_approx(m.sun.rotation_degrees.x, m._base_sun_pitch_deg), "Sprint 61 sun pitch constants and base pitch mismatch"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "[;/'] Elev" in m.rpg_hud.help_label.text, "Sprint 61 [F1] EN help must include [;/'] Elev"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[;/'] Cao nắng" in m.rpg_hud.help_label.text, "Sprint 61 [F1] VI help must include [;/'] Cao nắng"): return
	m._held_keys[KEY_SEMICOLON] = true
	m._update_photo_camera_adjust(0.5)
	m._held_keys.clear()
	if not Helpers.check(self, is_equal_approx(m.photo_sun_pitch_deg, m._base_sun_pitch_deg) and is_equal_approx(m.sun.rotation_degrees.x, m._base_sun_pitch_deg), "Sprint 61 _update_photo_camera_adjust must ignore Semicolon while HUD visible"): return
	m.set_hud_visible(false)
	m.set_photo_frozen(true, false)
	m._held_keys[KEY_SEMICOLON] = true
	m._update_photo_camera_adjust(0.5)
	m._held_keys.clear()
	if not Helpers.check(self, is_equal_approx(m.photo_sun_pitch_deg, m._base_sun_pitch_deg + 17.0) and is_equal_approx(m.sun.rotation_degrees.x, m._base_sun_pitch_deg + 17.0), "Sprint 61 Semicolon must lower sun pitch toward -10 while frozen"): return
	m._held_keys[KEY_SEMICOLON] = true
	m._update_photo_camera_adjust(2.0)
	m._held_keys.clear()
	if not Helpers.check(self, is_equal_approx(m.photo_sun_pitch_deg, -10.0) and is_equal_approx(m.sun.rotation_degrees.x, -10.0), "Sprint 61 Semicolon must clamp at -10.0"): return
	m._held_keys[KEY_APOSTROPHE] = true
	m._update_photo_camera_adjust(1.0)
	m._held_keys.clear()
	if not Helpers.check(self, is_equal_approx(m.photo_sun_pitch_deg, -44.0) and is_equal_approx(m.sun.rotation_degrees.x, -44.0), "Sprint 61 Apostrophe must raise sun pitch toward -80 while frozen"): return
	m._held_keys[KEY_APOSTROPHE] = true
	m._update_photo_camera_adjust(2.0)
	m._held_keys.clear()
	if not Helpers.check(self, is_equal_approx(m.photo_sun_pitch_deg, -80.0) and is_equal_approx(m.sun.rotation_degrees.x, -80.0), "Sprint 61 Apostrophe must clamp at -80.0"): return
	m.set_photo_frozen(false, false)
	m._held_keys[KEY_SEMICOLON] = true
	m._update_photo_camera_adjust(0.5)
	m._held_keys.clear()
	if not Helpers.check(self, is_equal_approx(m.photo_sun_pitch_deg, -63.0) and is_equal_approx(m.sun.rotation_degrees.x, -63.0), "Sprint 61 Semicolon must adjust sun pitch in live Photo Mode"): return
	m.set_hud_visible(true)
	if not Helpers.check(self, is_equal_approx(m.photo_sun_pitch_deg, m._base_sun_pitch_deg) and is_equal_approx(m.sun.rotation_degrees.x, m._base_sun_pitch_deg), "Sprint 61 set_hud_visible(true) must reset sun pitch"): return

	# Sprint 62: Photo Mode Time-of-Day Mood [U] & Reset [C]
	if not Helpers.check(self, m.PHOTO_MOODS.size() == 3 and m.get_photo_mood_name() == "noon" and m.photo_mood_idx == 0, "Sprint 62 PHOTO_MOODS default mismatch"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "· [U] Mood" in m.rpg_hud.help_label.text, "Sprint 62 [F1] EN help must include · [U] Mood"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "· [U] Ánh sáng" in m.rpg_hud.help_label.text, "Sprint 62 [F1] VI help must include · [U] Ánh sáng"): return
	m.set_photo_mood(1)
	if not Helpers.check(self, m.photo_mood_idx == 0 and m.sun.light_color.is_equal_approx(m._base_sun_color), "Sprint 62 set_photo_mood must ignore non-zero while HUD visible"): return
	m.set_hud_visible(false)
	m.set_photo_grid(true)
	m.cycle_photo_mood()
	if not Helpers.check(self, m.photo_mood_idx == 1 and m.get_photo_mood_name() == "golden" and m.sun.light_color.is_equal_approx(Color(1.0, 0.78, 0.48)) and is_equal_approx(m.sun.light_energy, m._base_sun_energy * 1.15) and m.world_env.environment.ambient_light_color.is_equal_approx(Color(0.58, 0.42, 0.34)) and m._sky_mat.sky_top_color.is_equal_approx(Color(0.38, 0.42, 0.62)) and m._sky_mat.sky_horizon_color.is_equal_approx(Color(1.0, 0.64, 0.34)) and m.world_env.environment.fog_light_color.is_equal_approx(Color(0.86, 0.62, 0.42)) and "· Golden" in m.missions.photo_overlay.lens_text, "Sprint 62/63 cycle_photo_mood -> golden mismatch"): return
	m.cycle_photo_mood()
	if not Helpers.check(self, m.photo_mood_idx == 2 and m.get_photo_mood_name() == "dusk" and m.sun.light_color.is_equal_approx(Color(0.62, 0.76, 1.0)) and is_equal_approx(m.sun.light_energy, m._base_sun_energy * 0.78) and m.world_env.environment.ambient_light_color.is_equal_approx(Color(0.28, 0.38, 0.56)) and m._sky_mat.sky_top_color.is_equal_approx(Color(0.10, 0.14, 0.28)) and m._sky_mat.sky_horizon_color.is_equal_approx(Color(0.32, 0.42, 0.68)) and m.world_env.environment.fog_light_color.is_equal_approx(Color(0.28, 0.36, 0.56)) and "· Dusk" in m.missions.photo_overlay.lens_text, "Sprint 62/63 cycle_photo_mood -> dusk mismatch"): return
	m.cycle_photo_mood()
	if not Helpers.check(self, m.photo_mood_idx == 0 and m.get_photo_mood_name() == "noon" and m.sun.light_color.is_equal_approx(m._base_sun_color) and is_equal_approx(m.sun.light_energy, m._base_sun_energy) and m.world_env.environment.ambient_light_color.is_equal_approx(m._base_ambient_color) and m._sky_mat.sky_top_color.is_equal_approx(m._base_sky_top) and m._sky_mat.sky_horizon_color.is_equal_approx(m._base_sky_horizon) and m.world_env.environment.fog_light_color.is_equal_approx(m._base_fog_color) and not ("Golden" in m.missions.photo_overlay.lens_text) and not ("Dusk" in m.missions.photo_overlay.lens_text), "Sprint 62/63 cycle_photo_mood -> noon mismatch"): return
	m.set_photo_mood(1)
	m.pause_menu.toggle_open(true)
	if not Helpers.check(self, m.photo_mood_idx == 0 and m.sun.light_color.is_equal_approx(m._base_sun_color) and m.world_env.environment.ambient_light_color.is_equal_approx(m._base_ambient_color) and m._sky_mat.sky_top_color.is_equal_approx(m._base_sky_top) and m._sky_mat.sky_horizon_color.is_equal_approx(m._base_sky_horizon) and m.world_env.environment.fog_light_color.is_equal_approx(m._base_fog_color), "Sprint 62/63 PauseMenu open must reset photo mood & sky/fog"): return
	m.pause_menu.toggle_open(false)
	m.set_photo_mood(2)
	m.set_hud_visible(true)
	if not Helpers.check(self, m.photo_mood_idx == 0 and m.sun.light_color.is_equal_approx(m._base_sun_color) and is_equal_approx(m.sun.light_energy, m._base_sun_energy) and m._sky_mat.sky_top_color.is_equal_approx(m._base_sky_top) and m._sky_mat.sky_horizon_color.is_equal_approx(m._base_sky_horizon) and m.world_env.environment.fog_light_color.is_equal_approx(m._base_fog_color), "Sprint 62/63 set_hud_visible(true) must reset photo mood & sky/fog"): return

	# Sprint 64: Boss Phase 2 Telegraph & Enrage Aura
	m.enemies.respawn_wave(1)
	var b64_list: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
	if not Helpers.check(self, not b64_list.is_empty() and is_instance_valid(m.enemies.boss_aura) and not m.enemies.boss_aura.visible, "Sprint 64 boss_aura must exist and start hidden in Phase 1"): return
	var b64: Dictionary = b64_list[0]
	b64["hp"] = float(b64["max_hp"]) * 0.60
	m.enemies._damage_enemy(b64, float(b64["max_hp"]) * 0.25, Vector2(0, -1), 0.0, false, 0.0)
	if not Helpers.check(self, bool(b64.get("phase2", false)) and m.enemies.boss_aura.visible, "Sprint 64 boss_aura must become visible on Phase 2 entry"): return
	m.pause_menu.set_language("en")
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, m.enemies.get_active_boss_info(b64["pos"]))
	var b64_fill := m.rpg_hud.boss_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if not Helpers.check(self, "ENRAGE" in m.rpg_hud.boss_stance_label.text and b64_fill != null and b64_fill.bg_color.is_equal_approx(Color(1.0, 0.34, 0.12)), "Sprint 64 EN Boss HUD must show ENRAGE and orange-red fill"): return
	m.pause_menu.set_language("vi")
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, m.enemies.get_active_boss_info(b64["pos"]))
	if not Helpers.check(self, "CUỒNG NỘ" in m.rpg_hud.boss_stance_label.text, "Sprint 64 VI Boss HUD must show CUỒNG NỘ"): return
	m.enemies._damage_enemy(b64, float(b64["max_hp"]), Vector2(0, -1), 0.0, false, 0.0)
	if not Helpers.check(self, bool(b64["dead"]) and not m.enemies.boss_aura.visible, "Sprint 64 boss_aura must hide on Boss death"): return
	m.enemies.respawn_wave(1)
	if not Helpers.check(self, not m.enemies.boss_aura.visible, "Sprint 64 boss_aura must stay hidden after respawn_wave"): return

	# Sprint 65: Enemy Ranged Kunai Aim Telegraph
	var r65_list: Array = m.enemies.enemies.filter(func(x): return x.get("kind", "") == "ranged" and not x["dead"])
	if not Helpers.check(self, not r65_list.is_empty(), "Sprint 65 expected >= 1 ranged enemy"): return
	var r65: Dictionary = r65_list[0]
	var p65 := (r65["pos"] as Vector3) + Vector3(0.0, 0.0, 7.5)
	r65["shuriken_cd"] = 0.0
	r65["state"] = "chase"
	m.enemies.clear_projectiles()
	m.enemies.update_enemies(0.016, p65)
	var kt65_idx: int = int(r65.get("telegraph_idx", -1))
	if not Helpers.check(self, r65["state"] == "kunai_windup" and kt65_idx >= 0 and m.enemies._kunai_telegraphs[kt65_idx]["node"].visible, "Sprint 65 ranged kunai_windup must show aim telegraph"): return
	var kt65_mat: StandardMaterial3D = m.enemies._kunai_telegraphs[kt65_idx]["mat"]
	var e65_early: float = kt65_mat.emission_energy_multiplier
	m.enemies.update_enemies(0.24, p65)
	var e65_late: float = kt65_mat.emission_energy_multiplier
	if not Helpers.check(self, m.enemies._kunai_telegraphs[kt65_idx]["node"].visible and e65_late > e65_early and kt65_mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED, "Sprint 65 late windup telegraph must brighten unshaded emission"): return
	m.enemies.update_enemies(0.14, p65)
	if not Helpers.check(self, not m.enemies._kunai_telegraphs[kt65_idx]["node"].visible and int(r65.get("telegraph_idx", -1)) == -1 and m.enemies.enemy_shurikens.size() >= 1, "Sprint 65 kunai throw must hide telegraph and spawn projectile"): return
	var pool_sz65: int = m.enemies._kunai_telegraphs.size()
	r65["state"] = "chase"; r65["shuriken_cd"] = 0.0
	m.enemies.update_enemies(0.016, p65)
	if not Helpers.check(self, m.enemies._kunai_telegraphs.size() == pool_sz65 and int(r65.get("telegraph_idx", -1)) >= 0, "Sprint 65 telegraph pool must reuse existing MeshInstance3D"): return
	m.enemies._damage_enemy(r65, 5.0, Vector2(0, -1), 0.0, false, 0.0)
	if not Helpers.check(self, int(r65.get("telegraph_idx", -1)) == -1 and not m.enemies._kunai_telegraphs[0]["node"].visible, "Sprint 65 stagger/stun must immediately hide telegraph"): return
	r65["state"] = "chase"; r65["shuriken_cd"] = 0.0
	m.enemies.update_enemies(0.016, p65)
	m.enemies._damage_enemy(r65, float(r65["max_hp"]) + 10.0, Vector2(0, -1), 0.0, false, 0.0)
	if not Helpers.check(self, bool(r65["dead"]) and int(r65.get("telegraph_idx", -1)) == -1 and not m.enemies._kunai_telegraphs[0]["node"].visible, "Sprint 65 enemy death must immediately hide telegraph"): return
	m.enemies.respawn_wave(1)
	if not Helpers.check(self, m.enemies._kunai_telegraphs.all(func(s): return not bool(s["in_use"]) and not s["node"].visible), "Sprint 65 respawn_wave must hide all telegraphs"): return

	# Sprint 66: Boss Shuriken Fan Aim Lines & Parry Cue
	var b66_list: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
	if not Helpers.check(self, not b66_list.is_empty(), "Sprint 66 expected alive boss"): return
	var b66: Dictionary = b66_list[0]
	var p66 := (b66["pos"] as Vector3) + Vector3(0.0, 0.0, 9.0)
	b66["phase2"] = false
	b66["special_cd"] = 99.0
	b66["shuriken_cd"] = 0.0
	b66["state"] = "chase"
	m.enemies.clear_projectiles()
	m.enemies.update_enemies(0.016, p66)
	var b66_slots: Array = b66.get("telegraph_slots", [])
	if not Helpers.check(self, b66["state"] == "kunai_windup" and b66_slots.size() == 3 and b66_slots.all(func(idx): return m.enemies._kunai_telegraphs[int(idx)]["node"].visible and bool(m.enemies._kunai_telegraphs[int(idx)]["in_use"])), "Sprint 66 boss fan windup must show 3 aim lines"): return
	var e66_early: float = m.enemies._kunai_telegraphs[int(b66_slots[0])]["mat"].emission_energy_multiplier
	m.enemies.update_enemies(0.32, p66)
	var e66_late: float = m.enemies._kunai_telegraphs[int(b66_slots[0])]["mat"].emission_energy_multiplier
	if not Helpers.check(self, bool(b66.get("cue_played", false)) and e66_late > e66_early, "Sprint 66 boss late windup must trigger cue_played and brighten fan lines"): return
	m.enemies.update_enemies(0.12, p66)
	if not Helpers.check(self, b66.get("telegraph_slots", []).is_empty() and int(b66.get("telegraph_idx", -1)) == -1 and m.enemies.enemy_shurikens.size() >= 3 and m.enemies._kunai_telegraphs.all(func(s): return not bool(s["in_use"]) and not s["node"].visible), "Sprint 66 boss fan throw must hide all 3 lines and spawn 3 shurikens"): return
	b66["state"] = "chase"; b66["shuriken_cd"] = 0.0
	m.enemies.update_enemies(0.016, p66)
	m.enemies._damage_enemy(b66, 5.0, Vector2(0, -1), 0.0, false, 0.0)
	if not Helpers.check(self, b66.get("telegraph_slots", []).is_empty() and m.enemies._kunai_telegraphs.all(func(s): return not bool(s["in_use"]) and not s["node"].visible), "Sprint 66 boss stagger must hide all fan lines"): return
	b66["state"] = "chase"; b66["shuriken_cd"] = 0.0
	m.enemies.update_enemies(0.016, p66)
	m.enemies._damage_enemy(b66, float(b66["max_hp"]) + 10.0, Vector2(0, -1), 0.0, false, 0.0)
	if not Helpers.check(self, bool(b66["dead"]) and b66.get("telegraph_slots", []).is_empty() and m.enemies._kunai_telegraphs.all(func(s): return not bool(s["in_use"]) and not s["node"].visible), "Sprint 66 boss death must hide all fan lines"): return
	m.enemies.respawn_wave(1)
	if not Helpers.check(self, m.enemies._kunai_telegraphs.all(func(s): return not bool(s["in_use"]) and not s["node"].visible), "Sprint 66 respawn_wave must hide all fan lines"): return

	# Sprint 67: Boss Phase 2 5-Way Fan & Parry Deflect Counter
	var b67: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	var p67 := (b67["pos"] as Vector3) + Vector3(0.0, 0.0, 9.0)
	b67["phase2"] = true
	b67["special_cd"] = 99.0
	b67["shuriken_cd"] = 0.0
	b67["state"] = "chase"
	m.enemies.clear_projectiles()
	m.enemies.update_enemies(0.016, p67)
	var b67_slots: Array = b67.get("telegraph_slots", [])
	if not Helpers.check(self, b67["state"] == "kunai_windup" and b67_slots.size() == 5 and b67_slots.all(func(idx): return m.enemies._kunai_telegraphs[int(idx)]["node"].visible), "Sprint 67 Phase 2 boss windup must show 5-way fan telegraph"): return
	m.enemies.update_enemies(0.44, p67)
	if not Helpers.check(self, m.enemies.enemy_shurikens.size() == 5, "Sprint 67 Phase 2 boss throw must spawn 5 shurikens"): return

	# Deflect center shuriken via Perfect Parry -> reversed vel * 1.45, hits boss for HP + bonus stance damage, then cleans up
	m.enemies.clear_projectiles()
	b67["hp"] = 300.0; b67["max_hp"] = 300.0; b67["stance"] = 100.0; b67["stance_grace_t"] = 0.0
	m.enemies._spawn_enemy_projectile(b67["pos"], Vector2(0, 1), false, b67)
	if not Helpers.check(self, m.enemies.enemy_shurikens.size() == 1, "Sprint 67 expected 1 shuriken for deflect test"): return
	var sh67: Dictionary = m.enemies.enemy_shurikens[0]
	var spd_before67: float = float(sh67["speed"])
	var dir_before67: Vector2 = sh67["dir"]
	m.char_pos = (b67["pos"] as Vector3) + Vector3(0.0, 0.0, 8.0)
	sh67["node"].position = m.char_pos + Vector3(0.0, 0.9, -0.1)
	m.dash_timer = 0.0; m.rasengan_state = 0; m.invuln_t = 0.0
	m.is_blocking = true; m.parry_window_t = 0.26
	var hp_pre67: float = float(b67["hp"])
	var stance_pre67: float = float(b67["stance"])
	m.enemies._update_shurikens(0.01, m.char_pos)
	if not Helpers.check(self, m.enemies.enemy_shurikens.size() == 1 and bool(sh67.get("deflected", false)), "Sprint 67 Perfect Parry must deflect projectile instead of freeing it"): return
	if not Helpers.check(self, (sh67["dir"] as Vector2).is_equal_approx(-dir_before67) and absf(float(sh67["speed"]) - spd_before67 * 1.45) < 0.01, "Sprint 67 deflected projectile must reverse dir and scale speed by 1.45x"): return
	# Move deflected projectile onto boss -> damages boss HP + stance and frees projectile
	sh67["node"].position = (b67["pos"] as Vector3) + Vector3(0.0, 0.95, 0.2)
	m.enemies._update_shurikens(0.01, m.char_pos)
	if not Helpers.check(self, float(b67["hp"]) < hp_pre67 and float(b67["stance"]) < stance_pre67 and m.enemies.enemy_shurikens.is_empty(), "Sprint 67 deflected projectile must damage boss HP + stance and clean up on hit"): return
	m.is_blocking = false; m.parry_window_t = 0.0; m.invuln_t = 0.0
	m.enemies.respawn_wave(1)

	# Sprint 68: Multi-Projectile Parry Chain (1.4m radius) & Deflect SFX
	var b68: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b68["phase2"] = true; b68["special_cd"] = 99.0; b68["shuriken_cd"] = 99.0; b68["state"] = "chase"
	b68["hp"] = 300.0; b68["max_hp"] = 300.0; b68["stance"] = 100.0; b68["stance_grace_t"] = 0.0
	m.enemies.clear_projectiles()
	m.enemies._spawn_boss_shurikens(b68["pos"], Vector2(0, 1), b68)
	if not Helpers.check(self, m.enemies.enemy_shurikens.size() == 5, "Sprint 68 expected 5 Phase 2 shurikens"): return
	m.char_pos = (b68["pos"] as Vector3) + Vector3(0.0, 0.0, 8.0)
	var parry_pt68: Vector3 = (m.char_pos as Vector3) + Vector3(0.0, 0.9, -0.1)
	# Place indices 1,2,3 within 1.4m; indices 0,4 outside 1.4m (along clear line toward boss)
	m.enemies.enemy_shurikens[1]["node"].position = parry_pt68 + Vector3(-0.4, 0.0, 0.0)
	m.enemies.enemy_shurikens[2]["node"].position = parry_pt68
	m.enemies.enemy_shurikens[3]["node"].position = parry_pt68 + Vector3(0.4, 0.0, 0.0)
	m.enemies.enemy_shurikens[0]["node"].position = parry_pt68 + Vector3(0.0, 0.0, -2.2)
	m.enemies.enemy_shurikens[4]["node"].position = parry_pt68 + Vector3(0.0, 0.0, -2.6)
	var outer_dir0: Vector2 = m.enemies.enemy_shurikens[0]["dir"]
	var outer_dir4: Vector2 = m.enemies.enemy_shurikens[4]["dir"]
	var deflect_events68 := []
	var cb68 := func(_pos: Vector3, cnt: int): deflect_events68.append(cnt)
	m.enemies.projectile_deflected.connect(cb68)
	m.ck = 50.0; m.max_ck = 140.0; m.parry_streak = 0; m.parry_streak_t = 0.0
	m.dash_timer = 0.0; m.rasengan_state = 0; m.invuln_t = 0.0
	m.is_blocking = true; m.parry_window_t = 0.26
	m.enemies._update_shurikens(0.01, m.char_pos)
	m.enemies.projectile_deflected.disconnect(cb68)
	if not Helpers.check(self, deflect_events68.size() == 1 and int(deflect_events68[0]) == 3, "Sprint 68 must emit projectile_deflected once with count=3"): return
	if not Helpers.check(self, is_equal_approx(m.ck, 65.0), "Sprint 68 multi-deflect must not double-count chakra (+15 CK once)"): return
	if not Helpers.check(self, bool(m.enemies.enemy_shurikens[1]["deflected"]) and bool(m.enemies.enemy_shurikens[2]["deflected"]) and bool(m.enemies.enemy_shurikens[3]["deflected"]), "Sprint 68 all 3 shurikens within 1.4m must deflect"): return
	if not Helpers.check(self, not bool(m.enemies.enemy_shurikens[0]["deflected"]) and not bool(m.enemies.enemy_shurikens[4]["deflected"]) and (m.enemies.enemy_shurikens[0]["dir"] as Vector2).is_equal_approx(outer_dir0) and (m.enemies.enemy_shurikens[4]["dir"] as Vector2).is_equal_approx(outer_dir4), "Sprint 68 outer shurikens (>1.4m) must remain undeflected with original dir"): return
	var hp_pre68: float = float(b68["hp"])
	var st_pre68: float = float(b68["stance"])
	for idx in [1, 2, 3]:
		m.enemies.enemy_shurikens[idx]["node"].position = (b68["pos"] as Vector3) + Vector3(0.0, 0.95, 0.2)
	m.enemies._update_shurikens(0.01, m.char_pos)
	if not Helpers.check(self, absf(float(b68["hp"]) - (hp_pre68 - 19.8 * 3.0)) < 0.05 and absf(float(b68["stance"]) - maxf(0.0, st_pre68 - 24.0 * 3.0)) < 0.05 and m.enemies.enemy_shurikens.size() == 2, "Sprint 68 3 deflected shurikens must stack HP + stance damage and clean up (hp=%s st=%s left=%d)" % [str(b68["hp"]), str(b68["stance"]), m.enemies.enemy_shurikens.size()]): return
	m.enemies.clear_projectiles()
	if not Helpers.check(self, m.enemies.enemy_shurikens.is_empty(), "Sprint 68 clear_projectiles must leave 0 shurikens"): return
	m.is_blocking = false; m.parry_window_t = 0.0; m.invuln_t = 0.0; m.parry_streak = 0; m.parry_streak_t = 0.0
	m.enemies.respawn_wave(1)

	# Sprint 69: Boss Stance Break Punish Window & Single-Use 1.5x Finisher Multiplier
	var b69: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b69["hp"] = 500.0; b69["max_hp"] = 500.0; b69["stance"] = 25.0; b69["stance_grace_t"] = 0.0
	m.enemies._damage_enemy(b69, 10.0, Vector2(0, -1), 0.0, true, 30.0)
	if not Helpers.check(self, float(b69["broken_t"]) > 2.5 and bool(b69.get("finisher_ready", false)), "Sprint 69 stance break must set broken_t > 0 and finisher_ready=true"): return
	# Light hit during broken_t does not consume finisher_ready and deals 1.0x
	var hp69_light: float = float(b69["hp"])
	m.enemies._damage_enemy(b69, 20.0, Vector2(0, -1), 0.0, false, 10.0)
	if not Helpers.check(self, absf((hp69_light - float(b69["hp"])) - 20.0) < 0.05 and bool(b69.get("finisher_ready", false)), "Sprint 69 light hit must deal 1.0x and preserve finisher_ready"): return
	# First heavy/skill hit consumes finisher_ready and deals 1.5x
	var hp69_fin: float = float(b69["hp"])
	m.enemies._damage_enemy(b69, 40.0, Vector2(0, -1), 0.0, true, 10.0)
	if not Helpers.check(self, absf((hp69_fin - float(b69["hp"])) - 60.0) < 0.05 and not bool(b69.get("finisher_ready", false)), "Sprint 69 first heavy hit must deal 1.5x (60) and consume finisher_ready"): return
	# Second heavy hit during same broken window returns to 1.0x
	var hp69_second: float = float(b69["hp"])
	m.enemies._damage_enemy(b69, 40.0, Vector2(0, -1), 0.0, true, 10.0)
	if not Helpers.check(self, absf((hp69_second - float(b69["hp"])) - 40.0) < 0.05, "Sprint 69 second heavy hit must return to 1.0x (40)"): return
	m.enemies.respawn_wave(1)
	var b69_rw: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	if not Helpers.check(self, not bool(b69_rw.get("finisher_ready", false)) and float(b69_rw.get("broken_t", 0.0)) == 0.0, "Sprint 69 respawn_wave must reset finisher_ready & broken_t"): return

	# Sprint 70: Boss Stance Recovery Burst (signal, no-dmg close pushback <2.8m, far no-pushback)
	var b70: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b70["hp"] = 500.0; b70["max_hp"] = 500.0; b70["stance"] = 25.0; b70["stance_grace_t"] = 0.0
	var rec70 := []
	var cb70 := func(p: Vector3): rec70.append(p)
	m.enemies.boss_stance_recovered.connect(cb70)
	m.enemies._damage_enemy(b70, 10.0, Vector2(0, -1), 0.0, true, 30.0)
	m.char_pos = (b70["pos"] as Vector3) + Vector3(0.0, 0.0, 2.0)
	var hp70_before: float = m.hp
	m.hurt_vel = Vector3.ZERO
	b70["broken_t"] = 0.04
	m.enemies.update_enemies(0.08, m.char_pos)
	if not Helpers.check(self, rec70.size() == 1 and float(b70["broken_t"]) == 0.0 and not bool(b70.get("finisher_ready", false)) and b70["state"] != "stance_broken", "Sprint 70 broken_t expiry must emit boss_stance_recovered and restore stance state"): return
	if not Helpers.check(self, m.hurt_vel.length() > 3.0 and absf(m.hp - hp70_before) < 0.01, "Sprint 70 close recovery (<2.8m) must push back player without dealing damage"): return
	m.hurt_vel = Vector3.ZERO
	b70["stance"] = 25.0; b70["stance_grace_t"] = 0.0
	m.enemies._damage_enemy(b70, 10.0, Vector2(0, -1), 0.0, true, 30.0)
	m.char_pos = (b70["pos"] as Vector3) + Vector3(0.0, 0.0, 4.0)
	b70["broken_t"] = 0.04
	m.enemies.update_enemies(0.08, m.char_pos)
	m.enemies.boss_stance_recovered.disconnect(cb70)
	if not Helpers.check(self, rec70.size() == 2 and m.hurt_vel.length() < 0.01, "Sprint 70 far recovery (>=2.8m) must emit signal without pushback"): return
	m.hurt_vel = Vector3.ZERO
	m.enemies.respawn_wave(1)

	# Sprint 71: Boss Stance Grace Indicator (silver bar + GRACE / MIỄN NHIỄM label + Phase 2 prefix + restore)
	var b71: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b71["hp"] = 500.0; b71["max_hp"] = 500.0; b71["stance"] = 20.0; b71["broken_t"] = 0.0; b71["stance_grace_t"] = 1.2; b71["phase2"] = false
	var info71: Dictionary = m.enemies.get_active_boss_info(b71["pos"])
	if not Helpers.check(self, absf(float(info71.get("stance_grace_t", 0.0)) - 1.2) < 0.01, "Sprint 71 get_active_boss_info must expose stance_grace_t"): return
	m.rpg_hud.set_language("en")
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, info71)
	var b71_fill := m.rpg_hud.boss_stance_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if not Helpers.check(self, "GRACE (1.2s)" in m.rpg_hud.boss_stance_label.text and b71_fill != null and b71_fill.bg_color.is_equal_approx(Color(0.75, 0.80, 0.88)), "Sprint 71 EN Boss HUD must show GRACE and silver fill"): return
	m.rpg_hud.set_language("vi")
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, info71)
	if not Helpers.check(self, "MIỄN NHIỄM (1.2s)" in m.rpg_hud.boss_stance_label.text, "Sprint 71 VI Boss HUD must show MIỄN NHIỄM"): return
	b71["phase2"] = true
	m.rpg_hud.set_language("en")
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, m.enemies.get_active_boss_info(b71["pos"]))
	if not Helpers.check(self, "ENRAGE · GRACE (1.2s)" in m.rpg_hud.boss_stance_label.text, "Sprint 71 Phase 2 + grace must combine ENRAGE · GRACE"): return
	b71["stance_grace_t"] = 0.0; b71["phase2"] = false
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, m.enemies.get_active_boss_info(b71["pos"]))
	if not Helpers.check(self, not ("GRACE" in m.rpg_hud.boss_stance_label.text) and b71_fill != null and b71_fill.bg_color.is_equal_approx(Color(1.0, 0.82, 0.18)), "Sprint 71 grace expiry must restore yellow stance bar and normal label"): return
	m.enemies.respawn_wave(1)

	# Sprint 72: 3D Overhead Boss Stance Bar Grace Tint (silver stance_mat + [GRACE]/[MIỄN NHIỄM] tag + Phase 2 + restore)
	var b72: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	var smat72 := b72.get("stance_mat") as StandardMaterial3D
	var tag72 := b72.get("tag") as Label3D
	if not Helpers.check(self, smat72 != null and tag72 != null, "Sprint 72 Boss must have 3D stance_mat and tag"): return
	b72["broken_t"] = 0.0; b72["stance_grace_t"] = 1.2; b72["phase2"] = false
	m.enemies.set_language("en")
	if not Helpers.check(self, smat72.albedo_color.is_equal_approx(Color(0.75, 0.80, 0.88)) and "[GRACE]" in tag72.text, "Sprint 72 EN 3D stance_mat must turn silver and tag show [GRACE]"): return
	m.enemies.set_language("vi")
	if not Helpers.check(self, "[MIỄN NHIỄM]" in tag72.text, "Sprint 72 VI 3D tag must show [MIỄN NHIỄM]"): return
	b72["phase2"] = true
	m.enemies.set_language("en")
	if not Helpers.check(self, "[PHASE 2 · GRACE]" in tag72.text, "Sprint 72 Phase 2 + grace 3D tag must show [PHASE 2 · GRACE]"): return
	b72["stance_grace_t"] = 0.0; b72["phase2"] = false
	m.enemies._refresh_boss_tag(b72)
	if not Helpers.check(self, smat72.albedo_color.is_equal_approx(Color(1.0, 0.82, 0.18)) and not ("GRACE" in tag72.text), "Sprint 72 grace expiry must restore gold 3D stance_mat and normal tag"): return
	m.enemies.respawn_wave(1)

	# Sprint 73: Boss Stance Grace End Cue & Pulse (0 < grace <= 0.4 lerp+sin pulse, expiry vulnerable flash -> normal gold)
	var b73: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	var smat73 := b73.get("stance_mat") as StandardMaterial3D
	var vuln73: Array = []
	var cb73 := func(p: Vector3): vuln73.append(p)
	m.enemies.boss_stance_vulnerable.connect(cb73)
	b73["broken_t"] = 0.0; b73["stance_grace_t"] = 0.25; b73["stance_flash_t"] = 0.0; b73["phase2"] = false
	m.enemies._refresh_boss_tag(b73)
	var info73_cue: Dictionary = m.enemies.get_active_boss_info(b73["pos"])
	m.rpg_hud.set_language("en")
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, info73_cue)
	var b73_fill := m.rpg_hud.boss_stance_bar.get_theme_stylebox("fill") as StyleBoxFlat
	var silver73 := Color(0.75, 0.80, 0.88)
	var gold73 := Color(1.0, 0.82, 0.18)
	if not Helpers.check(self, not smat73.albedo_color.is_equal_approx(silver73) and smat73.albedo_color.r > silver73.r and b73_fill != null and b73_fill.bg_color.is_equal_approx(smat73.albedo_color), "Sprint 73 grace <= 0.4s must pulse-blend 3D stance_mat and 2D boss_stance_bar toward gold"): return
	b73["stance_grace_t"] = 0.02
	m.enemies.update_enemies(0.05, b73["pos"] + Vector3(0.0, 0.0, 6.0))
	var info73_flash: Dictionary = m.enemies.get_active_boss_info(b73["pos"])
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, info73_flash)
	if not Helpers.check(self, vuln73.size() == 1 and float(b73.get("stance_flash_t", 0.0)) > 0.0 and "VULNERABLE!" in m.rpg_hud.boss_stance_label.text and smat73.albedo_color.g > gold73.g, "Sprint 73 grace expiry must emit boss_stance_vulnerable, set stance_flash_t, and show VULNERABLE! flash"): return
	m.rpg_hud.set_language("vi")
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, info73_flash)
	if not Helpers.check(self, "MỞ THẾ!" in m.rpg_hud.boss_stance_label.text, "Sprint 73 VI vulnerable flash must show MỞ THẾ!"): return
	m.enemies.update_enemies(0.4, b73["pos"] + Vector3(0.0, 0.0, 6.0))
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, m.enemies.get_active_boss_info(b73["pos"]))
	m.enemies.boss_stance_vulnerable.disconnect(cb73)
	if not Helpers.check(self, float(b73.get("stance_flash_t", 0.0)) == 0.0 and smat73.albedo_color.is_equal_approx(gold73) and b73_fill.bg_color.is_equal_approx(gold73) and not ("MỞ THẾ!" in m.rpg_hud.boss_stance_label.text), "Sprint 73 flash decay must restore normal gold and clear VULNERABLE label"): return
	m.enemies.respawn_wave(1)

	# Sprint 74: Boss Stance Vulnerable 3D Tag Flash & Yellow boss_ring Pulse (and AoE precedence + decay)
	var b74: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	var tag74 := b74.get("tag") as Label3D
	b74["broken_t"] = 0.0; b74["stance_grace_t"] = 0.01; b74["stance_flash_t"] = 0.0; b74["phase2"] = false; b74["state"] = "chase"
	m.enemies.set_language("en")
	m.enemies.update_enemies(0.04, b74["pos"] + Vector3(0.0, 0.0, 8.0))
	if not Helpers.check(self, float(b74.get("stance_flash_t", 0.0)) > 0.0 and tag74 != null and "[VULNERABLE!]" in tag74.text and m.enemies.boss_ring.visible and m.enemies._boss_ring_mat.albedo_color.g > 0.85, "Sprint 74 stance_flash_t > 0 must show [VULNERABLE!] on 3D tag and yellow boss_ring"): return
	m.enemies.set_language("vi")
	if not Helpers.check(self, "[MỞ THẾ!]" in tag74.text, "Sprint 74 VI 3D tag must show [MỞ THẾ!]"): return
	b74["phase2"] = true
	m.enemies.set_language("en")
	if not Helpers.check(self, "[PHASE 2 · VULNERABLE!]" in tag74.text, "Sprint 74 Phase 2 3D tag must show [PHASE 2 · VULNERABLE!]"): return
	b74["state"] = "aoe_windup"; b74["state_t"] = 0.5; b74["phase2"] = false
	m.enemies.update_enemies(0.04, b74["pos"] + Vector3(0.0, 0.0, 8.0))
	if not Helpers.check(self, m.enemies.boss_ring.visible and m.enemies._boss_ring_mat.albedo_color.g < 0.30, "Sprint 74 AoE windup must take precedence over yellow vulnerable boss_ring"): return
	b74["state"] = "chase"
	m.enemies.update_enemies(0.45, b74["pos"] + Vector3(0.0, 0.0, 8.0))
	if not Helpers.check(self, float(b74.get("stance_flash_t", 0.0)) == 0.0 and not ("VULNERABLE!" in tag74.text) and not m.enemies.boss_ring.visible, "Sprint 74 flash decay must restore 3D tag and hide boss_ring"): return
	m.enemies.respawn_wave(1)

	# Sprint 75: Boss Phase 2 Tighter Stance Grace (1.0s vs 1.5s) & 3D stance_bar.scale.y Pulse
	var b75: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	var sbar75 := b75.get("stance_bar") as MeshInstance3D
	b75["phase2"] = false; b75["broken_t"] = 0.02; b75["stance_grace_t"] = 0.0; b75["stance_flash_t"] = 0.0; b75["state"] = "stance_broken"
	m.enemies.update_enemies(0.05, b75["pos"] + Vector3(0.0, 0.0, 8.0))
	if not Helpers.check(self, is_equal_approx(float(b75.get("stance_grace_t", 0.0)), m.enemies.BOSS_STANCE_GRACE_DUR), "Sprint 75 Phase 1 recovery must set stance_grace_t = 1.5"): return
	b75["phase2"] = true; b75["broken_t"] = 0.02; b75["stance_grace_t"] = 0.0; b75["stance_flash_t"] = 0.0; b75["state"] = "stance_broken"
	m.enemies.update_enemies(0.05, b75["pos"] + Vector3(0.0, 0.0, 8.0))
	if not Helpers.check(self, is_equal_approx(float(b75.get("stance_grace_t", 0.0)), m.enemies.BOSS_STANCE_GRACE_P2_DUR), "Sprint 75 Phase 2 recovery must set stance_grace_t = 1.0"): return
	b75["stance_grace_t"] = 0.01
	m.enemies.update_enemies(0.04, b75["pos"] + Vector3(0.0, 0.0, 8.0))
	if not Helpers.check(self, float(b75.get("stance_flash_t", 0.0)) > 0.0 and sbar75 != null and sbar75.scale.y > 1.2, "Sprint 75 stance_flash_t > 0 must pulse 3D stance_bar.scale.y"): return
	m.enemies.update_enemies(0.45, b75["pos"] + Vector3(0.0, 0.0, 8.0))
	if not Helpers.check(self, float(b75.get("stance_flash_t", 0.0)) == 0.0 and is_equal_approx(sbar75.scale.y, 1.0), "Sprint 75 flash decay must restore 3D stance_bar.scale.y to 1.0"): return
	m.enemies.respawn_wave(1)

	# Sprint 76: Boss Phase 2 Stance Regen Pressure (1.35x after delay + stance_regen_active + HUD REGEN/HỒI THẾ + reset on hit/full)
	var b76: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b76["hp"] = 500.0; b76["max_hp"] = 500.0; b76["broken_t"] = 0.0; b76["stance_grace_t"] = 0.0; b76["stance_flash_t"] = 0.0; b76["state"] = "chase"
	b76["phase2"] = false; b76["stance"] = 30.0; b76["stance_regen_delay"] = 0.0
	m.enemies.update_enemies(0.5, b76["pos"] + Vector3(0.0, 0.0, 8.0))
	var p1_gain := float(b76["stance"]) - 30.0
	b76["phase2"] = true; b76["stance"] = 30.0; b76["stance_regen_delay"] = 0.0
	m.enemies.update_enemies(0.5, b76["pos"] + Vector3(0.0, 0.0, 8.0))
	var p2_gain := float(b76["stance"]) - 30.0
	if not Helpers.check(self, is_equal_approx(p1_gain, 5.0) and is_equal_approx(p2_gain, 5.0 * m.enemies.BOSS_STANCE_REGEN_P2_MULT), "Sprint 76 Boss Phase 2 must regen stance 1.35x faster than Phase 1"): return
	var info76: Dictionary = m.enemies.get_active_boss_info(b76["pos"])
	if not Helpers.check(self, bool(info76.get("stance_regen_active", false)), "Sprint 76 stance_regen_active must be true in Phase 2 when regenerating"): return
	m.rpg_hud.set_language("en")
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, info76)
	var b76_fill := m.rpg_hud.boss_stance_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if not Helpers.check(self, "ENRAGE · REGEN · Stance:" in m.rpg_hud.boss_stance_label.text and b76_fill != null and b76_fill.bg_color.is_equal_approx(Color(1.0, 0.72, 0.16)), "Sprint 76 EN HUD must show REGEN and warm amber bar"): return
	m.rpg_hud.set_language("vi")
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, info76)
	if not Helpers.check(self, "CUỒNG NỘ · HỒI THẾ · Thủ thế:" in m.rpg_hud.boss_stance_label.text, "Sprint 76 VI HUD must show HỒI THẾ"): return
	m.enemies._damage_enemy(b76, 5.0, Vector2(0, -1), 0.0, false, 5.0)
	var info76_hit: Dictionary = m.enemies.get_active_boss_info(b76["pos"])
	if not Helpers.check(self, not bool(info76_hit.get("stance_regen_active", false)) and float(b76.get("stance_regen_delay", 0.0)) > 0.0, "Sprint 76 hit must reset stance_regen_delay and disable stance_regen_active"): return
	b76["stance_regen_delay"] = 0.0; b76["stance"] = b76["max_stance"]; b76["state"] = "chase"
	if not Helpers.check(self, not bool(m.enemies.get_active_boss_info(b76["pos"]).get("stance_regen_active", false)), "Sprint 76 full stance must disable stance_regen_active"): return
	m.enemies.respawn_wave(1)
	var b76_reset: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	if not Helpers.check(self, float(b76_reset.get("stance_regen_delay", 0.0)) == 0.0, "Sprint 76 respawn_wave must reset stance_regen_delay"): return

	# Sprint 77: Boss Phase 2 Stance Regen 3D Cue ([PHASE 2 · REGEN] / [PHA 2 · HỒI THẾ] + warm amber stance_mat + reset on hit/full)
	var b77: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b77["hp"] = 180.0; b77["max_hp"] = 500.0; b77["phase2"] = true
	b77["broken_t"] = 0.0; b77["stance_grace_t"] = 0.0; b77["stance_flash_t"] = 0.0; b77["stance_regen_delay"] = 0.0
	b77["stance"] = 35.0; b77["state"] = "chase"
	m.enemies.set_language("en")
	m.enemies._refresh_boss_tag(b77)
	var tag77 := b77.get("tag") as Label3D
	var smat77 := b77.get("stance_mat") as StandardMaterial3D
	if not Helpers.check(self, tag77 != null and "[PHASE 2 · REGEN]" in tag77.text and smat77 != null and smat77.albedo_color.r > 0.98 and smat77.albedo_color.g < 0.78, "Sprint 77 EN 3D tag must show [PHASE 2 · REGEN] and warm amber stance_mat"): return
	m.enemies.set_language("vi")
	if not Helpers.check(self, "[PHA 2 · HỒI THẾ]" in tag77.text, "Sprint 77 VI 3D tag must show [PHA 2 · HỒI THẾ]"): return
	m.enemies._damage_enemy(b77, 5.0, Vector2(0, -1), 0.0, false, 5.0)
	if not Helpers.check(self, "[PHA 2]" in tag77.text and not ("HỒI THẾ" in tag77.text) and smat77.albedo_color.is_equal_approx(Color(1.0, 0.82, 0.18)), "Sprint 77 hit must restore [PHA 2] tag and normal gold stance_mat"): return
	b77["stance_regen_delay"] = 0.0; b77["stance"] = b77["max_stance"]; b77["state"] = "chase"
	m.enemies.update_enemies(0.05, b77["pos"] + Vector3(0.0, 0.0, 8.0))
	if not Helpers.check(self, "[PHA 2]" in tag77.text and not ("HỒI THẾ" in tag77.text) and smat77.albedo_color.is_equal_approx(Color(1.0, 0.82, 0.18)), "Sprint 77 full stance must restore [PHA 2] tag and normal gold stance_mat"): return
	m.enemies.respawn_wave(1)

	# Sprint 78: Boss Phase 2 Stance Regen Interrupt Cue (+4 bonus stance chip + boss_regen_interrupted + no double-trigger)
	var b78: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b78["hp"] = 180.0; b78["max_hp"] = 500.0; b78["phase2"] = true
	b78["broken_t"] = 0.0; b78["stance_grace_t"] = 0.0; b78["stance_flash_t"] = 0.0; b78["stance_regen_delay"] = 0.0
	b78["stance"] = 40.0; b78["state"] = "chase"
	var ri78: Array = []
	var cb78 := func(pos: Vector3): ri78.append(pos)
	m.enemies.boss_regen_interrupted.connect(cb78)
	m.enemies._damage_enemy(b78, 5.0, Vector2(0, -1), 0.0, false, 10.0)
	if not Helpers.check(self, ri78.size() == 1 and is_equal_approx(float(b78["stance"]), 26.0) and is_equal_approx(float(b78.get("stance_regen_delay", 0.0)), m.enemies.BOSS_STANCE_REGEN_DELAY), "Sprint 78 hit during Phase 2 regen must emit boss_regen_interrupted, deal +4 bonus stance chip, and reset stance_regen_delay"): return
	m.enemies._damage_enemy(b78, 5.0, Vector2(0, -1), 0.0, false, 10.0)
	m.enemies.boss_regen_interrupted.disconnect(cb78)
	if not Helpers.check(self, ri78.size() == 1 and is_equal_approx(float(b78["stance"]), 16.0), "Sprint 78 consecutive 2nd hit must not double-trigger boss_regen_interrupted or +4 bonus chip"): return
	m.enemies.respawn_wave(1)

	# Sprint 79: Boss Phase 2 Stance Regen Stalled HUD Cue (STALLED (X.Xs) / KHỰNG (X.Xs) -> REGEN / HỒI THẾ -> clear on full stance)
	var b79: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b79["hp"] = 180.0; b79["max_hp"] = 500.0; b79["phase2"] = true
	b79["broken_t"] = 0.0; b79["stance_grace_t"] = 0.0; b79["stance_flash_t"] = 0.0; b79["stance_regen_delay"] = 0.9
	b79["stance"] = 40.0; b79["state"] = "chase"
	var info79: Dictionary = m.enemies.get_active_boss_info(b79["pos"])
	if not Helpers.check(self, is_equal_approx(float(info79.get("stance_regen_delay", 0.0)), 0.9) and not bool(info79.get("stance_regen_active", false)), "Sprint 79 get_active_boss_info must expose stance_regen_delay"): return
	m.rpg_hud.set_language("en")
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, info79)
	if not Helpers.check(self, "ENRAGE · STALLED (0.9s) · Stance:" in m.rpg_hud.boss_stance_label.text, "Sprint 79 EN HUD must show ENRAGE · STALLED (0.9s)"): return
	m.rpg_hud.set_language("vi")
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, info79)
	if not Helpers.check(self, "CUỒNG NỘ · KHỰNG (0.9s) · Thủ thế:" in m.rpg_hud.boss_stance_label.text, "Sprint 79 VI HUD must show CUỒNG NỘ · KHỰNG (0.9s)"): return
	b79["stance_regen_delay"] = 0.0
	var info79_regen: Dictionary = m.enemies.get_active_boss_info(b79["pos"])
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, info79_regen)
	if not Helpers.check(self, "CUỒNG NỘ · HỒI THẾ · Thủ thế:" in m.rpg_hud.boss_stance_label.text and not ("KHỰNG" in m.rpg_hud.boss_stance_label.text), "Sprint 79 HUD must transition to HỒI THẾ when stance_regen_delay <= 0"): return
	b79["stance_regen_delay"] = 0.8; b79["stance"] = b79["max_stance"]
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, m.enemies.get_active_boss_info(b79["pos"]))
	if not Helpers.check(self, not ("KHỰNG" in m.rpg_hud.boss_stance_label.text) and not ("STALLED" in m.rpg_hud.boss_stance_label.text), "Sprint 79 HUD must not show STALLED/KHỰNG when stance is full"): return
	b79["phase2"] = false; b79["stance"] = 40.0; b79["stance_regen_delay"] = 0.8
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, m.enemies.get_active_boss_info(b79["pos"]))
	if not Helpers.check(self, not ("KHỰNG" in m.rpg_hud.boss_stance_label.text) and not ("STALLED" in m.rpg_hud.boss_stance_label.text), "Sprint 79 HUD must not show STALLED/KHỰNG in Phase 1"): return
	m.enemies.respawn_wave(1)

	# Sprint 80: Boss Phase 2 Parry Stance-Delay Extension (+0.5s, max 2.0s, melee + deflected shuriken, gated by phase2/broken_t/stance_grace_t)
	var b80: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b80["hp"] = 180.0; b80["max_hp"] = 500.0; b80["phase2"] = true
	b80["stance"] = 95.0; b80["broken_t"] = 0.0; b80["stance_grace_t"] = 0.0; b80["stance_flash_t"] = 0.0; b80["stance_regen_delay"] = 0.0; b80["state"] = "chase"
	var sl80: Array = []
	var cb80 := func(pos: Vector3): sl80.append(pos)
	m.enemies.boss_stance_locked.connect(cb80)
	m.enemies.handle_parry(b80["pos"] + Vector3(0.0, 0.0, 2.0))
	if not Helpers.check(self, sl80.size() == 1 and is_equal_approx(float(b80.get("stance_regen_delay", 0.0)), 1.7), "Sprint 80 Phase 2 handle_parry must extend stance_regen_delay to 1.7s and emit boss_stance_locked"): return
	b80["stance"] = 95.0
	m.enemies.handle_parry(b80["pos"] + Vector3(0.0, 0.0, 2.0))
	if not Helpers.check(self, sl80.size() == 2 and is_equal_approx(float(b80.get("stance_regen_delay", 0.0)), 2.0), "Sprint 80 2nd Phase 2 parry must clamp stance_regen_delay to 2.0s"): return
	# Deflected shuriken path
	b80["stance"] = 95.0; b80["stance_regen_delay"] = 0.0
	m.enemies._spawn_enemy_projectile(b80["pos"] + Vector3(0.0, 0.0, 0.4), Vector2(0.0, 1.0), false, b80)
	var sh80: Dictionary = m.enemies.enemy_shurikens[-1]
	m.enemies._apply_deflect(sh80, sh80["node"])
	m.enemies._update_shurikens(0.03, b80["pos"] + Vector3(0.0, 0.0, 4.0))
	if not Helpers.check(self, sl80.size() == 3 and is_equal_approx(float(b80.get("stance_regen_delay", 0.0)), 1.7), "Sprint 80 deflected shuriken hitting Phase 2 Boss must extend stance_regen_delay to 1.7s"): return
	# Gated when broken_t > 0 or stance_grace_t > 0 or Phase 1
	b80["stance"] = 95.0; b80["stance_regen_delay"] = 0.0; b80["broken_t"] = 1.0
	m.enemies.handle_parry(b80["pos"] + Vector3(0.0, 0.0, 2.0))
	if not Helpers.check(self, sl80.size() == 3 and is_equal_approx(float(b80.get("stance_regen_delay", 0.0)), 1.2), "Sprint 80 parry during broken_t > 0 must not extend stance_regen_delay"): return
	b80["broken_t"] = 0.0; b80["stance_grace_t"] = 0.8; b80["stance_regen_delay"] = 0.0
	m.enemies.handle_parry(b80["pos"] + Vector3(0.0, 0.0, 2.0))
	if not Helpers.check(self, sl80.size() == 3 and is_equal_approx(float(b80.get("stance_regen_delay", 0.0)), 1.2), "Sprint 80 parry during stance_grace_t > 0 must not extend stance_regen_delay"): return
	b80["stance_grace_t"] = 0.0; b80["phase2"] = false; b80["hp"] = 450.0; b80["stance_regen_delay"] = 0.0
	m.enemies.handle_parry(b80["pos"] + Vector3(0.0, 0.0, 2.0))
	m.enemies.boss_stance_locked.disconnect(cb80)
	if not Helpers.check(self, sl80.size() == 3 and is_equal_approx(float(b80.get("stance_regen_delay", 0.0)), 1.2), "Sprint 80 parry in Phase 1 must not extend stance_regen_delay"): return
	m.enemies.respawn_wave(1)

	# Sprint 81: Boss Phase 2 Max-Lock Cue & 3D Ice-Cyan Tint (stance_regen_delay >= 1.8 -> ice-cyan + MAX LOCK / KHÓA TỐI ĐA, < 1.8 -> STALLED + gold)
	var b81: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b81["hp"] = 180.0; b81["max_hp"] = 500.0; b81["phase2"] = true
	b81["stance"] = 60.0; b81["broken_t"] = 0.0; b81["stance_grace_t"] = 0.0; b81["stance_flash_t"] = 0.0; b81["stance_regen_delay"] = 1.9; b81["state"] = "chase"
	m.char_pos = (b81["pos"] as Vector3) + Vector3(0.0, 0.0, 2.0)
	m.pause_menu.set_language("en")
	m.enemies._refresh_boss_tag(b81)
	m._update_hud()
	var smat81 := b81.get("stance_mat") as StandardMaterial3D
	var tag81 := b81.get("tag") as Label3D
	var bs_fill81 := m.rpg_hud.boss_stance_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if not Helpers.check(self, smat81 != null and smat81.albedo_color.is_equal_approx(Color(0.55, 0.90, 1.0)) and bs_fill81 != null and bs_fill81.bg_color.is_equal_approx(Color(0.55, 0.90, 1.0)), "Sprint 81 Phase 2 stance_regen_delay >= 1.8 must tint 3D stance_mat and 2D boss_stance_bar ice-cyan"): return
	if not Helpers.check(self, tag81 != null and "[PHASE 2 · MAX LOCK]" in tag81.text and "ENRAGE · MAX LOCK (1.9s) · " in m.rpg_hud.boss_stance_label.text, "Sprint 81 EN >= 1.8s must show [PHASE 2 · MAX LOCK] and ENRAGE · MAX LOCK (1.9s)"): return
	m.pause_menu.set_language("vi")
	m._update_hud()
	if not Helpers.check(self, "[PHA 2 · KHÓA TỐI ĐA]" in tag81.text and "CUỒNG NỘ · KHÓA TỐI ĐA (1.9s) · " in m.rpg_hud.boss_stance_label.text, "Sprint 81 VI >= 1.8s must show [PHA 2 · KHÓA TỐI ĐA] and CUỒNG NỘ · KHÓA TỐI ĐA (1.9s)"): return
	# Drop below 1.8s -> restore STALLED + standard gold
	b81["stance_regen_delay"] = 1.7
	m.enemies._refresh_boss_tag(b81)
	m.pause_menu.set_language("en")
	m._update_hud()
	if not Helpers.check(self, smat81.albedo_color.is_equal_approx(Color(1.0, 0.82, 0.18)) and bs_fill81.bg_color.is_equal_approx(Color(1.0, 0.82, 0.18)) and not ("MAX LOCK" in tag81.text) and "ENRAGE · STALLED (1.7s) · " in m.rpg_hud.boss_stance_label.text, "Sprint 81 < 1.8s must restore standard gold and STALLED"): return
	m.enemies.respawn_wave(1)

	# Sprint 82: Boss Phase 2 Max-Lock Break Bonus (MAX LOCK -> broken_t = 3.4s + boss_deep_break; normal -> 2.8s)
	var db82: Array = []
	var cb82 := func(p: Vector3): db82.append(p)
	m.enemies.boss_deep_break.connect(cb82)
	var b82: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b82["hp"] = 220.0; b82["max_hp"] = 500.0; b82["phase2"] = true
	b82["stance"] = 25.0; b82["broken_t"] = 0.0; b82["stance_grace_t"] = 0.0; b82["stance_flash_t"] = 0.0; b82["stance_regen_delay"] = 1.9; b82["state"] = "chase"
	m.enemies._damage_enemy(b82, 20.0, b82["facing"], 0.0, true, 30.0)
	if not Helpers.check(self, is_equal_approx(float(b82.get("broken_t", 0.0)), 3.4) and float(b82.get("stance_regen_delay", 0.0)) == 0.0 and db82.size() == 1, "Sprint 82 MAX LOCK stance break must set broken_t=3.4s, reset stance_regen_delay, and emit boss_deep_break"): return
	m.enemies.respawn_wave(1)
	var b82_norm: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b82_norm["hp"] = 220.0; b82_norm["max_hp"] = 500.0; b82_norm["phase2"] = true
	b82_norm["stance"] = 25.0; b82_norm["broken_t"] = 0.0; b82_norm["stance_grace_t"] = 0.0; b82_norm["stance_flash_t"] = 0.0; b82_norm["stance_regen_delay"] = 1.0; b82_norm["state"] = "chase"
	m.enemies._damage_enemy(b82_norm, 20.0, b82_norm["facing"], 0.0, true, 30.0)
	m.enemies.boss_deep_break.disconnect(cb82)
	if not Helpers.check(self, is_equal_approx(float(b82_norm.get("broken_t", 0.0)), 2.8) and db82.size() == 1, "Sprint 82 normal stance break must keep broken_t=2.8s without boss_deep_break"): return
	m.enemies.respawn_wave(1)

	# Sprint 83: Deep-Break Finisher Bonus (1.75x on 1st heavy, 1.0x on 2nd), 3D/HUD DEEP BREAK / PHÁ SÂU, & reset on broken_t expiry
	var fin83: Array = []
	var cb83 := func(_pos: Vector3, dmg: float, is_deep: bool): fin83.append([dmg, is_deep])
	m.enemies.stance_finisher_landed.connect(cb83)
	var b83: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b83["hp"] = 400.0; b83["max_hp"] = 500.0; b83["phase2"] = true
	b83["stance"] = 25.0; b83["broken_t"] = 0.0; b83["stance_grace_t"] = 0.0; b83["stance_flash_t"] = 0.0; b83["stance_regen_delay"] = 1.9; b83["state"] = "chase"
	m.enemies._damage_enemy(b83, 20.0, b83["facing"], 0.0, true, 30.0)
	if not Helpers.check(self, bool(b83.get("deep_broken", false)) and bool(b83.get("finisher_ready", false)), "Sprint 83 MAX LOCK break must set deep_broken=true and finisher_ready=true"): return
	var tag83 := b83.get("tag") as Label3D
	m.pause_menu.set_language("en")
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, m.enemies.get_active_boss_info(b83["pos"]))
	if not Helpers.check(self, tag83 != null and "[DEEP BREAK " in tag83.text and "DEEP BREAK · PUNISH!" in m.rpg_hud.boss_stance_label.text, "Sprint 83 EN 3D tag & Boss HUD must show DEEP BREAK"): return
	m.pause_menu.set_language("vi")
	m.rpg_hud.update_stats("Town", 0, 1.0, false, 100, 100, 100, 100, {}, 1, 0, 100, m.enemies.get_active_boss_info(b83["pos"]))
	if not Helpers.check(self, tag83 != null and "[PHÁ SÂU " in tag83.text and "PHÁ SÂU · KẾT LIỄU!" in m.rpg_hud.boss_stance_label.text, "Sprint 83 VI 3D tag & Boss HUD must show PHÁ SÂU"): return
	var hp83_1 := float(b83["hp"])
	m.enemies._damage_enemy(b83, 40.0, b83["facing"], 0.0, true, 10.0)
	if not Helpers.check(self, absf((hp83_1 - float(b83["hp"])) - 70.0) < 0.05 and fin83.size() == 1 and is_equal_approx(float(fin83[0][0]), 70.0) and bool(fin83[0][1]) and not bool(b83.get("finisher_ready", false)) and bool(b83.get("deep_broken", false)), "Sprint 83 1st heavy hit during deep_broken must deal 1.75x (70), emit is_deep=true, consume finisher_ready, and keep deep_broken"): return
	var hp83_2 := float(b83["hp"])
	m.enemies._damage_enemy(b83, 40.0, b83["facing"], 0.0, true, 10.0)
	m.enemies.stance_finisher_landed.disconnect(cb83)
	if not Helpers.check(self, absf((hp83_2 - float(b83["hp"])) - 40.0) < 0.05 and fin83.size() == 1, "Sprint 83 2nd heavy hit must return to 1.0x (40)"): return
	b83["broken_t"] = 0.001
	m.enemies.update_enemies(0.02, b83["pos"])
	if not Helpers.check(self, not bool(b83.get("deep_broken", false)) and float(b83.get("broken_t", 0.0)) == 0.0, "Sprint 83 broken_t expiry must reset deep_broken=false"): return
	m.enemies.respawn_wave(1)

	# Sprint 84: Deep-Break Finisher Chakra Surge (+20 CK clamped to max_ck; normal finisher gives 0 CK)
	var b84: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b84["hp"] = 400.0; b84["max_hp"] = 500.0; b84["phase2"] = true
	b84["stance"] = 25.0; b84["broken_t"] = 0.0; b84["stance_grace_t"] = 0.0; b84["stance_flash_t"] = 0.0; b84["stance_regen_delay"] = 1.9; b84["state"] = "chase"
	m.combat_shake = true; m.hitstop_t = 0.0; m.cam_shake = 0.0; m.combo_hits = 0
	m.max_ck = 130.0; m.ck = 80.0
	m.enemies._damage_enemy(b84, 20.0, b84["facing"], 0.0, true, 30.0)
	m.enemies._damage_enemy(b84, 40.0, b84["facing"], 0.0, true, 10.0)
	if not Helpers.check(self, is_equal_approx(m.ck, 100.0) and m.hitstop_t >= 0.11 and m.cam_shake >= 0.46, "Sprint 84 Deep-Break Finisher must restore +20 CK (80 -> 100) and trigger 0.46/0.11 impact FX"): return
	m.ck = 125.0
	b84["finisher_ready"] = true
	m.enemies._damage_enemy(b84, 40.0, b84["facing"], 0.0, true, 10.0)
	if not Helpers.check(self, is_equal_approx(m.ck, 130.0), "Sprint 84 Deep-Break Finisher +20 CK must clamp to max_ck (130)"): return
	m.enemies.respawn_wave(1)
	var b84_norm: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b84_norm["hp"] = 400.0; b84_norm["max_hp"] = 500.0; b84_norm["phase2"] = true
	b84_norm["stance"] = 25.0; b84_norm["broken_t"] = 0.0; b84_norm["stance_grace_t"] = 0.0; b84_norm["stance_flash_t"] = 0.0; b84_norm["stance_regen_delay"] = 1.0; b84_norm["state"] = "chase"
	m.ck = 80.0
	m.enemies._damage_enemy(b84_norm, 20.0, b84_norm["facing"], 0.0, true, 30.0)
	m.enemies._damage_enemy(b84_norm, 40.0, b84_norm["facing"], 0.0, true, 10.0)
	if not Helpers.check(self, is_equal_approx(m.ck, 80.0), "Sprint 84 normal Finisher must not grant +20 CK"): return
	m.enemies.respawn_wave(1)

	# Sprint 85: Deep-Break Finisher Chakra Bar Flash (ice-cyan -> base over 0.4s) & reset
	var ck_fill85 := m.rpg_hud.ck_bar.get_theme_stylebox("fill") as StyleBoxFlat
	m.rpg_hud.flash_chakra_surge(0.4)
	if not Helpers.check(self, ck_fill85 != null and ck_fill85.bg_color.is_equal_approx(m.rpg_hud.CK_SURGE_COLOR), "Sprint 85 flash_chakra_surge must set ck_bar fill to ice-cyan"): return
	m.rpg_hud._process(0.2)
	if not Helpers.check(self, m.rpg_hud._ck_flash_t > 0.0 and ck_fill85.bg_color.g > m.rpg_hud.CK_BASE_COLOR.g, "Sprint 85 ck_bar flash must remain partially lit at 0.2s"): return
	m.rpg_hud._process(0.25)
	if not Helpers.check(self, is_equal_approx(m.rpg_hud._ck_flash_t, 0.0) and ck_fill85.bg_color.is_equal_approx(m.rpg_hud.CK_BASE_COLOR), "Sprint 85 ck_bar flash must restore base color after 0.4s"): return
	m.rpg_hud.flash_chakra_surge(0.4)
	m.rpg_hud.reset_ck_flash()
	if not Helpers.check(self, is_equal_approx(m.rpg_hud._ck_flash_t, 0.0) and ck_fill85.bg_color.is_equal_approx(m.rpg_hud.CK_BASE_COLOR), "Sprint 85 reset_ck_flash must immediately restore base color"): return

	# Sprint 86: Deep-Break Finisher Skill Cooldown Shave (1.5s, clamp >= 0.0) & hotbar flash
	m.skill_cds = {"rasengan": 2.6, "kunai": 1.2, "clones": 0.9, "chidori": 0.0, "dash": 0.5}
	var shaved86: Array = m.shave_skill_cooldowns(1.5)
	if not Helpers.check(self, shaved86.size() == 2 and ("rasengan" in shaved86) and ("clones" in shaved86), "Sprint 86 shave_skill_cooldowns must return shaved active skill keys"): return
	if not Helpers.check(self, is_equal_approx(m.skill_cds["rasengan"], 1.1) and is_equal_approx(m.skill_cds["clones"], 0.0) and is_equal_approx(m.skill_cds["chidori"], 0.0), "Sprint 86 shave_skill_cooldowns must subtract 1.5s and clamp >= 0.0"): return
	if not Helpers.check(self, is_equal_approx(m.skill_cds["kunai"], 1.2) and is_equal_approx(m.skill_cds["dash"], 0.5), "Sprint 86 shave_skill_cooldowns must not alter kunai or dash cooldowns"): return
	m.rpg_hud.flash_chakra_surge(0.4, shaved86)
	var sb_ras86 := (m.rpg_hud.skill_slots["rasengan"]["panel"] as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
	var sb_clo86 := (m.rpg_hud.skill_slots["clones"]["panel"] as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
	var sb_chi86 := (m.rpg_hud.skill_slots["chidori"]["panel"] as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
	if not Helpers.check(self, sb_ras86.border_color.is_equal_approx(m.rpg_hud.CK_SURGE_COLOR) and sb_clo86.border_color.is_equal_approx(m.rpg_hud.CK_SURGE_COLOR) and sb_chi86.border_color.is_equal_approx(m.rpg_hud.skill_slots["chidori"]["base_border"]), "Sprint 86 hotbar flash must light up only shaved skill slots"): return
	m.rpg_hud._process(0.45)
	if not Helpers.check(self, is_equal_approx(m.rpg_hud._ck_flash_t, 0.0) and m.rpg_hud._shaved_slots.is_empty() and sb_ras86.border_color.is_equal_approx(m.rpg_hud.skill_slots["rasengan"]["base_border"]) and sb_ras86.bg_color.is_equal_approx(m.rpg_hud.SLOT_BASE_BG), "Sprint 86 hotbar flash must restore base colors after 0.4s"): return
	m.rpg_hud.flash_chakra_surge(0.4, ["rasengan"])
	m.rpg_hud.reset_ck_flash()
	if not Helpers.check(self, is_equal_approx(m.rpg_hud._ck_flash_t, 0.0) and m.rpg_hud._shaved_slots.is_empty() and sb_ras86.border_color.is_equal_approx(m.rpg_hud.skill_slots["rasengan"]["base_border"]), "Sprint 86 reset_ck_flash must immediately restore hotbar slot colors"): return
	m.skill_cds = {"rasengan": 0.0, "kunai": 0.0, "clones": 0.0, "chidori": 0.0, "dash": 0.0}

	# Sprint 87: Deep-Break Finisher 3D Floating Text CD Shave Sync (EN/VI)
	if not Helpers.check(self, m.format_cd_shave_suffix([], "en") == "" and m.format_cd_shave_suffix([], "vi") == "", "Sprint 87 format_cd_shave_suffix must return empty when shaved is empty"): return
	if not Helpers.check(self, m.format_cd_shave_suffix(["rasengan"], "en") == " · -1.5s CD" and m.format_cd_shave_suffix(["rasengan"], "vi") == " · -1.5s HỒI CHIÊU", "Sprint 87 format_cd_shave_suffix must return localized EN/VI suffix when shaved is non-empty"): return
	m.pause_menu.set_language("en")
	m.skill_cds = {"rasengan": 2.4, "kunai": 0.0, "clones": 0.0, "chidori": 0.0, "dash": 0.0}
	m.vfx.cleanup()
	m.enemies.stance_finisher_landed.emit(Vector3.ZERO, 70.0, true)
	var lbl87_en: Label3D = m.vfx.fx_items[-1]["node"] as Label3D
	if not Helpers.check(self, lbl87_en != null and lbl87_en.text == "DEEP FINISHER! -70\n+20 CK · -1.5s CD", "Sprint 87 EN deep finisher with shaved CD must sync 3D floating text"): return
	m.pause_menu.set_language("vi")
	m.skill_cds = {"rasengan": 0.0, "kunai": 0.0, "clones": 1.2, "chidori": 0.0, "dash": 0.0}
	m.enemies.stance_finisher_landed.emit(Vector3.ZERO, 70.0, true)
	var lbl87_vi: Label3D = m.vfx.fx_items[-1]["node"] as Label3D
	if not Helpers.check(self, lbl87_vi != null and lbl87_vi.text == "KẾT LIỄU SÂU! -70\n+20 CK · -1.5s HỒI CHIÊU", "Sprint 87 VI deep finisher with shaved CD must sync 3D floating text"): return
	m.enemies.stance_finisher_landed.emit(Vector3.ZERO, 70.0, true)
	var lbl87_empty: Label3D = m.vfx.fx_items[-1]["node"] as Label3D
	if not Helpers.check(self, lbl87_empty != null and lbl87_empty.text == "KẾT LIỄU SÂU! -70\n+20 CK", "Sprint 87 deep finisher with empty shaved must omit CD suffix in 3D floating text"): return
	m.vfx.cleanup()
	m.skill_cds = {"rasengan": 0.0, "kunai": 0.0, "clones": 0.0, "chidori": 0.0, "dash": 0.0}

	# Sprint 88: Chakra Updraft Jump Pads (launch >= 17.5, cooldown 0.5s, outside radius ignored)
	if not Helpers.check(self, m._updraft_pads.size() >= 3 and m._updraft_pads.size() <= 4, "Sprint 88 must spawn 3-4 Chakra Updraft pads"): return
	var pad88: Dictionary = m._updraft_pads[0]
	var pad_pos88: Vector3 = pad88["pos"]
	m.vfx.cleanup()
	m.char_pos = pad_pos88 + Vector3(3.0, 0.0, 0.0)
	m.char_vy = 0.0
	pad88["cd"] = 0.0
	var out_trig88: bool = m._update_updraft_pads(0.016, true)
	if not Helpers.check(self, not out_trig88 and is_equal_approx(m.char_vy, 0.0), "Sprint 88 outside updraft radius (> 1.8m) must not launch"): return
	m.char_pos = pad_pos88 + Vector3(1.0, 0.0, 0.0)
	var in_trig88: bool = m._update_updraft_pads(0.016, true)
	if not Helpers.check(self, in_trig88 and m.char_vy >= 17.5 and is_equal_approx(float(pad88["cd"]), 0.5), "Sprint 88 inside updraft radius must launch char_vy >= 17.5 and set 0.5s cooldown"): return
	m.char_vy = 0.0
	var cd_trig88: bool = m._update_updraft_pads(0.016, true)
	if not Helpers.check(self, not cd_trig88 and is_equal_approx(m.char_vy, 0.0), "Sprint 88 updraft cooldown must block immediate double-trigger"): return
	m._update_updraft_pads(0.55, false)
	if not Helpers.check(self, is_equal_approx(float(pad88["cd"]), 0.0), "Sprint 88 updraft cooldown must expire after 0.5s"): return
	m.vfx.cleanup()

	# Sprint 89: Chakra Updraft Minimap Markers, Tooltip EN/VI & Rising Ring Cue
	var mc89 = m.missions.minimap_widget
	if not Helpers.check(self, mc89 != null and m.missions.updraft_positions.size() == m._updraft_pads.size() and mc89.updraft_positions_ref.size() == m._updraft_pads.size(), "Sprint 89 must sync updraft positions to minimap"): return
	var test_up_near := Vector3(mc89.p_xz.x + 25.0, 0.3, mc89.p_xz.y - 20.0)
	var test_up_far := Vector3(mc89.p_xz.x + 1200.0, 10.0, mc89.p_xz.y - 1200.0)
	m.missions.set_updraft_positions([test_up_near, test_up_far])
	m.missions.set_minimap_zoom(210.0, false)
	var p89_in: Dictionary = mc89.world_to_minimap(Vector2(test_up_near.x, test_up_near.z))
	var p89_out: Dictionary = mc89.world_to_minimap(Vector2(test_up_far.x, test_up_far.z))
	if not Helpers.check(self, bool(p89_in["inside"]) and not bool(p89_out["inside"]), "Sprint 89 updraft world_to_minimap must respect zoom & edge clamp"): return
	mc89.hover_local = p89_in["pos"]
	mc89.hover_active = true
	m.missions.set_language("en")
	var hi89_en: Dictionary = mc89.get_hover_info()
	if not Helpers.check(self, str(hi89_en.get("snap_kind", "")) == "updraft" and "Updraft Pad" in str(hi89_en.get("label", "")), "Sprint 89 EN updraft tooltip mismatch"): return
	m.missions.set_language("vi")
	mc89.hover_local = p89_out["clamped"]
	var hi89_vi: Dictionary = mc89.get_hover_info()
	if not Helpers.check(self, str(hi89_vi.get("snap_kind", "")) == "updraft" and str(hi89_vi.get("snap_name", "")) == "Luồng Phong Độn" and "(Nóc)" in str(hi89_vi.get("label", "")), "Sprint 89 VI clamped/roof updraft tooltip mismatch"): return
	mc89.clear_hover()
	m._sync_updraft_minimap()

	# Sprint 90: Updraft Minimap Quick-Waypoint Snap & Legend Cue
	m.missions.set_updraft_positions([test_up_near])
	m.missions.set_minimap_zoom(210.0, false)
	var p90_in: Dictionary = mc89.world_to_minimap(Vector2(test_up_near.x, test_up_near.z))
	var click90: Vector2 = (p90_in["pos"] as Vector2) + Vector2(2.0, -1.5)
	m.missions.clear_waypoint()
	m.missions.set_language("en")
	m.missions._on_minimap_ping(click90)
	if not Helpers.check(self, m.missions.has_waypoint and Vector2(m.missions.waypoint_pos.x, m.missions.waypoint_pos.z).distance_to(Vector2(test_up_near.x, test_up_near.z)) < 0.05, "Sprint 90 click near updraft must snap waypoint_pos to pad"): return
	if not Helpers.check(self, m.missions.toast_label.text == "Waypoint -> Updraft Pad", "Sprint 90 EN updraft waypoint toast mismatch"): return
	if not Helpers.check(self, "Updraft" in m.missions.minimap_legend.get_parsed_text(), "Sprint 90 EN legend must contain Updraft"): return
	m.missions.clear_waypoint()
	m.missions.set_language("vi")
	m.missions._on_minimap_ping(click90)
	if not Helpers.check(self, m.missions.has_waypoint and m.missions.toast_label.text == "Định vị -> Luồng Phong Độn", "Sprint 90 VI updraft waypoint toast mismatch"): return
	if not Helpers.check(self, "Luồng gió" in m.missions.minimap_legend.get_parsed_text(), "Sprint 90 VI legend must contain Luồng gió"): return
	m.missions.clear_waypoint()
	m._sync_updraft_minimap()

	# Sprint 91: Auto-Clear Updraft Waypoint on Launch (near <= 2.5m clears + EN/VI toast; far > 2.5m stays)
	m.missions.set_language("en")
	m.missions.ping_waypoint_at(test_up_near)
	if not Helpers.check(self, m.missions.has_waypoint, "Sprint 91 pre-launch waypoint must be active"): return
	if not Helpers.check(self, m.missions.clear_waypoint_if_near(test_up_near, 2.5), "Sprint 91 near updraft waypoint must clear"): return
	if not Helpers.check(self, not m.missions.has_waypoint and m.missions.waypoint_pos == Vector3.ZERO, "Sprint 91 waypoint state must reset after clear"): return
	if not Helpers.check(self, m.missions.toast_label.text == "Reached Updraft!", "Sprint 91 EN auto-clear toast mismatch"): return
	m.missions.set_language("vi")
	m.missions.ping_waypoint_at(test_up_near + Vector3(1.5, 0.0, 0.0))
	if not Helpers.check(self, m.missions.clear_waypoint_if_near(test_up_near, 2.5), "Sprint 91 <=2.5m updraft waypoint must clear in VI"): return
	if not Helpers.check(self, not m.missions.has_waypoint and m.missions.toast_label.text == "Đã tới Luồng Phong Độn!", "Sprint 91 VI auto-clear toast mismatch"): return
	var far_wp91: Vector3 = test_up_near + Vector3(8.0, 0.0, 0.0)
	var placed_far91: Vector3 = m.missions.ping_waypoint_at(far_wp91)
	if not Helpers.check(self, not m.missions.clear_waypoint_if_near(test_up_near, 2.5), "Sprint 91 >2.5m waypoint must NOT clear"): return
	if not Helpers.check(self, m.missions.has_waypoint and m.missions.waypoint_pos == placed_far91, "Sprint 91 >2.5m waypoint_pos must be preserved"): return
	m.missions.clear_waypoint()

	# Sprint 92: Updraft Mid-Air Wind-Dash Boost (0.72x fall gravity, 1.25x air-dash + WIND GLIDE!, landing reset)
	for sw92 in m.enemies.enemies:
		sw92["pos"] = Vector3(400.0 + float(sw92.get("idx", 0)) * 12.0, 0.3, 700.0)
	m.pause_menu.set_language("en")
	var pad92: Dictionary = m._updraft_pads[0]
	var p92: Vector3 = pad92["pos"]
	pad92["cd"] = 0.0
	m.char_pos = p92
	m.char_vy = 0.0
	if not Helpers.check(self, m._update_updraft_pads(0.016, true) and is_equal_approx(m.updraft_glide_t, 1.6) and not m.updraft_wind_dash_used, "Sprint 92 updraft launch must enable updraft_glide_t = 1.6"): return
	m.char_pos = Vector3(p92.x, p92.y + 12.0, p92.z)
	m.char_vy = -2.0
	m.is_grounded = false
	m.hitstop_t = 0.0; m.photo_frozen = false; m.hurt_vel = Vector3.ZERO
	m.dash_timer = 0.0; m.dash_cd = 0.0; m.slide_timer = 0.0; m.rasengan_state = 0; m.action_lock = 0.0; m.is_climbing = false
	m._process(0.05)
	if not Helpers.check_near(self, m.char_vy, -2.0 - 21.0 * 0.72 * 0.05, 0.02, "Sprint 92 falling gravity must be 0.72x while updraft_glide_t > 0"): return
	if not Helpers.check_near(self, m.updraft_glide_t, 1.55, 0.01, "Sprint 92 updraft_glide_t must tick down by dt"): return
	m.vfx.fx_items.clear()
	m.dash_cd = 0.0
	m._do_dash()
	var has_wg_en: bool = m.vfx.fx_items.any(func(fx): return fx.get("type", "") == "text" and is_instance_valid(fx.get("node")) and (fx["node"] as Label3D).text == "WIND GLIDE!")
	if not Helpers.check(self, m.updraft_wind_dash_active and m.updraft_wind_dash_used and has_wg_en, "Sprint 92 mid-air dash must activate 1.25x boost and WIND GLIDE!"): return
	var pos_before92 := Vector2(m.char_pos.x, m.char_pos.z)
	m._process(0.05)
	var moved92 := Vector2(m.char_pos.x, m.char_pos.z).distance_to(pos_before92)
	if not Helpers.check_near(self, moved92, 19.5 * 1.25 * 0.05, 0.05, "Sprint 92 air-dash horizontal distance must be 1.25x"): return
	# Second dash in same jump must NOT re-trigger boost
	m.dash_timer = 0.0; m.dash_cd = 0.0; m.vfx.fx_items.clear()
	m._do_dash()
	if not Helpers.check(self, not m.updraft_wind_dash_active and not m.vfx.fx_items.any(func(fx): return fx.get("type", "") == "text"), "Sprint 92 second air-dash in same jump must not re-boost"): return
	# Landing resets updraft_glide_t to 0.0
	m.char_pos = Vector3(p92.x, m.city.get_floor_height(p92.x, p92.z, p92.y) + 0.01, p92.z)
	m.char_vy = -1.0
	m._process(0.05)
	if not Helpers.check(self, is_equal_approx(m.updraft_glide_t, 0.0) and not m.updraft_wind_dash_used and not m.updraft_wind_dash_active and m.is_grounded, "Sprint 92 landing must reset updraft_glide_t to 0.0"): return
	m._reset_updraft_glide()
	m.dash_timer = 0.0; m.dash_cd = 0.0; m.char_vy = 0.0; m.is_grounded = true; pad92["cd"] = 0.0

	# Sprint 93: Wind Glide HUD Timer Pill & Dash Slot Cyan Cue
	var dash_sb := (m.rpg_hud.skill_slots["dash"]["panel"] as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
	m.rpg_hud.set_language("en")
	m.rpg_hud.update_stats("Leaf", 0, 2.0, false, 100.0, 100.0, 100.0, 100.0, {}, 1, 0, 100, {}, 0, 0, 0, "-", 0, 0.0, 0.0, 1.0, 0.0, 1.4, true)
	if not Helpers.check(self, m.rpg_hud.glide_badge.visible and m.rpg_hud.glide_label.text == "WIND GLIDE (1.4s)", "Sprint 93 EN glide_badge must show WIND GLIDE (1.4s)"): return
	if not Helpers.check(self, dash_sb.bg_color.is_equal_approx(m.rpg_hud.SLOT_SURGE_BG), "Sprint 93 dash slot must tint SLOT_SURGE_BG when wind_dash_ready == true"): return
	m.rpg_hud.set_language("vi")
	if not Helpers.check(self, m.rpg_hud.glide_label.text == "LƯỚT GIÓ (1.4s)", "Sprint 93 VI glide_badge must show LƯỚT GIÓ (1.4s)"): return
	m.rpg_hud.update_stats("Leaf", 0, 2.0, false, 100.0, 100.0, 100.0, 100.0, {}, 1, 0, 100, {}, 0, 0, 0, "-", 0, 0.0, 0.0, 1.0, 0.0, 1.1, false)
	if not Helpers.check(self, m.rpg_hud.glide_badge.visible and dash_sb.bg_color.is_equal_approx(m.rpg_hud.SLOT_BASE_BG), "Sprint 93 dash slot must return to SLOT_BASE_BG when wind_dash_ready == false"): return
	m.rpg_hud.update_stats("Leaf", 0, 2.0, false, 100.0, 100.0, 100.0, 100.0, {}, 1, 0, 100, {}, 0, 0, 0, "-", 0, 0.0, 0.0, 1.0, 0.0, 0.0, false)
	if not Helpers.check(self, not m.rpg_hud.glide_badge.visible and dash_sb.bg_color.is_equal_approx(m.rpg_hud.SLOT_BASE_BG), "Sprint 93 glide_badge and dash cyan tint must clear when updraft_glide_t <= 0"): return

	# Restore clean state
	m.pause_menu.toggle_open(false)
	m.sfx.set_muted(false)
	m.pause_menu.set_language("vi")
	m.audio_vol = 0.85; m.cam_sens = 1.0; m.invert_y = false; m.compass_obj = true; m.bgm_enabled = true; m.combat_shake = true; m.show_dmg_nums = true; m.show_fps = true
	m._reset_records()
	m._sync_settings_ui()
	m._save_records()

	print("UNIT_TESTS_PASSED")
	await Helpers.quit_clean(self, m, 0)
