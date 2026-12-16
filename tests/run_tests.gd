extends SceneTree
## Persistent headless integration test suite for Millbrook Hokage 3D.

const Helpers = preload("res://tests/helpers/test_helpers.gd")

func _init() -> void:
	create_timer(25.0).timeout.connect(func(): push_error("TEST_TIMEOUT"); quit(1))
	var m: Node = load("res://main.tscn").instantiate()
	root.add_child(m)
	call_deferred("_run_suite", m)

func _run_suite(m: Node) -> void:
	await process_frame
	if m.pause_menu.lang_code != "vi":
		m.pause_menu.set_language("vi")

	# 1. City, Minimap, Traffic & Ichiraku Ramen
	assert(m.city.minimap_tex != null, "Minimap texture missing")
	assert(m.city.traffic_cars.size() > 0, "No moving traffic cars spawned")
	m.city.update_traffic(0.1)
	assert(m.city.ramen_pos != Vector3.ZERO, "Ichiraku Ramen stall missing")

	# 2. Audio (13 SFX + BGM loop)
	if not Helpers.check(self, m.sfx.sounds.size() == 13 and m.sfx.sounds.has("phase2_roar"), "Expected 13 procedural SFX including phase2_roar"): return
	assert(m.sfx.bgm_player.stream != null, "BGM stream missing")

	# 3. Missions (5 Scrolls, 3 Landmarks)
	assert(m.missions.scrolls.size() == 5, "Expected 5 scrolls")
	assert(m.missions.landmark_goals.size() == 3, "Expected 3 landmark beacons")

	# 4. Enemies, Soft Lock-On, Combat & Boss
	assert(m.enemies.total_enemies >= 5, "Expected >= 5 enemies")
	var e0: Dictionary = m.enemies.enemies[0]
	var ep: Vector3 = e0["pos"]
	var tgt: Dictionary = m.enemies.get_lock_target(ep + Vector3(0, 0, 5.0), 10.0, Vector2(0, -1))
	assert(not tgt.is_empty(), "Soft lock-on failed")
	assert(m.enemies.apply_melee_hit(ep + Vector3(0, 0, 1.4), Vector2(0, -1), 2.5, 25.0, 4.0, false) >= 1)
	assert(m.enemies.check_projectile_hit(ep + Vector3(0, 0.9, 0.2), 0.95, 24.0))
	assert(m.enemies.apply_aoe_hit(ep, 3.2, 60.0, 12.0, true) >= 1)
	assert(e0["dead"], "Enemy should be defeated")
	assert(m.enemies.orbs.size() >= 1, "Defeated enemy should drop an orb")

	var boss_list: Array = m.enemies.enemies.filter(func(x): return x["is_boss"])
	assert(not boss_list.is_empty(), "Boss missing")
	var b_info: Dictionary = m.enemies.get_active_boss_info(boss_list[0]["pos"])
	assert(not b_info.is_empty() and "Thủ Lĩnh" in str(b_info["name"]), "Landmark Boss title missing")

	# 5. EXP / Level-Up, Hiraishin, Chidori, Score & Rank
	m._gain_exp(105, m.char_pos)
	assert(m.lv == 2 and m.max_hp == 115.0, "Level up stats mismatch")
	m._do_kunai()
	assert(m.kunais.size() == 1, "Kunai spawn failed")
	m.kunais[0]["node"].position = m.char_pos + Vector3(8.0, 1.0, 0.0)
	m._do_kunai() # Hiraishin recast
	assert(m.kunais.is_empty() and m.char_pos.x > ep.x - 9999.0, "Hiraishin teleport failed")
	m._do_chidori()
	assert(m.skill_cds["chidori"] > 0.0, "Chidori cooldown not triggered")
	assert(m.score > 0 and m.combo_hits >= 1, "Score/combo not incremented")
	assert(m._compute_wave_rank(45.0, 10.0, 8) == "S", "Wave rank S calculation mismatch")
	m.best_score = m.score; m.best_rank = "S"; m._save_records()
	assert(FileAccess.file_exists("user://hokage_records.json"), "Records save file missing")
	m.vfx.spawn_slash(m.char_pos, Vector2(0, -1), 0)
	assert(m.vfx.fx_items.size() >= 1, "VFX spawn failed")
	m.pause_menu.toggle_open(true)
	assert(paused and m.pause_menu.is_open, "Pause menu failed to pause")
	m.pause_menu.toggle_open(false)
	assert(not paused, "Pause menu failed to resume")

	# 6. VI/EN Language Propagation, 3D Labels & Record Persistence
	if m.pause_menu.lang_code != "vi":
		m.pause_menu.set_language("vi")
	assert(m.pause_menu.lang_code == "vi" and "NHIỆM VỤ HOKAGE" in m.missions.mission_label.text, "Default VI mission header missing")
	assert(m.city.ramen_label.text == "Ichiraku Ramen (Hồi HP/CK)", "Default VI ramen label missing")
	m.pause_menu.lang_btn.pressed.emit()
	assert(m.lang_code == "en" and m.pause_menu.lang_code == "en" and m.rpg_hud.lang_code == "en" and m.missions.lang_code == "en", "EN propagation failed")
	assert("HOKAGE MISSIONS" in m.missions.mission_label.text and "Hokage Scrolls" in m.missions.mission_label.text, "Mission tracker EN mismatch")
	assert("[Click] Attack" in m.rpg_hud.skill_slots["melee"]["top"].text and "MOVE:" in m.rpg_hud.help_label.text, "HUD EN mismatch")
	assert(m.city.ramen_label.text == "Ichiraku Ramen (Heal HP/CK)", "City 3D ramen label EN mismatch")
	var b_info_en: Dictionary = m.enemies.get_active_boss_info(boss_list[0]["pos"])
	assert("Boss" in str(b_info_en["name"]) and "Boss" in boss_list[0]["tag"].text, "Enemy 3D Boss EN mismatch")
	m.pause_menu._set_map_status("MENU_MAP_NO_PY", "")
	assert("fetch_osm_map.py not found" in m.pause_menu.status_lbl.text, "PauseMenu map status EN mismatch")
	assert("Loading map" in m.pause_menu.tr_loc("MENU_MAP_LOADING", "") and "OSM download error" in m.pause_menu.tr_loc("MENU_MAP_ERR", ""), "PauseMenu map strings EN missing")
	m.lang_code = "vi"
	m._load_records()
	assert(m.lang_code == "en", "Language EN persistence across _save_records/_load_records failed")
	m.pause_menu.lang_btn.pressed.emit()
	assert(m.lang_code == "vi" and m.pause_menu.lang_code == "vi" and m.rpg_hud.lang_code == "vi" and m.missions.lang_code == "vi", "VI propagation failed")
	assert("Không tìm thấy fetch_osm_map.py" in m.pause_menu.status_lbl.text, "PauseMenu live VI status refresh failed")
	m.pause_menu.status_lbl.visible = false; m.pause_menu.status_key = ""
	assert("NHIỆM VỤ HOKAGE" in m.missions.mission_label.text and "[Click] Đánh" in m.rpg_hud.skill_slots["melee"]["top"].text, "HUD/Mission VI restore failed")
	assert(m.city.ramen_label.text == "Ichiraku Ramen (Hồi HP/CK)" and "Thủ Lĩnh" in boss_list[0]["tag"].text, "3D VI restore failed")

	# 6b. Mission fallback landmark 3D label VI/EN sync
	var fb_node: Node3D = m.missions._create_landmark_beacon(m.char_pos + Vector3(20.0, 0.0, 0.0), m.missions._fallback_landmark_name(9))
	var fb_entry := {"name": m.missions._fallback_landmark_name(9), "pos": m.char_pos + Vector3(20.0, 0.0, 0.0), "node": fb_node, "done": false, "is_fallback": true, "fallback_idx": 9}
	m.missions.landmark_goals.append(fb_entry)
	m.missions.set_language("en")
	assert("Intersection" in str(fb_entry["name"]) and "Intersection" in (fb_node.get_child(2) as Label3D).text, "Fallback landmark 3D EN failed")
	m.missions.set_language("vi")
	assert("Ngã tư" in str(fb_entry["name"]) and "Ngã tư" in (fb_node.get_child(2) as Label3D).text, "Fallback landmark 3D VI failed")
	m.missions.landmark_goals.pop_back()
	fb_node.queue_free()

	# 7. Perfect Parry (negates damage, +15 CK, staggers nearby enemies)
	var alive_list: Array = m.enemies.enemies.filter(func(x): return not x["dead"])
	var parry_e: Dictionary = alive_list[0]
	var prev_e_hp: float = parry_e["hp"]
	m.char_pos = parry_e["pos"] + Vector3(0.0, 0.0, 1.8)
	m.dash_timer = 0.0; m.rasengan_state = 0; m.invuln_t = 0.0
	m.hp = 80.0; m.ck = 50.0
	m.is_blocking = true; m.parry_window_t = 0.26
	m.enemies.player_hit.emit(24.0, Vector2(0.0, 1.0))
	assert(m.hp == 80.0, "Perfect Parry should negate 100% damage")
	assert(m.ck == 65.0, "Perfect Parry should grant +15 CK")
	assert(parry_e["state"] == "stagger" and parry_e["hp"] < prev_e_hp, "Perfect Parry should stagger and damage nearby attacker")
	m.is_blocking = false; m.parry_window_t = 0.0; m.invuln_t = 0.0

	# 8. Magnetic HP/Chakra Orb magnet attraction, pickup heal & cap
	m.enemies.clear_orbs()
	m.enemies.spawn_orb(m.char_pos + Vector3(2.8, 0.0, 0.0))
	assert(m.enemies.orbs.size() == 1, "Orb spawn failed")
	var d_before: float = (m.enemies.orbs[0]["base_pos"] as Vector3).distance_to(m.char_pos + Vector3(0.0, 0.75, 0.0))
	m.hp = 50.0; m.ck = 40.0
	m.enemies.update_enemies(0.05, m.char_pos)
	assert(m.enemies.orbs.size() == 1, "Orb collected too early before reaching 1.4m")
	var d_after: float = (m.enemies.orbs[0]["base_pos"] as Vector3).distance_to(m.char_pos + Vector3(0.0, 0.75, 0.0))
	assert(d_after < d_before, "Orb did not magnetize toward Naruto")
	for _step in 12:
		m.enemies.update_enemies(0.05, m.char_pos)
	assert(m.enemies.orbs.is_empty(), "Orb should be collected within 1.4m")
	assert(m.hp == 62.0 and m.ck == 60.0, "Orb pickup should restore +12 HP / +20 CK")
	for _k in 20:
		m.enemies.spawn_orb(m.char_pos + Vector3(12.0, 0.0, 0.0))
	assert(m.enemies.orbs.size() == m.enemies.MAX_ORBS, "Orb cap MAX_ORBS not enforced")

	m.enemies.respawn_wave(2)
	if not Helpers.check(self, m.enemies.wave_level == 2 and m.enemies.total_enemies >= 5 and m.enemies.orbs.is_empty(), "Wave respawn or orb cleanup failed"): return

	# 9. Ranged Kunai Rogue Ninjas: spawn, VI/EN titles, kunai projectile, parry stagger & cap/cleanup
	var ranged_list: Array = m.enemies.enemies.filter(func(x): return x.get("kind", "") == "ranged" and not x["dead"])
	if not Helpers.check(self, ranged_list.size() >= 1, "Expected >= 1 Ranged Rogue Ninja"): return
	var re: Dictionary = ranged_list[0]
	m.enemies.set_language("vi")
	if not Helpers.check(self, "Ninja Tầm Xa" in str(re["tag"].text), "Ranged Ninja VI title missing"): return
	m.enemies.set_language("en")
	if not Helpers.check(self, "Ranged Ninja" in str(re["tag"].text), "Ranged Ninja EN title missing"): return
	m.enemies.set_language("vi")
	m.enemies.clear_projectiles()
	var park_i9 := 0
	for sw9 in m.enemies.enemies:
		if sw9 != re:
			sw9["pos"] = Vector3(400.0 + float(park_i9) * 15.0, 0.3, 600.0)
			park_i9 += 1
	var re_hp_before: float = re["hp"]
	m.char_pos = re["pos"] + Vector3(0.0, 0.0, 8.0)
	re["shuriken_cd"] = 0.0
	m.enemies.update_enemies(0.02, m.char_pos)
	if not Helpers.check(self, re["state"] == "kunai_windup", "Ranged Ninja should enter kunai_windup telegraph"): return
	for _kstep in 10:
		m.enemies.update_enemies(0.05, m.char_pos)
	if not Helpers.check(self, m.enemies.enemy_shurikens.size() >= 1, "Ranged Ninja did not spawn Kunai projectile"): return

	# Parry incoming Ranged Kunai from 8m away -> staggers & damages thrower
	m.parry_streak = 0; m.parry_streak_t = 0.0; m.invuln_t = 0.0; m.dash_timer = 0.0; m.rasengan_state = 0; m.combo_hits = 0
	m.is_blocking = true; m.parry_window_t = 0.26; m.hp = 90.0; m.ck = 20.0
	var proj: Dictionary = m.enemies.enemy_shurikens[0]
	proj["node"].position = m.char_pos + Vector3(0.0, 0.9, -0.2)
	m.enemies.update_enemies(0.01, m.char_pos)
	if not Helpers.check(self, m.hp == 90.0 and m.ck == 35.0, "Parrying ranged Kunai should negate dmg and grant +15 CK"): return
	if not Helpers.check(self, re["state"] == "stagger" and re["hp"] < re_hp_before, "Parrying ranged Kunai should stagger and damage thrower"): return

	# Cap & cleanup of enemy projectiles
	for _pk in 30:
		m.enemies._spawn_enemy_projectile(m.char_pos + Vector3(14.0, 0.0, 0.0), Vector2(1.0, 0.0), true, re)
	if not Helpers.check(self, m.enemies.enemy_shurikens.size() == m.enemies.MAX_ENEMY_PROJECTILES, "Enemy projectile cap MAX_ENEMY_PROJECTILES not enforced"): return
	m.enemies.respawn_wave(3)
	if not Helpers.check(self, m.enemies.enemy_shurikens.is_empty(), "respawn_wave should clear enemy projectiles"): return
	m.enemies.wave_level = 1 # Keep section 10 at base 1.0x score_mult

	# 10. Consecutive Perfect Parry Streak & VI/EN localized toast
	if not Helpers.check(self, m.pause_menu.loc_table.has("TOAST_PARRY_STREAK"), "TOAST_PARRY_STREAK missing in strings.csv"): return
	var vi_streak_str: String = str(m.pause_menu.loc_table["TOAST_PARRY_STREAK"]["vi"])
	var en_streak_str: String = str(m.pause_menu.loc_table["TOAST_PARRY_STREAK"]["en"])
	if not Helpers.check(self, "CHUỖI PHẢN ĐÒN" in vi_streak_str and "PARRY STREAK" in en_streak_str, "TOAST_PARRY_STREAK VI/EN mismatch"): return

	m.parry_streak = 0; m.parry_streak_t = 0.0; m.score = 0; m.ck = 10.0; m.hp = 90.0; m.combo_hits = 0
	m.invuln_t = 0.0; m.dash_timer = 0.0; m.rasengan_state = 0
	m.is_blocking = true; m.parry_window_t = 0.26
	m.enemies.player_hit.emit(12.0, Vector2(0.0, 1.0)) # x1 (+15 CK)
	if not Helpers.check(self, m.parry_streak == 1 and m.ck == 25.0, "Parry x1 failed"): return
	m.invuln_t = 0.0; m.parry_window_t = 0.26
	m.pause_menu.set_language("en")
	m.enemies.player_hit.emit(12.0, Vector2(0.0, 1.0)) # x2 (+25 CK, +200 score)
	if not Helpers.check(self, m.parry_streak == 2 and m.ck == 50.0 and m.score >= 200, "Parry x2 streak bonus failed"): return
	if not Helpers.check(self, "PARRY STREAK x2!" in m.missions.toast_label.text, "EN Parry Streak toast missing"): return
	m.invuln_t = 0.0; m.parry_window_t = 0.26
	m.pause_menu.set_language("vi")
	m.enemies.player_hit.emit(12.0, Vector2(0.0, 1.0)) # x3 (+30 CK, +300 score)
	if not Helpers.check(self, m.parry_streak == 3 and m.ck == 80.0 and m.score >= 500, "Parry x3 streak bonus failed"): return
	if not Helpers.check(self, "CHUỖI PHẢN ĐÒN x3!" in m.missions.toast_label.text, "VI Parry Streak toast missing"): return

	# Streak resets on hit and on 4.0s timeout
	m.invuln_t = 0.0; m.is_blocking = false; m.parry_window_t = 0.0
	m.enemies.player_hit.emit(5.0, Vector2(0.0, 1.0))
	if not Helpers.check(self, m.parry_streak == 0 and m.parry_streak_t == 0.0, "Parry streak should reset when hit"): return
	m.invuln_t = 0.0; m.is_blocking = true; m.parry_window_t = 0.26
	m.enemies.player_hit.emit(12.0, Vector2(0.0, 1.0))
	if not Helpers.check(self, m.parry_streak == 1 and m.parry_streak_t > 3.5, "Parry streak timer not started"): return
	m.hitstop_t = 0.0
	m.parry_streak_t = 0.03
	m._process(0.05)
	if not Helpers.check(self, m.parry_streak == 0, "Parry streak should reset after 4.0s timeout"): return

	# 11. Camera Wall Clamp check (if buildings exist)
	var test_b_pt := Vector2.ZERO
	var found_b := false
	for cell_arr in m.city.grid_buildings.values():
		for b0 in cell_arr:
			if float(b0["min_h"]) <= 1.8 and float(b0["h"]) >= 2.5 and not (b0["ring"] as Array).is_empty():
				var r0: Array = b0["ring"][0]
				if m.city.is_blocked(float(r0[0]), float(r0[1]), 0.45, 1.2):
					test_b_pt = Vector2(float(r0[0]), float(r0[1]))
					found_b = true
					break
		if found_b:
			break
	if found_b:
		var clamped_d: float = m.compute_safe_camera_dist(Vector3(test_b_pt.x + 25.0, 1.2, test_b_pt.y), Vector3(test_b_pt.x, 1.2, test_b_pt.y), 25.0)
		if not Helpers.check(self, clamped_d < 25.0, "Camera safe distance should clamp when building blocks view"): return

	# 12. Sprint 6: Wave Modifiers VI/EN, Orb +5 CK bonus, Ranged ratio & Projectile Trail
	m.enemies.respawn_wave(2)
	m.missions.set_wave_modifier(2, m.enemies.get_wave_modifier())
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "Đợt 2: Bùng nổ Chakra" in m.missions.mission_label.text, "Wave 2 VI modifier missing in Mission Tracker"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "Wave 2: Chakra Surge" in m.missions.mission_label.text, "Wave 2 EN modifier missing in Mission Tracker"): return
	m.hp = 40.0; m.ck = 30.0
	m.enemies.orb_collected.emit(m.char_pos)
	if not Helpers.check_near(self, m.ck, 55.0, 0.01, "Wave 2 Chakra Surge orb should grant +25 CK (+5 bonus)"): return

	m.enemies.respawn_wave(3) # Ambush Squad
	var ranged_w3: int = m.enemies.enemies.filter(func(x): return x.get("kind", "") == "ranged").size()
	if not Helpers.check(self, ranged_w3 >= 3, "Wave 3 Ambush Squad should spawn >= 3 ranged ninjas"): return
	m.enemies.clear_projectiles()
	m.enemies._spawn_enemy_projectile(m.char_pos + Vector3(8.0, 0.0, 0.0), Vector2(-1.0, 0.0), true, m.enemies.enemies[0])
	m.enemies._spawn_enemy_projectile(m.char_pos + Vector3(8.0, 0.0, 2.0), Vector2(-1.0, 0.0), false, m.enemies.enemies[0])
	if not Helpers.check(self, m.enemies.enemy_shurikens.size() == 2, "Expected 2 spawned enemy projectiles"): return
	for pr in m.enemies.enemy_shurikens:
		var pn: MeshInstance3D = pr["node"]
		var tr_node := pn.get_node_or_null("Trail") as MeshInstance3D
		if not Helpers.check(self, tr_node != null and tr_node.mesh is CapsuleMesh, "Enemy projectile missing emissive CapsuleMesh Trail"): return
	m.score = 0; m.parry_streak = 1; m.parry_streak_t = 3.0; m.invuln_t = 0.0; m.is_blocking = true; m.parry_window_t = 0.26
	m.enemies.player_hit.emit(10.0, Vector2(0.0, 1.0)) # Wave 3 Ambush Squad 1.25x on 200 -> 250
	if not Helpers.check(self, m.score == 250, "Wave 3 Ambush Squad 1.25x score_mult mismatch"): return

	# 13. Sprint 6: best_streak persistence, capture guard, Lv.3 Hokage Seal & Summary VI/EN
	m.best_streak = 4; m.best_combo = 11; m.best_score = 2200; m.best_rank = "S"
	m.is_capture_mode = false
	m._save_records()
	m.best_streak = 0; m.best_combo = 0
	m._load_records()
	if not Helpers.check(self, m.best_streak == 4 and m.best_combo == 11, "best_streak/best_combo JSON persistence failed"): return

	# Capture mode must NOT overwrite hokage_records.json
	m.best_streak = 99
	m.is_capture_mode = true
	m._save_records()
	m.is_capture_mode = false
	m._load_records()
	if not Helpers.check(self, m.best_streak == 4, "Capture mode should never overwrite hokage_records.json"): return

	m.lv = 2; m.exp_cur = m.exp_next - 5
	m._gain_exp(10, m.char_pos)
	if not Helpers.check(self, m.lv == 3 and m.has_hokage_seal(), "Lv.3 Hokage Seal unlock failed"): return
	if not Helpers.check(self, "Hokage Seal" in m.missions.toast_label.text or "Ấn Ký Hokage" in m.missions.toast_label.text, "Lv.3 Hokage Seal toast missing"): return
	m._update_hud()
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "[Hokage Seal]" in m.rpg_hud.lv_label.text, "HUD Lv.3 EN Hokage Seal badge missing"): return
	if not Helpers.check(self, "Best Streak: x4" in m.format_records_summary("victory", "S") and "Best Combo: x11" in m.format_records_summary("defeat"), "EN Summary missing Best Streak / Best Combo"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[Ấn Ký Hokage]" in m.rpg_hud.lv_label.text, "HUD Lv.3 VI Hokage Seal badge missing"): return
	if not Helpers.check(self, "Chuỗi Parry: x4" in m.format_records_summary("pause") and "Combo cao nhất: x11" in m.format_records_summary("start"), "VI Summary missing Best Streak / Best Combo"): return
	m.sfx.play_parry_streak(3)

	# 14. Sprint 7: Boss Stance Break, Parry Streak HUD badge, Seal 0.32s HUD CD & non-overlapping Toast
	m.enemies.respawn_wave(1)
	var b_list7: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
	if not Helpers.check(self, not b_list7.is_empty(), "Sprint 7 boss missing"): return
	var b7: Dictionary = b_list7[0]
	b7["hp"] = 400.0; b7["max_hp"] = 400.0
	m.char_pos = b7["pos"] + Vector3(0.0, 0.0, 1.5)
	m.facing_dir = Vector2(0.0, -1.0)
	m.lv = 3; m.ck = 130.0; m.skill_cds["chidori"] = 0.0; m.skill_cds["kunai"] = 0.0
	m.kunais.clear()
	m._do_kunai()
	m._update_hud()
	if not Helpers.check_near(self, float(m.skill_cds["kunai"]), 0.32, 0.001, "Lv.3 _do_kunai should use 0.32s cooldown"): return
	if not Helpers.check(self, m.rpg_hud.skill_slots["kunai"]["cd"].text == "0.32s", "Kunai skill slot should display 0.32s"): return
	m.kunais.clear()

	# Deplete Boss Stance via Perfect Parry (38) + Chidori (48) + Attack_3 (32) -> 118 >= 100
	m.enemies.last_hit_attacker = b7
	m.enemies.handle_parry(m.char_pos) # -38 stance (62 left)
	m.char_pos = b7["pos"] + Vector3(0.0, 0.0, 1.8)
	m._do_chidori() # -48 stance (14 left)
	m.combo_step = 2 # Attack_3 finisher (-32 stance -> 0 -> STANCE BROKEN!)
	m.char_pos = b7["pos"] + Vector3(0.0, 0.0, 1.5)
	m.pause_menu.set_language("vi")
	m._do_melee()
	if not Helpers.check(self, b7["state"] == "stance_broken" and float(b7["broken_t"]) > 2.5, "Boss should be STANCE BROKEN after Parry+Chidori+Finisher"): return
	if not Helpers.check(self, "PHÁ THẾ! x1.5 ST" in m.missions.toast_label.text, "VI Stance Break toast missing"): return
	m.parry_streak = 2; m.parry_streak_t = 3.1
	m._update_hud()
	if not Helpers.check(self, m.rpg_hud.boss_panel.visible and m.rpg_hud.boss_stance_bar.visible, "Boss Stance HUD bar should be visible"): return
	if not Helpers.check(self, "CHOÁNG · KẾT LIỄU!" in m.rpg_hud.boss_stance_label.text, "Boss HUD VI Stance Broken label missing"): return
	if not Helpers.check(self, m.missions.toast_label.offset_top >= 120.0, "Toast label should shift below Boss HUD to prevent overlap"): return
	if not Helpers.check(self, m.rpg_hud.parry_badge.visible and "Phản đòn x2" in m.rpg_hud.parry_label.text, "VI Parry Streak HUD pill missing"): return
	m.pause_menu.set_language("en")
	m._update_hud()
	if not Helpers.check(self, "STAGGERED · PUNISH!" in m.rpg_hud.boss_stance_label.text, "Boss HUD EN Stance Broken label missing"): return
	if not Helpers.check(self, "Parry x2" in m.rpg_hud.parry_label.text, "EN Parry Streak HUD pill missing"): return

	var hp_pre_x15: float = float(b7["hp"])
	m.enemies.apply_melee_hit(m.char_pos, Vector2(0.0, -1.0), 3.0, 20.0, 4.0, true, 10.0)
	if not Helpers.check_near(self, hp_pre_x15 - float(b7["hp"]), 30.0, 0.01, "Broken boss should take 1.5x finisher damage on first heavy hit"): return

	# 15. Sprint 8: Boss Phase 2 (<50% HP), Cross Wave, Save Checksum & VFX Pool
	m.enemies.respawn_wave(1)
	var b8: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"])[0]
	b8["hp"] = b8["max_hp"] * 0.55
	m.pause_menu.set_language("en")
	m.char_pos = b8["pos"] + Vector3(0.0, 0.0, 2.0)
	m.enemies.apply_aoe_hit(b8["pos"], 3.0, b8["max_hp"] * 0.20, 0.0, true, 10.0)
	if not Helpers.check(self, bool(b8.get("phase2", false)), "Boss should enter Phase 2 below 50% HP"): return
	if not Helpers.check(self, "BOSS PHASE 2: HOKAGE FURY!" in m.missions.toast_label.text, "EN Boss Phase 2 toast missing"): return
	m._update_hud()
	if not Helpers.check(self, "[PHASE 2]" in m.rpg_hud.boss_name.text, "EN Boss HUD [PHASE 2] missing"): return
	m.pause_menu.set_language("vi")
	m._update_hud()
	if not Helpers.check(self, "[PHA 2]" in m.rpg_hud.boss_name.text, "VI Boss HUD [PHA 2] missing"): return

	m.enemies.clear_projectiles()
	b8["state"] = "aoe_windup"; b8["state_t"] = 0.08; b8["hit_pending"] = true
	m.enemies.update_enemies(0.02, m.char_pos + Vector3(0.0, 0.0, 8.0))
	if not Helpers.check(self, m.enemies.enemy_shurikens.size() >= 4, "Phase 2 Boss AoE should fire 4-way Cross Wave"): return
	m._start_wave(1)
	var b8_new: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"])[0]
	if not Helpers.check(self, not bool(b8_new.get("phase2", false)) and m.enemies.enemy_shurikens.is_empty(), "Wave reset should clear Phase 2 & projectiles"): return

	# Save integrity tamper rejection + capture guard
	m.is_capture_mode = false
	m.best_score = 3100; m.best_combo = 14; m.best_streak = 4; m.best_wave = 2; m.best_rank = "S"
	m._save_records()
	var tam: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(m.SAVE_PATH))
	tam["best_score"] = 888888
	var tf := FileAccess.open(m.SAVE_PATH, FileAccess.WRITE)
	tf.store_string(JSON.stringify(tam))
	tf.close()
	m._load_records()
	if not Helpers.check(self, m.best_score == 0 and m.best_wave == 0, "Tampered save must reset to 0"): return
	m.best_score = 2200; m.best_combo = 11; m.best_streak = 4; m.best_wave = 1; m.best_rank = "S"
	m._save_records()

	m.vfx.spawn_shockwave(m.char_pos, Color.RED, 3.0, 0.2)
	m.vfx._process(0.5)
	if not Helpers.check(self, m.vfx._mesh_pool.size() >= 1, "VFX pool should retain recycled mesh"): return
	m.vfx.cleanup()
	if not Helpers.check(self, m.vfx._mesh_pool.is_empty() and m.vfx.fx_items.is_empty(), "VFX cleanup should empty pools"): return

	# 16. Sprint 9: Top-3 Hall of Fame UI/Defeat flow & E2E Input Smoke (F1, M, F5)
	m.is_capture_mode = false
	m._reset_records()
	m._record_run(2800, 3, 4, "S")
	m._record_run(1950, 2, 2, "A")
	m.hp = 1.0; m.score = 1350; m.parry_streak = 1; m.run_best_streak = 1; m.last_wave_rank = "B"
	m.invuln_t = 0.0; m.is_blocking = false; m.dash_timer = 0.0; m.rasengan_state = 0
	m.enemies.player_hit.emit(50.0, Vector2(0.0, 1.0)) # Defeat records 1350 run
	if not Helpers.check(self, m.top_runs.size() == 3 and int(m.top_runs[2]["score"]) == 1350, "Defeat should record run into top_runs"): return
	m.pause_menu.set_language("en")
	var vic_en: String = m.format_records_summary("victory", "S")
	if not Helpers.check(self, "Top 3 Hall of Fame:" in vic_en and "#1  2800 pts" in vic_en and "#3  1350 pts" in vic_en, "EN Victory summary missing Top-3 Hall of Fame"): return
	m.pause_menu.set_language("vi")
	var start_vi: String = m.format_records_summary("start")
	if not Helpers.check(self, "Bảng Vàng Top 3:" in start_vi and "#1  2800đ" in start_vi and "#3  1350đ" in start_vi, "VI Start summary missing Top-3 Hall of Fame"): return

	# E2E Input Smoke through real SceneTree Viewport -> _unhandled_input
	if m.pause_menu.is_open:
		m.pause_menu.toggle_open(false)
	var send_key := func(kc: Key) -> void:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.pressed = true
		ev.echo = false
		root.push_input(ev)

	if m.rpg_hud.help_visible:
		m.rpg_hud.toggle_help()
	send_key.call(KEY_F1)
	await process_frame
	if not Helpers.check(self, m.rpg_hud.help_visible and m.rpg_hud.help_panel.visible, "KEY_F1 should open help_panel"): return
	send_key.call(KEY_F1)
	await process_frame
	if not Helpers.check(self, not m.rpg_hud.help_visible and not m.rpg_hud.help_panel.visible, "KEY_F1 should close help_panel"): return

	m.sfx.set_muted(false)
	send_key.call(KEY_M)
	await process_frame
	if not Helpers.check(self, m.sfx.muted, "KEY_M should mute sfx"): return
	send_key.call(KEY_M)
	await process_frame
	if not Helpers.check(self, not m.sfx.muted, "KEY_M should unmute sfx"): return

	m.enemies.respawn_wave(2)
	m.enemies.spawn_orb(m.char_pos + Vector3(3.0, 0.0, 0.0))
	m.enemies._spawn_enemy_projectile(m.char_pos + Vector3(5.0, 0.0, 0.0), Vector2(-1.0, 0.0), true, m.enemies.enemies[0])
	m.hp = 35.0; m.ck = 12.0; m.score = 500
	send_key.call(KEY_F5)
	await process_frame
	if not Helpers.check(self, m.enemies.wave_level == 1 and m.enemies.orbs.is_empty() and m.enemies.enemy_shurikens.is_empty(), "KEY_F5 should reset wave, orbs, and projectiles"): return
	if not Helpers.check(self, m.hp == m.max_hp and m.ck == m.max_ck, "KEY_F5 should reset HP and CK to max"): return

	# 17. Sprint 10: Tamper Notice, 2-Step Reset Records, Hiraishin Gold Flash & Combat Input E2E
	m.is_capture_mode = false
	m.pause_menu.set_language("vi")
	m._reset_records()
	m._record_run(2400, 2, 3, "S")
	var tam10: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(m.SAVE_PATH))
	tam10["best_score"] = 777777
	var tf10 := FileAccess.open(m.SAVE_PATH, FileAccess.WRITE)
	tf10.store_string(JSON.stringify(tam10))
	tf10.close()
	m._load_records()
	if not Helpers.check(self, m.save_tamper_detected and m.best_score == 0, "Tamper should set save_tamper_detected and reset records"): return
	if not Helpers.check(self, m.missions.toast_label.visible and "đặt lại về 0" in m.missions.toast_label.text, "VI SAVE_TAMPER_RESET toast missing"): return
	if not Helpers.check(self, m.pause_menu.status_lbl.visible and m.pause_menu.status_key == "SAVE_TAMPER_RESET", "PauseMenu SAVE_TAMPER_RESET notice missing"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "Save file tampered" in m.pause_menu.status_lbl.text, "EN live SAVE_TAMPER_RESET notice missing"): return

	# Capture mode must NOT auto-display tamper toast/notice
	m.missions.toast_label.visible = false
	m.pause_menu.status_lbl.visible = false
	m.pause_menu.status_key = ""
	var tf_cap := FileAccess.open(m.SAVE_PATH, FileAccess.WRITE)
	tf_cap.store_string(JSON.stringify(tam10))
	tf_cap.close()
	m.is_capture_mode = true
	m._load_records()
	if not Helpers.check(self, m.save_tamper_detected and not m.missions.toast_label.visible and not m.pause_menu.status_lbl.visible, "Capture mode should suppress auto tamper notice"): return
	m.is_capture_mode = false

	# 2-Step Reset Records in PauseMenu + SHA-256 re-sign
	m.pause_menu.set_language("vi")
	m._reset_records()
	m._record_run(2800, 3, 4, "S")
	m._record_run(1950, 2, 2, "A")
	m.pause_menu.show_screen("pause", m.format_records_summary("pause"))
	if not Helpers.check(self, m.pause_menu.reset_btn.text == "Xóa Kỷ Lục", "VI Reset Records button text mismatch"): return
	m.pause_menu.reset_btn.pressed.emit()
	if not Helpers.check(self, m.pause_menu.reset_confirm_t > 3.0 and m.pause_menu.reset_btn.text == "Xác nhận Xóa?" and m.best_score == 2800, "1st reset press should enter 3.5s confirm state without deleting"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, m.pause_menu.reset_btn.text == "Confirm Reset?", "Live EN Confirm Reset text mismatch"): return
	m.pause_menu._process(3.6)
	if not Helpers.check(self, m.pause_menu.reset_confirm_t == 0.0 and m.pause_menu.reset_btn.text == "Reset Records", "Reset confirm state should revert after 3.5s"): return
	m.pause_menu.reset_btn.pressed.emit()
	m.pause_menu.reset_btn.pressed.emit()
	if not Helpers.check(self, m.best_score == 0 and m.best_combo == 0 and m.best_streak == 0 and m.best_wave == 0 and m.best_rank == "-" and m.top_runs.is_empty(), "2nd reset press must clear all records"): return
	if not Helpers.check(self, "No recorded runs yet" in m.pause_menu.sub_lbl.text and "Best: 0 (-)" in m.rpg_hud.score_label.text, "Reset should update PauseMenu and HUD immediately"): return
	m.best_score = 999
	m._load_records()
	if not Helpers.check(self, not m.save_tamper_detected and m.best_score == 0 and m.top_runs.is_empty(), "Reset must write a valid SHA-256 signed JSON"): return

	# Combat Input E2E Smoke via root.push_input (unpaused, no Title/Pause overlay)
	if m.pause_menu.is_open:
		m.pause_menu.toggle_open(false)
	paused = false
	m.cam_mode = 0
	m.is_capture_mode = false
	var send_key_state := func(kc: Key, is_pressed: bool) -> void:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.pressed = is_pressed
		ev.echo = false
		root.push_input(ev)

	# KEY_E -> Rasengan
	m.rasengan_state = 0; m.rasengan_timer = 0.0; m.skill_cds["rasengan"] = 0.0; m.ck = 100.0; m.action_lock = 0.0
	send_key_state.call(KEY_E, true)
	await process_frame
	if not Helpers.check(self, m.rasengan_state == 1 and m.ck == 70.0 and m.skill_cds["rasengan"] > 0.0, "E2E KEY_E should trigger Rasengan and spend 30 CK"): return
	m.rasengan_state = 0; m.rasengan_timer = 0.0; m.hero.set_rasengan_visible(false); m.skill_cds["rasengan"] = 0.0

	# KEY_Q #1 -> Kunai throw; KEY_Q #2 -> Hiraishin teleport + Gold Flash + clear kunai
	m._ensure_clear_spawn()
	m.enemies.respawn_wave(1)
	m.facing_dir = Vector2(0.0, -1.0)
	m.kunais.clear(); m.skill_cds["kunai"] = 0.0; m.ck = 100.0; m.action_lock = 0.0
	send_key_state.call(KEY_Q, true)
	await process_frame
	if not Helpers.check(self, m.kunais.size() == 1 and m.skill_cds["kunai"] > 0.0, "E2E KEY_Q #1 should throw Kunai"): return
	m.kunais[0]["node"].position = m.char_pos + Vector3(6.0, 0.8, 0.0)
	var pre_tp: Vector3 = m.char_pos
	m.vfx.cleanup()
	m.ck = 100.0
	send_key_state.call(KEY_Q, true)
	await process_frame
	if not Helpers.check(self, m.kunais.is_empty() and m.char_pos.distance_to(pre_tp) > 1.0 and m.ck <= 86.0, "E2E KEY_Q #2 should trigger Hiraishin teleport and clear kunai"): return
	if not Helpers.check(self, m.vfx.fx_items.size() >= 4, "Hiraishin should spawn origin + destination Gold Flash VFX"): return

	# KEY_4 (lv >= 2) -> Chidori
	m.lv = 2; m.ck = 100.0; m.skill_cds["chidori"] = 0.0; m.rasengan_state = 0; m.action_lock = 0.0
	send_key_state.call(KEY_4, true)
	await process_frame
	if not Helpers.check(self, m.skill_cds["chidori"] > 0.0 and m.ck < 60.0, "E2E KEY_4 at Lv.2+ should trigger Chidori"): return

	# KEY_B rising edge -> Perfect Parry window
	m.is_grounded = true; m.rasengan_state = 0; m.is_blocking = false; m._held_keys.clear(); m.parry_window_t = 0.0
	send_key_state.call(KEY_B, true)
	await process_frame
	if not Helpers.check(self, m.is_blocking and m.parry_window_t > 0.0, "E2E KEY_B rising edge should activate parry_window_t > 0"): return
	send_key_state.call(KEY_B, false)
	await process_frame
	if not Helpers.check(self, not m.is_blocking and m.parry_window_t == 0.0, "E2E KEY_B release should clear blocking"): return

	# 18. Sprint 11: Full Movement/Melee/Clone Input E2E & Camera Sensitivity Input
	m._ensure_clear_spawn()
	m.is_capture_mode = false
	m.cam_mode = 0
	m.action_lock = 0.0; m.rasengan_state = 0; m.dash_timer = 0.0; m.slide_timer = 0.0
	m.is_blocking = false; m._held_keys.clear()

	# KEY_W movement -> actual Naruto displacement
	var pos_before_w: Vector3 = m.char_pos
	send_key_state.call(KEY_W, true)
	for _mw in 4:
		await process_frame
	send_key_state.call(KEY_W, false)
	await process_frame
	if not Helpers.check(self, m.char_pos.distance_to(pos_before_w) > 0.05, "E2E KEY_W movement should displace Naruto"): return

	# MouseButton LEFT -> Taijutsu Melee combo + Slash VFX
	m.combo_step = 0; m.action_lock = 0.0; m.vfx.cleanup()
	var mb_left := InputEventMouseButton.new()
	mb_left.button_index = MOUSE_BUTTON_LEFT
	mb_left.pressed = true
	root.push_input(mb_left)
	await process_frame
	if not Helpers.check(self, m.combo_step == 1 and m.action_lock > 0.0 and m.vfx.fx_items.size() >= 1, "E2E MOUSE_BUTTON_LEFT should trigger melee combo and slash VFX"): return
	m.action_lock = 0.0

	# MouseMotion with cam_sens -> camera yaw scales by cam_sens
	m.mouse_look = true; m.cam_sens = 2.0
	var yaw_before: float = m.cam_yaw
	var mm_ev := InputEventMouseMotion.new()
	mm_ev.relative = Vector2(20.0, 0.0)
	root.push_input(mm_ev)
	await process_frame
	m.mouse_look = false
	if not Helpers.check(self, absf(wrapf(m.cam_yaw - yaw_before, -PI, PI)) > 0.15, "E2E MouseMotion should rotate cam_yaw scaled by cam_sens"): return

	# KEY_R -> Kage Bunshin clones + gold shockwave + AI frames + F5 cleanup
	m._clear_clones()
	m.vfx.cleanup()
	m.ck = 100.0; m.skill_cds["clones"] = 0.0; m.lv = 3
	send_key_state.call(KEY_R, true)
	await process_frame
	if not Helpers.check(self, m.clones.size() == 3 and m.skill_cds["clones"] > 0.0 and m.ck < 70.0, "E2E KEY_R at Lv.3 should spawn 3 Kage Bunshin clones and spend 35 CK"): return
	if not Helpers.check(self, m.vfx.fx_items.size() >= 1, "KEY_R should spawn gold-white summon shockwave VFX"): return
	for _cf in 4:
		await process_frame
	for cl_item in m.clones:
		var cl_node: Node3D = cl_item["node"]
		if not Helpers.check(self, is_instance_valid(cl_node) and not m.city.is_blocked(cl_node.position.x, cl_node.position.z, 0.25, cl_node.position.y), "Clone AI must remain valid and unblocked"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.clones.is_empty(), "E2E KEY_F5 should clear all active clones"): return

	# Clone expiry cleanup check
	m.ck = 100.0; m.skill_cds["clones"] = 0.0
	send_key_state.call(KEY_R, true)
	await process_frame
	if not Helpers.check(self, m.clones.size() >= 2, "Clones should spawn before expiry check"): return
	for cl_item in m.clones:
		cl_item["life"] = 0.01
	m._update_clones(0.05)
	if not Helpers.check(self, m.clones.is_empty(), "Expired clones should be removed cleanly"): return

	# 19. Sprint 12: Modal ESC, Drone TAB, Invert Y MouseMotion & Audio Volume E2E
	if m.pause_menu.is_open:
		m.pause_menu.toggle_open(false)
	paused = false
	m.mouse_look = false
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	if not Helpers.check(self, m.pause_menu.is_open and paused, "E2E KEY_ESCAPE #1 should open PauseMenu and pause"): return
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	if not Helpers.check(self, not m.pause_menu.is_open and not paused, "E2E KEY_ESCAPE #2 should close PauseMenu and resume"): return

	# KEY_TAB Drone camera toggle + rpg_hud.help_hint sync
	m.cam_mode = 0
	m.pause_menu.set_language("en")
	send_key_state.call(KEY_TAB, true)
	await process_frame
	if not Helpers.check(self, m.cam_mode == 1 and "F4Map Fly" in m.rpg_hud.help_hint.text, "E2E KEY_TAB #1 should enter Drone mode and update help_hint"): return
	send_key_state.call(KEY_TAB, true)
	await process_frame
	if not Helpers.check(self, m.cam_mode == 0 and "(Hokage)" in m.rpg_hud.help_hint.text, "E2E KEY_TAB #2 should exit Drone mode and restore help_hint"): return

	# Invert Y MouseMotion pitch direction
	m.mouse_look = true; m.cam_sens = 1.0
	m.cam_pitch = 0.60; m.invert_y = false
	var mm_y := InputEventMouseMotion.new()
	mm_y.relative = Vector2(0.0, 40.0)
	root.push_input(mm_y)
	await process_frame
	var pitch_norm: float = m.cam_pitch
	m.cam_pitch = 0.60; m.invert_y = true
	root.push_input(mm_y)
	await process_frame
	var pitch_inv: float = m.cam_pitch
	m.mouse_look = false; m.invert_y = false
	if not Helpers.check(self, pitch_norm > 0.60 and pitch_inv < 0.60, "E2E MouseMotion should invert cam_pitch direction when invert_y=true"): return

	# Audio Volume + [M] mute sync
	m.sfx.set_muted(false)
	m.sfx.set_volume(0.55)
	send_key_state.call(KEY_M, true)
	await process_frame
	if not Helpers.check(self, m.sfx.muted and (AudioServer.get_bus_count() == 0 or AudioServer.is_bus_mute(0)), "E2E KEY_M should mute sfx and Master bus"): return
	send_key_state.call(KEY_M, true)
	await process_frame
	if not Helpers.check(self, not m.sfx.muted and (AudioServer.get_bus_count() == 0 or not AudioServer.is_bus_mute(0)), "E2E KEY_M should unmute sfx and Master bus"): return
	m.sfx.set_volume(0.85)

	# 20. Sprint 13: Ichiraku Ramen Stamina Buff, F5 Reset, Drone WASD Bounds & Paused PauseMenu E2E
	m.cam_mode = 0
	m.enemies.respawn_wave(1)
	m.pause_menu.set_language("en")
	m.ramen_cd = 0.0; m.ramen_buff_t = 0.0
	m.hp = 60.0; m.ck = 40.0
	m.char_pos = m.city.ramen_pos
	m._update_player(0.016)
	m._update_hud()
	if not Helpers.check(self, m.hp == m.max_hp and m.ck == m.max_ck and m.ramen_buff_t > 19.0 and m.ramen_cd > 29.0, "Ichiraku Ramen should heal full HP/CK and grant 20s buff + 30s CD"): return
	if not Helpers.check(self, m.rpg_hud.ramen_badge.visible and "Ramen Stamina" in m.rpg_hud.ramen_label.text, "Ramen Stamina HUD badge EN missing after activation"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "Thể lực Ramen" in m.rpg_hud.ramen_label.text, "Ramen Stamina HUD badge VI sync failed"): return

	# +15% move speed & +4/s CK regen verification
	m._ensure_clear_spawn()
	m.cam_yaw = 0.0; m.is_blocking = false; m.action_lock = 0.0; m.dash_timer = 0.0; m.slide_timer = 0.0; m.rasengan_state = 0
	m.ramen_buff_t = 0.0
	var z_base0: float = m.char_pos.z
	send_key_state.call(KEY_W, true)
	m._update_player(0.05)
	var dist_base: float = z_base0 - m.char_pos.z
	m._ensure_clear_spawn()
	m.ramen_buff_t = 15.0
	var z_buff0: float = m.char_pos.z
	m._update_player(0.05)
	var dist_buff: float = z_buff0 - m.char_pos.z
	send_key_state.call(KEY_W, false)
	if not Helpers.check(self, dist_base > 0.3 and dist_buff > dist_base * 1.10, "Ramen Stamina should boost KEY_W displacement by +15%%"): return

	m.ck = 50.0; m.on_water = false
	m._update_player(0.10)
	if not Helpers.check_near(self, m.ck, 51.8, 0.08, "Ramen Stamina should add +4.0/s passive CK regen"): return

	# F5 resets ramen_buff_t & ramen_cd cleanly
	send_key_state.call(KEY_F5, true)
	await process_frame
	m._update_hud()
	if not Helpers.check(self, m.ramen_buff_t == 0.0 and m.ramen_cd == 0.0 and not m.rpg_hud.ramen_badge.visible, "KEY_F5 must clear ramen_buff_t, ramen_cd, and hide HUD badge"): return

	# Drone mode WASD E2E + city map bounds clamp
	var bnd: float = m.city.get_map_half_bound()
	m.cam_mode = 0; m.cam_yaw = 0.0
	send_key_state.call(KEY_TAB, true)
	await process_frame
	m.drone_target = Vector3(bnd - 2.0, 0.0, -(bnd - 2.0))
	send_key_state.call(KEY_D, true)
	send_key_state.call(KEY_W, true)
	send_key_state.call(KEY_SHIFT, true)
	m._update_drone(0.5)
	send_key_state.call(KEY_D, false)
	send_key_state.call(KEY_W, false)
	if not Helpers.check(self, absf(m.drone_target.x - bnd) < 0.01 and absf(m.drone_target.z + bnd) < 0.01, "Drone WASD should clamp to +X/-Z city map bounds"): return
	m.drone_target = Vector3(-(bnd - 2.0), 0.0, bnd - 2.0)
	send_key_state.call(KEY_A, true)
	send_key_state.call(KEY_S, true)
	m._update_drone(0.5)
	send_key_state.call(KEY_A, false)
	send_key_state.call(KEY_S, false)
	send_key_state.call(KEY_SHIFT, false)
	if not Helpers.check(self, absf(m.drone_target.x + bnd) < 0.01 and absf(m.drone_target.z - bnd) < 0.01, "Drone WASD should clamp to -X/+Z city map bounds"): return
	send_key_state.call(KEY_TAB, true)
	await process_frame

	# Paused PauseMenu E2E via KEY_ESCAPE
	m.sfx.set_muted(false); m.invert_y = false; m.audio_vol = 0.85; m.cam_sens = 1.0
	m.pause_menu.set_language("vi")
	m._sync_settings_ui()
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	if not Helpers.check(self, paused and m.pause_menu.is_open, "E2E KEY_ESCAPE should open PauseMenu"): return
	m.pause_menu.mute_btn.pressed.emit()
	m.pause_menu.invert_btn.pressed.emit()
	m.pause_menu.lang_btn.pressed.emit()
	m.pause_menu.vol_slider.value = 0.50
	m.pause_menu.sens_slider.value = 1.5
	m._load_records()
	if not Helpers.check(self, not m.save_tamper_detected and m.sfx.muted and m.invert_y and m.lang_code == "en" and absf(m.audio_vol - 0.50) < 0.01 and absf(m.cam_sens - 1.5) < 0.01, "E2E Paused PauseMenu controls & SHA-256 persistence failed"): return
	m.sfx.set_muted(false); m.invert_y = false; m.audio_vol = 0.85; m.cam_sens = 1.0
	m.pause_menu.set_language("vi")
	m._sync_settings_ui()
	m._save_records()
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	if not Helpers.check(self, not paused and not m.pause_menu.is_open, "E2E KEY_ESCAPE should close PauseMenu"): return

	# 21. Sprint 14: Minimap Ichiraku Marker + Legend E2E & Drone MouseWheel/Altitude Clamp E2E
	var mc = m.missions.minimap_widget
	if not Helpers.check(self, mc != null and mc.has_ramen and mc.ramen_pos == m.city.ramen_pos, "E2E Minimap missing Ichiraku ramen_pos"): return
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "Ichiraku" in m.missions.minimap_legend.text and "Scroll" in m.missions.minimap_legend.text, "E2E Minimap legend EN mismatch"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "Bí Kíp" in m.missions.minimap_legend.text, "E2E Minimap legend VI mismatch"): return

	m.cam_mode = 0
	m.drone_dist = 76.8
	send_key_state.call(KEY_TAB, true)
	await process_frame
	if not Helpers.check(self, m.cam_mode == 1, "E2E should enter Drone cam_mode == 1"): return

	var send_wheel := func(btn: MouseButton, count: int) -> void:
		for _i in count:
			var wb := InputEventMouseButton.new()
			wb.button_index = btn
			wb.pressed = true
			root.push_input(wb)
	send_wheel.call(MOUSE_BUTTON_WHEEL_UP, 30)
	await process_frame
	if not Helpers.check_near(self, m.drone_dist, m.DRONE_DIST_MIN, 0.01, "E2E MOUSE_BUTTON_WHEEL_UP must clamp drone_dist to DRONE_DIST_MIN"): return

	send_wheel.call(MOUSE_BUTTON_WHEEL_DOWN, 35)
	await process_frame
	if not Helpers.check_near(self, m.drone_dist, m.DRONE_DIST_MAX, 0.01, "E2E MOUSE_BUTTON_WHEEL_DOWN must clamp drone_dist to DRONE_DIST_MAX"): return

	# Drone altitude ascend/descend + safe roof/ground camera Y clamp
	m.drone_target = Vector3(m.city.spawn_xz.x, 78.0, m.city.spawn_xz.y)
	send_key_state.call(KEY_E, true)
	m._update_drone(0.5)
	send_key_state.call(KEY_E, false)
	if not Helpers.check_near(self, m.drone_target.y, m.DRONE_ALT_MAX, 0.01, "E2E KEY_E should clamp Drone altitude to DRONE_ALT_MAX"): return
	m.drone_target.y = 2.0
	send_key_state.call(KEY_Q, true)
	m._update_drone(0.5)
	send_key_state.call(KEY_Q, false)
	if not Helpers.check_near(self, m.drone_target.y, m.DRONE_ALT_MIN, 0.01, "E2E KEY_Q should clamp Drone altitude to DRONE_ALT_MIN"): return
	m._update_camera(0.5)
	if not Helpers.check(self, m.cam.position.y >= m.city.get_floor_height(m.cam.position.x, m.cam.position.z, 999.0), "E2E Drone camera Y must remain safely above ground/rooftops"): return

	send_key_state.call(KEY_TAB, true)
	await process_frame
	m.drone_dist = 76.8

	# 22. Sprint 15: KEY_N Minimap Zoom, KEY_G / Shift+G Waypoint Beacon (Play & Drone) & Low-HP Ichiraku Aid E2E
	m.cam_mode = 0
	m.missions.set_minimap_zoom(210.0)
	m.missions.clear_waypoint()
	await process_frame
	m.pause_menu.set_language("en")
	var rel_210: Vector2 = mc.world_to_minimap(m.missions.player_xz + Vector2(180.0, 0.0))["rel"]
	send_key_state.call(KEY_N, true)
	await process_frame
	var rel_420: Vector2 = mc.world_to_minimap(m.missions.player_xz + Vector2(180.0, 0.0))["rel"]
	if not Helpers.check_near(self, m.missions.get_minimap_radius(), 420.0, 0.01, "E2E KEY_N #1 should toggle minimap zoom to 420m"): return
	if not Helpers.check(self, rel_420.is_equal_approx(rel_210 * 0.5) and "420m" in m.missions.toast_label.text, "E2E 420m zoom should halve projection scale and show toast"): return
	send_key_state.call(KEY_N, true)
	await process_frame
	if not Helpers.check_near(self, m.missions.get_minimap_radius(), 210.0, 0.01, "E2E KEY_N #2 should toggle minimap zoom back to 210m"): return

	# Play mode KEY_G place -> repeat near (<12m) clear
	send_key_state.call(KEY_G, true)
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint and is_instance_valid(m.missions.waypoint_node) and mc.has_waypoint, "E2E KEY_G in Play mode should place Cyan Waypoint"): return
	if not Helpers.check(self, Vector2(m.missions.waypoint_pos.x, m.missions.waypoint_pos.z).distance_to(Vector2(m.char_pos.x, m.char_pos.z)) < 0.5, "Play mode Waypoint must match char_pos XZ"): return
	send_key_state.call(KEY_G, true)
	await process_frame
	if not Helpers.check(self, not m.missions.has_waypoint and m.missions.waypoint_node == null and not mc.has_waypoint, "E2E KEY_G near existing waypoint (<12m) must clear it"): return

	# Drone mode KEY_G place (bounds clamped) + Shift+G clear + KEY_F5 cleanup
	send_key_state.call(KEY_TAB, true)
	await process_frame
	m.drone_target = Vector3(bnd + 40.0, 12.0, -bnd - 40.0)
	send_key_state.call(KEY_G, true)
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint and absf(m.missions.waypoint_pos.x - bnd) < 0.01 and absf(m.missions.waypoint_pos.z + bnd) < 0.01, "E2E KEY_G in Drone mode must place and clamp waypoint to city bounds"): return
	var shift_g := InputEventKey.new()
	shift_g.keycode = KEY_G; shift_g.shift_pressed = true; shift_g.pressed = true
	root.push_input(shift_g)
	await process_frame
	if not Helpers.check(self, not m.missions.has_waypoint and m.missions.waypoint_node == null, "E2E Shift+G must clear active waypoint"): return
	m.drone_target = Vector3(m.city.spawn_xz.x + 24.0, 4.0, m.city.spawn_xz.y - 18.0)
	send_key_state.call(KEY_G, true)
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint and is_instance_valid(m.missions.waypoint_node), "Waypoint should re-create cleanly in Drone mode"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.cam_mode == 0 and not m.missions.has_waypoint and m.missions.waypoint_node == null and not mc.has_waypoint, "E2E KEY_F5 must clear Waypoint Beacon and free node"): return

	# Low-HP Ichiraku Aid E2E (VI/EN + threshold + cooldown guard)
	m.hp = m.max_hp * 0.40; m.ramen_cd = 0.0
	m.pause_menu.set_language("en")
	m._update_hud()
	if not Helpers.check(self, m.missions.low_hp_aid and "● Ichiraku ~" in m.missions.mission_label.get_parsed_text(), "E2E Low-HP Ichiraku EN tracker hint missing"): return
	m.pause_menu.set_language("vi")
	m._update_hud()
	if not Helpers.check(self, "Ichiraku Hồi Máu ~" in m.missions.mission_label.get_parsed_text(), "E2E Low-HP Ichiraku VI tracker hint missing"): return
	m.hp = m.max_hp * 0.45
	m._update_hud()
	if not Helpers.check(self, not m.missions.low_hp_aid and not ("Ichiraku Hồi Máu" in m.missions.mission_label.get_parsed_text()), "E2E Low-HP hint must hide when HP >= 45%"): return
	m.hp = m.max_hp * 0.30; m.ramen_cd = 12.0
	m._update_hud()
	if not Helpers.check(self, not m.missions.low_hp_aid, "E2E Low-HP hint must hide while ramen_cd > 0"): return
	m.hp = m.max_hp; m.ramen_cd = 0.0; m._update_hud()

	# 23. Sprint 16: Minimap Click-to-Ping (MOUSE_BUTTON_RIGHT / MIDDLE), Bounds Clamp, Paused Guard & • WP ~XXm VI/EN
	m.missions.clear_waypoint()
	m.missions.set_minimap_zoom(210.0)
	m.pause_menu.set_language("en")
	m.rmb_held = false; m.mouse_look = false
	await process_frame
	var send_minimap_click := func(btn: MouseButton, local_pt: Vector2) -> void:
		var mb := InputEventMouseButton.new()
		mb.button_index = btn
		mb.pressed = true
		var win_pos: Vector2 = root.get_final_transform() * (mc.get_global_rect().position + local_pt)
		mb.position = win_pos
		mb.global_position = win_pos
		root.push_input(mb)

	var click_local: Vector2 = mc.size * 0.5 + Vector2(18.0, -24.0)
	var expected_wp: Vector3 = mc.minimap_to_world(click_local)
	expected_wp.x = clampf(expected_wp.x, -bnd, bnd)
	expected_wp.z = clampf(expected_wp.z, -bnd, bnd)
	send_minimap_click.call(MOUSE_BUTTON_RIGHT, click_local)
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint and is_instance_valid(m.missions.waypoint_node) and mc.has_waypoint, "E2E Right-Click on Minimap must place Cyan Waypoint"): return
	if not Helpers.check(self, not m.rmb_held, "E2E Minimap Right-Click must accept_event() without engaging rmb_held"): return
	if not Helpers.check(self, absf(m.missions.waypoint_pos.x - expected_wp.x) < 0.05 and absf(m.missions.waypoint_pos.z - expected_wp.z) < 0.05, "E2E Minimap Right-Click waypoint XZ must match minimap_to_world"): return
	if not Helpers.check(self, "• WP ~" in m.missions.mission_label.get_parsed_text(), "E2E Minimap ping EN must show • WP ~XXm in Mission Tracker"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "• Điểm Hẹn ~" in m.missions.mission_label.get_parsed_text(), "E2E Minimap ping VI must show • Điểm Hẹn ~XXm in Mission Tracker"): return
	if not Helpers.check(self, m.missions.minimap_legend.position.y >= m.missions.mission_label.position.y + m.missions.mission_label.size.y - 1.0, "E2E Mission Tracker waypoint line must not overlap Minimap legend"): return

	# Right-click ping at 420m zoom near city border -> must update & clamp to city bounds without engaging rmb_held
	m.missions.set_minimap_zoom(420.0)
	m.char_pos = Vector3(bnd - 25.0, m.char_pos.y, -bnd + 25.0)
	await process_frame
	send_minimap_click.call(MOUSE_BUTTON_RIGHT, mc.size * 0.5 + Vector2(82.0, -82.0))
	await process_frame
	if not Helpers.check(self, not m.rmb_held, "E2E Minimap Right-Click must accept_event() without engaging rmb_held"): return
	if not Helpers.check(self, absf(m.missions.waypoint_pos.x - bnd) < 0.05 and absf(m.missions.waypoint_pos.z + bnd) < 0.05, "E2E Minimap edge click must clamp waypoint to city bounds"): return

	# Paused guard: clicking Minimap while PauseMenu open must not overwrite waypoint
	var wp_before_pause: Vector3 = m.missions.waypoint_pos
	m.pause_menu.toggle_open(true)
	send_minimap_click.call(MOUSE_BUTTON_RIGHT, mc.size * 0.5 + Vector2(-32.0, 26.0))
	await process_frame
	if not Helpers.check(self, m.missions.waypoint_pos.is_equal_approx(wp_before_pause), "E2E Minimap click must be ignored while game is paused"): return
	m.pause_menu.toggle_open(false)

	send_key_state.call(KEY_F5, true)
	await process_frame
	m.missions.set_minimap_zoom(210.0)
	m.pause_menu.set_language("vi")

	# 24. Sprint 17: Waypoint Auto-Clear Grace, 3D Label3D, Offscreen Compass & F5 Cleanup E2E
	m._ensure_clear_spawn()
	m.cam_mode = 0
	m.missions.set_compass_obj(false)
	m.missions.clear_waypoint()
	m.pause_menu.set_language("en")
	m.missions.update_missions(0.02, m.char_pos, Vector2(0, -1), ([] as Array[Vector2]))
	send_key_state.call(KEY_G, true)
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint and not m.missions.waypoint_armed and is_instance_valid(m.missions.waypoint_label), "E2E KEY_G under feet must start unarmed with 3D Label3D"): return
	if not Helpers.check(self, "WP ~" in m.missions.waypoint_label.text, "E2E 3D waypoint label EN missing"): return
	m.missions.update_missions(0.6, m.char_pos, Vector2(0, -1), ([] as Array[Vector2]))
	if not Helpers.check(self, m.missions.has_waypoint, "E2E under-feet waypoint must stay active during < 1.5s grace"): return
	m.missions.update_missions(1.0, m.char_pos, Vector2(0, -1), ([] as Array[Vector2]))
	if not Helpers.check(self, not m.missions.has_waypoint and m.missions.waypoint_label == null and "Reached Waypoint!" in m.missions.toast_label.text, "E2E waypoint must auto-clear after grace with EN toast"): return

	# Minimap Ping > 10m away -> arms immediately -> compass visible when behind/offscreen, hidden when looking at it -> auto-clears < 8m
	m.missions.set_minimap_zoom(210.0)
	send_minimap_click.call(MOUSE_BUTTON_RIGHT, mc.size * 0.5 + Vector2(-24.0, 22.0))
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint and m.missions.waypoint_armed, "E2E remote Minimap ping (> 10m) must arm waypoint immediately"): return
	var wp_world: Vector3 = m.missions.waypoint_pos
	m.cam.position = wp_world + Vector3(0.0, 4.0, -35.0)
	m.cam.look_at(wp_world + Vector3(0.0, 4.0, -55.0), Vector3.UP) # Facing away from waypoint (waypoint is behind)
	m.missions.update_compass(m.cam)
	if not Helpers.check(self, m.missions.compass_widget.active and m.missions.compass_widget.dist_m > 0, "E2E offscreen compass must activate when waypoint is behind camera"): return
	m.cam.look_at(wp_world + Vector3(0.0, 2.0, 0.0), Vector3.UP) # Facing directly at waypoint
	m.missions.update_compass(m.cam)
	if not Helpers.check(self, not m.missions.compass_widget.active, "E2E offscreen compass must hide when waypoint is onscreen"): return

	# Walk into < 8.0m -> auto-clears + hides compass + VI toast
	m.pause_menu.set_language("vi")
	m.missions.update_missions(0.05, wp_world + Vector3(4.0, 0.0, 0.0), Vector2(0, -1), ([] as Array[Vector2]))
	if not Helpers.check(self, not m.missions.has_waypoint and not m.missions.compass_widget.active and "Đã tới Điểm Hẹn!" in m.missions.toast_label.text, "E2E entering < 8m of armed waypoint must auto-clear, hide compass & show VI toast"): return

	# F5 cleanup resets waypoint & compass state
	send_minimap_click.call(MOUSE_BUTTON_RIGHT, mc.size * 0.5 + Vector2(20.0, -18.0))
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint, "E2E waypoint should be active before F5 cleanup check"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, not m.missions.has_waypoint and not m.missions.waypoint_armed and m.missions.waypoint_grace_t == 0.0 and not m.missions.compass_widget.active, "E2E KEY_F5 must reset waypoint, arm/grace state & compass"): return

	# 25. Sprint 18: Dual Offscreen Compass (Low-HP [R] + Cyan WP) & World Ground Quick-Ping E2E
	m._ensure_clear_spawn()
	m.cam_mode = 0
	m.rmb_held = false; m.mouse_look = false
	m.pause_menu.set_language("en")
	m.missions.clear_waypoint()
	# Position camera away from both ramen_pos and waypoint so both are offscreen
	m.char_pos = Vector3(m.city.ramen_pos.x - 90.0, 0.25, m.city.ramen_pos.z - 50.0)
	m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
	m.cam.position = m.char_pos + Vector3(-5.0, 6.0, 12.0)
	m.cam.look_at(m.char_pos + Vector3(0.0, 4.0, -30.0), Vector3.UP)
	m.missions.set_waypoint(m.char_pos + Vector3(-70.0, 0.3, 45.0))
	m.hp = m.max_hp * 0.35; m.ramen_cd = 0.0
	m._update_hud()
	if not Helpers.check(self, m.missions.low_hp_aid and m.missions.compass_widget.markers.size() == 2, "E2E Low-HP + offscreen WP must render 2 compass markers"): return
	var has_r_e2e: bool = m.missions.compass_widget.markers.any(func(mk: Dictionary) -> bool: return mk.get("kind", "") == "ramen" and "● " in str(mk.get("label", "")))
	if not Helpers.check(self, has_r_e2e, "E2E Low-HP compass must show [R] XXm marker"): return
	m.hp = m.max_hp
	m._update_hud()
	if not Helpers.check(self, not m.missions.low_hp_aid and m.missions.compass_widget.markers.size() == 1, "E2E healing >= 45% must hide [R] compass marker"): return
	m.missions.clear_waypoint()

	# World Quick-Ping via InputEventMouseButton (avoiding Minimap rect)
	var send_world_click := func(btn: MouseButton, screen_pt: Vector2, alt: bool, pressed: bool = true) -> void:
		var mb := InputEventMouseButton.new()
		mb.button_index = btn
		mb.alt_pressed = alt
		mb.pressed = pressed
		var win_pos: Vector2 = root.get_final_transform() * screen_pt
		mb.position = win_pos
		mb.global_position = win_pos
		root.push_input(mb)

	var vp_sz: Vector2 = m.get_viewport().get_visible_rect().size
	if vp_sz.x < 1.0 or vp_sz.y < 1.0:
		vp_sz = Vector2(1280.0, 720.0)
	var vp_center := vp_sz * 0.5
	m.cam_look_pos = m.char_pos + Vector3(0.0, 1.0, 0.0)
	for _s1 in 4:
		m._update_camera(0.5)
	await process_frame
	# Play mode normal Right-Click (no Alt) -> must keep normal rmb_held camera orbit and NOT place waypoint
	send_world_click.call(MOUSE_BUTTON_RIGHT, vp_center, false, true)
	await process_frame
	if not Helpers.check(self, m.rmb_held and not m.missions.has_waypoint, "E2E Play mode plain Right-Click must still engage rmb_held without placing waypoint"): return
	send_world_click.call(MOUSE_BUTTON_RIGHT, vp_center, false, false)
	await process_frame
	if not Helpers.check(self, not m.rmb_held, "E2E Play mode Right-Click release must clear rmb_held"): return

	# Play mode Alt + Right-Click -> places waypoint accurately without engaging rmb_held
	var exp_play: Dictionary = m.missions.project_screen_to_city_ground(m.cam, vp_center, bnd)
	send_world_click.call(MOUSE_BUTTON_RIGHT, vp_center, true, true)
	await process_frame
	if not Helpers.check(self, bool(exp_play["hit"]) and m.missions.has_waypoint and not m.rmb_held, "E2E Play mode Alt+Right-Click must place waypoint without engaging rmb_held"): return
	if not Helpers.check(self, Vector2(m.missions.waypoint_pos.x, m.missions.waypoint_pos.z).distance_to(Vector2(exp_play["pos"].x, exp_play["pos"].z)) < 0.25, "E2E Play mode Alt+Right-Click waypoint must match projected ground XZ"): return
	m.missions.clear_waypoint()

	# Drone mode Right-Click & Middle-Click -> places waypoint without rmb_held or mouse_look
	m.cam_mode = 1
	m.drone_target = Vector3(m.char_pos.x, 4.0, m.char_pos.z)
	m.drone_dist = 42.0
	m.cam_pitch = 0.68
	for _s2 in 4:
		m._update_camera(0.5)
	await process_frame
	var exp_drone: Dictionary = m.missions.project_screen_to_city_ground(m.cam, vp_center, bnd)
	send_world_click.call(MOUSE_BUTTON_RIGHT, vp_center, false, true)
	await process_frame
	if not Helpers.check(self, bool(exp_drone["hit"]) and m.missions.has_waypoint and not m.rmb_held, "E2E Drone Right-Click must place waypoint without engaging rmb_held"): return
	if not Helpers.check(self, Vector2(m.missions.waypoint_pos.x, m.missions.waypoint_pos.z).distance_to(Vector2(exp_drone["pos"].x, exp_drone["pos"].z)) < 0.25, "E2E Drone Right-Click waypoint must match projected ground XZ"): return
	var drone_mid_pt := vp_sz * Vector2(0.20, 0.30)
	var exp_mid: Dictionary = m.missions.project_screen_to_city_ground(m.cam, drone_mid_pt, bnd)
	send_world_click.call(MOUSE_BUTTON_MIDDLE, drone_mid_pt, false, true)
	await process_frame
	if not Helpers.check(self, bool(exp_mid["hit"]) and m.missions.has_waypoint and not m.mouse_look, "E2E Drone Middle-Click must update waypoint without toggling mouse_look"): return
	if not Helpers.check(self, Vector2(m.missions.waypoint_pos.x, m.missions.waypoint_pos.z).distance_to(Vector2(exp_mid["pos"].x, exp_mid["pos"].z)) < 0.25, "E2E Drone Middle-Click waypoint must match projected ground XZ"): return

	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.cam_mode == 0 and not m.missions.has_waypoint and m.missions.compass_widget.markers.is_empty(), "E2E final F5 reset must clean cam_mode, waypoint & compass markers"): return

	# 26. Sprint 19: Nearest Objective Offscreen Pointer, PauseMenu Toggle + SHA-256 & Quick-Ping 3D Ground Pulse E2E
	m.is_capture_mode = false
	m.compass_obj = true
	m.missions.set_compass_obj(true)
	m._sync_settings_ui()
	m.missions.clear_waypoint()
	m.missions.set_low_hp_aid(false)
	m._ensure_clear_spawn()
	m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
	var obj19: Dictionary = m.missions.get_nearest_objective()
	if not Helpers.check(self, not obj19.is_empty() and not bool(obj19["is_boss"]), "E2E nearest objective must resolve incomplete Scroll/Landmark"): return
	var op19: Vector3 = obj19["pos"]
	m.cam.position = m.char_pos + Vector3(0.0, 5.0, 0.0)
	var away19 := Vector3(m.char_pos.x - op19.x, 0.0, m.char_pos.z - op19.z).normalized()
	if away19.length_squared() < 0.01:
		away19 = Vector3(0.0, 0.0, 1.0)
	m.cam.look_at(m.cam.position + away19 * 25.0, Vector3.UP)
	m.missions.update_compass(m.cam)
	var cw19 = m.missions.compass_widget
	if not Helpers.check(self, cw19.active and cw19.markers.any(func(mk: Dictionary) -> bool: return mk.get("kind", "") == "obj" and "[★] " in str(mk.get("label", "")) and not bool(mk.get("is_boss", false))), "E2E offscreen Scroll/Landmark must display gold [★] XXm compass arrow"): return
	m.cam.look_at(op19 + Vector3(0.0, 1.8, 0.0), Vector3.UP)
	m.missions.update_compass(m.cam)
	if not Helpers.check(self, not cw19.markers.any(func(mk: Dictionary) -> bool: return mk.get("kind", "") == "obj"), "E2E looking at nearest objective must hide [★] arrow"): return

	# Boss fallback when all Scrolls & Landmarks completed
	for s19 in m.missions.scrolls: s19["done"] = true
	for l19 in m.missions.landmark_goals: l19["done"] = true
	var boss19: Dictionary = m.missions.get_nearest_objective()
	if not Helpers.check(self, not boss19.is_empty() and bool(boss19["is_boss"]), "E2E completed objectives must fall back to alive Boss"): return
	var bp19: Vector3 = boss19["pos"]
	m.cam.look_at(m.cam.position + Vector3(m.char_pos.x - bp19.x, 0.0, m.char_pos.z - bp19.z).normalized() * 25.0, Vector3.UP)
	m.missions.update_compass(m.cam)
	if not Helpers.check(self, cw19.markers.any(func(mk: Dictionary) -> bool: return mk.get("kind", "") == "obj" and bool(mk.get("is_boss", false)) and (mk["fill_col"] as Color).r > 0.9), "E2E offscreen Boss fallback must display red [★] XXm compass arrow"): return
	for s19 in m.missions.scrolls: s19["done"] = false
	for l19 in m.missions.landmark_goals: l19["done"] = false

	# PauseMenu Obj Compass toggle + VI/EN + SHA-256 persistence E2E
	m.pause_menu.set_language("en")
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	if not Helpers.check(self, m.pause_menu.is_open and m.pause_menu.compass_btn.text == "Obj Compass: ON", "E2E PauseMenu must display EN Obj Compass: ON"): return
	m.pause_menu.compass_btn.pressed.emit()
	if not Helpers.check(self, not m.compass_obj and not m.missions.compass_obj and m.pause_menu.compass_btn.text == "Obj Compass: OFF", "E2E PauseMenu Obj Compass toggle OFF failed"): return
	m.pause_menu.lang_btn.pressed.emit()
	if not Helpers.check(self, m.pause_menu.compass_btn.text == "La bàn Mục tiêu: TẮT", "E2E PauseMenu VI Obj Compass OFF text mismatch"): return
	m.compass_obj = true
	m._load_records()
	if not Helpers.check(self, not m.save_tamper_detected and not m.compass_obj and not m.missions.compass_obj, "E2E compass_obj=false SHA-256 persistence failed"): return
	m.pause_menu.compass_btn.pressed.emit()
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	if not Helpers.check(self, not m.pause_menu.is_open and m.compass_obj and m.missions.compass_obj, "E2E PauseMenu restore Obj Compass ON & close failed"): return

	# Quick-Ping 3D Ground Pulse E2E across KEY_G, Minimap Ping, Play Alt+Right-Click & Drone Right-Click
	m.vfx.cleanup()
	m.cam_mode = 0
	m.missions.clear_waypoint()
	send_key_state.call(KEY_G, true)
	await process_frame
	if not Helpers.check(self, m.vfx.fx_items.size() == 1 and (m.vfx.fx_items[0]["mat"] as StandardMaterial3D).emission.b > 0.9, "E2E KEY_G waypoint placement must spawn Cyan ground pulse"): return

	m.vfx.cleanup()
	send_minimap_click.call(MOUSE_BUTTON_RIGHT, mc.size * 0.5 + Vector2(18.0, -24.0))
	await process_frame
	if not Helpers.check(self, m.vfx.fx_items.size() == 1 and m.vfx.fx_items[0]["type"] == "ring", "E2E Minimap ping must spawn Cyan ground pulse"): return

	m.vfx.cleanup()
	m.cam_look_pos = m.char_pos + Vector3(0.0, 1.0, 0.0)
	for _s3 in 4: m._update_camera(0.5)
	send_world_click.call(MOUSE_BUTTON_RIGHT, vp_center, true, true)
	await process_frame
	if not Helpers.check(self, m.vfx.fx_items.size() == 1 and m.vfx.fx_items[0]["type"] == "ring", "E2E Play Alt+Right-Click quick-ping must spawn Cyan ground pulse"): return

	m.vfx.cleanup()
	m.cam_mode = 1
	m.drone_target = Vector3(m.char_pos.x + 24.0, 4.0, m.char_pos.z - 18.0)
	m.drone_dist = 42.0; m.cam_pitch = 0.68
	for _s4 in 4: m._update_camera(0.5)
	send_world_click.call(MOUSE_BUTTON_RIGHT, vp_center, false, true)
	await process_frame
	if not Helpers.check(self, m.vfx.fx_items.size() == 1 and m.vfx.fx_items[0]["type"] == "ring", "E2E Drone Right-Click quick-ping must spawn Cyan ground pulse"): return
	m.vfx._process(1.0)
	if not Helpers.check(self, m.vfx.fx_items.is_empty() and m.vfx._mesh_pool.size() == 1, "E2E Quick-Ping ground pulse must recycle cleanly to vfx pool"): return
	m.vfx.cleanup()

	m.pause_menu.set_language("vi")
	m._save_records()
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.cam_mode == 0 and not m.missions.has_waypoint and not m.missions.compass_widget.markers.any(func(mk: Dictionary) -> bool: return mk.get("kind", "") == "wp"), "E2E final F5 reset must clean cam_mode & waypoint"): return

	# 27. Sprint 20: Minimap/World Ping-to-Cancel (<12m), Nearest Boss Tracker Fallback (VI/EN) & BGM Toggle E2E
	m.is_capture_mode = false
	m.pause_menu.set_language("en")
	m.cam_mode = 0
	m.missions.set_minimap_zoom(210.0)
	m.missions.clear_waypoint()
	await process_frame

	# Minimap Ping < 12m toggle-cancel vs >= 12m move
	var mm_pt1: Vector2 = mc.size * 0.5 + Vector2(20.0, -16.0)
	send_minimap_click.call(MOUSE_BUTTON_RIGHT, mm_pt1)
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint, "E2E Sprint 20 Minimap ping #1 must place waypoint"): return
	var wp20_pos1: Vector3 = m.missions.waypoint_pos
	send_minimap_click.call(MOUSE_BUTTON_RIGHT, mm_pt1 + Vector2(22.0, 0.0)) # ~52m >= 12m -> moves waypoint
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint and m.missions.waypoint_pos.distance_to(wp20_pos1) >= 12.0, "E2E Minimap ping >= 12m must move waypoint"): return
	send_minimap_click.call(MOUSE_BUTTON_RIGHT, mm_pt1 + Vector2(23.0, 0.0)) # ~2.4m < 12m -> cancels waypoint
	await process_frame
	if not Helpers.check(self, not m.missions.has_waypoint and "Waypoint cleared" in m.missions.toast_label.text, "E2E Minimap ping < 12m must cancel waypoint with TOAST_WAYPOINT_CLEARED"): return

	# Play Alt+Right-Click & Drone Right-Click < 12m toggle-cancel
	m.cam_look_pos = m.char_pos + Vector3(0.0, 1.0, 0.0)
	for _s5 in 4: m._update_camera(0.5)
	send_world_click.call(MOUSE_BUTTON_RIGHT, vp_center, true, true)
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint, "E2E Play Alt+Right-Click #1 must place waypoint"): return
	send_world_click.call(MOUSE_BUTTON_RIGHT, vp_center + Vector2(2.0, 0.0), true, true)
	await process_frame
	if not Helpers.check(self, not m.missions.has_waypoint and "Waypoint cleared" in m.missions.toast_label.text, "E2E Play Alt+Right-Click < 12m must cancel waypoint"): return

	m.cam_mode = 1
	m.drone_target = Vector3(m.char_pos.x, 4.0, m.char_pos.z)
	m.drone_dist = 42.0; m.cam_pitch = 0.68
	for _s6 in 4: m._update_camera(0.5)
	send_world_click.call(MOUSE_BUTTON_RIGHT, vp_center, false, true)
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint, "E2E Drone Right-Click #1 must place waypoint"): return
	send_world_click.call(MOUSE_BUTTON_RIGHT, vp_center + Vector2(2.0, 0.0), false, true)
	await process_frame
	if not Helpers.check(self, not m.missions.has_waypoint, "E2E Drone Right-Click < 12m must cancel waypoint"): return
	m.cam_mode = 0

	# Nearest Boss Tracker Fallback (VI/EN)
	for s20 in m.missions.scrolls: s20["done"] = true
	for l20 in m.missions.landmark_goals: l20["done"] = true
	m.missions.scrolls_done = m.missions.scrolls.size()
	m.missions.landmarks_done = m.missions.landmark_goals.size()
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "Nearest: Boss " in m.missions.mission_label.get_parsed_text() and "(~" in m.missions.mission_label.get_parsed_text(), "E2E EN tracker must display Nearest: Boss ... (~XXm)"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "Gần nhất: Thủ Lĩnh " in m.missions.mission_label.get_parsed_text() and "(~" in m.missions.mission_label.get_parsed_text(), "E2E VI tracker must display Gần nhất: Thủ Lĩnh ... (~XXm)"): return
	for s20 in m.missions.scrolls: s20["done"] = false
	for l20 in m.missions.landmark_goals: l20["done"] = false
	m.missions.scrolls_done = 0; m.missions.landmarks_done = 0

	# PauseMenu BGM Toggle E2E + layout fit inside 720p + SHA-256 persistence
	m.bgm_enabled = true
	m._sync_settings_ui()
	m.pause_menu.set_language("en")
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	if not Helpers.check(self, m.pause_menu.is_open and m.pause_menu.bgm_btn.get_parent() == m.pause_menu.mute_btn.get_parent() and m.pause_menu.bgm_btn.size.y <= m.pause_menu.mute_btn.size.y + 1.0, "E2E PauseMenu bgm_btn must share audio row without adding row height"): return
	if not Helpers.check(self, m.pause_menu.bgm_btn.text == "BGM: ON", "E2E PauseMenu EN BGM: ON mismatch"): return
	m.pause_menu.bgm_btn.pressed.emit()
	if not Helpers.check(self, not m.bgm_enabled and not m.sfx.bgm_enabled and not m.sfx.bgm_player.playing and m.pause_menu.bgm_btn.text == "BGM: OFF", "E2E PauseMenu BGM toggle OFF failed"): return
	m.pause_menu.lang_btn.pressed.emit()
	if not Helpers.check(self, m.pause_menu.bgm_btn.text == "Nhạc nền: TẮT", "E2E PauseMenu VI Nhạc nền: TẮT mismatch"): return
	m.bgm_enabled = true
	m._load_records()
	if not Helpers.check(self, not m.save_tamper_detected and not m.bgm_enabled and not m.sfx.bgm_enabled, "E2E bgm_enabled=false SHA-256 persistence failed"): return
	m.pause_menu.bgm_btn.pressed.emit()
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	if not Helpers.check(self, not m.pause_menu.is_open and m.bgm_enabled and m.sfx.bgm_enabled and m.sfx.bgm_player.playing, "E2E PauseMenu restore BGM ON & close failed"): return

	# 28. Sprint 21: Minimap Boss Distinction Ring + Smart BGM Ducking E2E
	m.bgm_enabled = true
	m._sync_settings_ui()
	m.sfx.set_muted(false)
	m.sfx.bgm_duck_t = 0.0; m.sfx.bgm_duck_db = 0.0; m.sfx.set_menu_ducked(false)
	m.sfx.bgm_player.volume_db = m.sfx.BGM_BASE_DB
	await process_frame
	var boss21: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	boss21["hp"] = float(boss21["max_hp"]) * 0.56
	m.enemies._damage_enemy(boss21, float(boss21["max_hp"]) * 0.16, Vector2(0, 1), 0.0, false, 0.0)
	await process_frame
	var boss_markers21: Array[Dictionary] = mc.enemy_markers_ref.filter(func(d: Dictionary) -> bool: return bool(d.get("is_boss", false)))
	if not Helpers.check(self, boss_markers21.size() >= 1 and bool(boss_markers21[0]["phase2"]), "E2E Minimap must receive Phase 2 Boss distinction metadata"): return
	if not Helpers.check(self, m.sfx.bgm_duck_t > 0.0 and m.sfx.bgm_player.volume_db <= -21.9, "E2E boss_phase2_entered must duck BGM to -22.0 dB"): return
	# Clear roar duck before testing PauseMenu menu ducking
	m.sfx.bgm_duck_t = 0.0; m.sfx.bgm_duck_db = 0.0
	m.sfx.bgm_player.volume_db = m.sfx.BGM_BASE_DB
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	if not Helpers.check(self, m.pause_menu.is_open and m.sfx.menu_ducked and m.sfx.bgm_player.volume_db <= -24.9, "E2E Esc PauseMenu open must duck BGM by -7 dB to -25.0 dB"): return
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	if not Helpers.check(self, not m.pause_menu.is_open and not m.sfx.menu_ducked, "E2E Esc close must release menu duck"): return
	# Ensure BGM: OFF stays stopped even on PauseMenu toggle
	m.sfx.set_bgm_enabled(false)
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	if not Helpers.check(self, not m.sfx.bgm_player.playing, "E2E PauseMenu ducking must keep BGM stopped when BGM: OFF"): return
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	m.bgm_enabled = true
	m._sync_settings_ui()

	# 29. Sprint 22: Minimap Boss Legend (VI/EN), Phase 2 Radar Ripple + F5 Cleanup, & Fanfare Ducking E2E
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "◎ Boss" in m.missions.minimap_legend.get_parsed_text() and not ("\\n" in m.missions.minimap_legend.get_parsed_text()), "E2E EN minimap legend missing '◎ Boss'"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "◎ Thủ Lĩnh" in m.missions.minimap_legend.get_parsed_text() and not ("\\n" in m.missions.minimap_legend.get_parsed_text()), "E2E VI minimap legend missing '◎ Thủ Lĩnh'"): return

	m.enemies.respawn_wave(1)
	mc.clear_radar_pings()
	var boss22: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	boss22["hp"] = float(boss22["max_hp"]) * 0.56
	m.enemies._damage_enemy(boss22, float(boss22["max_hp"]) * 0.16, Vector2(0, 1), 0.0, false, 0.0)
	if not Helpers.check(self, mc.radar_pings.size() == 1, "E2E boss_phase2_entered must trigger MinimapCanvas radar ping"): return
	var r22_e0: float = mc.get_ping_radius(mc.radar_pings[0])
	mc._process(0.45)
	if not Helpers.check(self, mc.radar_pings.size() == 1 and mc.get_ping_radius(mc.radar_pings[0]) > r22_e0, "E2E MinimapCanvas radar ping radius must expand on delta"): return
	mc._process(1.25)
	if not Helpers.check(self, mc.radar_pings.is_empty(), "E2E MinimapCanvas radar ping must auto-expire after duration"): return
	mc.trigger_radar_ping(boss22["pos"], Color(1.0, 0.46, 0.12), 1.6)
	if not Helpers.check(self, mc.radar_pings.size() == 1, "E2E radar ping setup before F5 failed"): return

	m.bgm_enabled = true
	m._sync_settings_ui()
	m.sfx.set_muted(false)
	m.sfx.bgm_duck_t = 0.0; m.sfx.bgm_duck_db = 0.0; m.sfx.set_menu_ducked(false)
	m.sfx.bgm_player.volume_db = m.sfx.BGM_BASE_DB
	m.lv = 1; m.exp_cur = m.exp_next - 2
	m._gain_exp(5, m.char_pos)
	if not Helpers.check(self, m.sfx.bgm_duck_t >= 0.89 and m.sfx.bgm_player.volume_db <= -20.9, "E2E Level Up fanfare must duck BGM to -21.0 dB"): return
	m.sfx._process(0.95); m.sfx._process(0.30)
	if not Helpers.check_near(self, m.sfx.bgm_player.volume_db, -18.0, 0.05, "E2E Level Up BGM duck must recover to -18.0 dB"): return
	m.enemies.enemy_defeated.emit(m.enemies.total_enemies, m.enemies.total_enemies, m.char_pos, true)
	if not Helpers.check(self, m.sfx.bgm_duck_t >= 0.89 and m.sfx.bgm_player.volume_db <= -20.9, "E2E Wave Victory fanfare must duck BGM to -21.0 dB"): return
	m.sfx._process(0.95); m.sfx._process(0.30)
	if not Helpers.check_near(self, m.sfx.bgm_player.volume_db, -18.0, 0.05, "E2E Wave Victory BGM duck must recover to -18.0 dB"): return

	m.pause_menu.set_language("vi")
	m._save_records()
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.cam_mode == 0 and not m.missions.has_waypoint and not m.missions.compass_widget.markers.any(func(mk: Dictionary) -> bool: return mk.get("kind", "") == "wp"), "E2E Sprint 20 F5 cleanup failed"): return
	var f5_bosses: Array = m.enemies.get_minimap_markers().filter(func(em: Dictionary) -> bool: return bool(em.get("is_boss", false)))
	var f5_only_boss_spawn: bool = mc.radar_pings.size() == f5_bosses.size() and mc.radar_pings.all(func(rp: Dictionary) -> bool: return rp["color"].is_equal_approx(Color(1.0, 0.25, 0.2)) and is_equal_approx(float(rp["duration"]), 1.2))
	if not Helpers.check(self, m.sfx.bgm_duck_t == 0.0 and not m.sfx.menu_ducked and f5_only_boss_spawn, "E2E F5 must reset BGM ducking, clear old pings, and trigger Wave 1 Boss spawn ripple"): return

	# 30. Sprint 23: _play_fanfare(), Cyan Waypoint Ripple (KEY_G + Minimap Ping), & Wave Boss Spawn Ripple E2E
	m.sfx.set_muted(false)
	m.sfx.set_bgm_enabled(true)
	m.sfx.bgm_duck_t = 0.0; m.sfx.bgm_duck_db = 0.0; m.sfx.set_menu_ducked(false)
	m.sfx.bgm_player.volume_db = m.sfx.BGM_BASE_DB
	m._play_fanfare("mission_done", 0.9, -3.0)
	if not Helpers.check(self, m.sfx.bgm_duck_t >= 0.89 and m.sfx.bgm_player.volume_db <= -20.9, "E2E _play_fanfare must duck BGM to -21.0 dB"): return
	m.sfx._process(0.95); m.sfx._process(0.30)
	if not Helpers.check_near(self, m.sfx.bgm_player.volume_db, -18.0, 0.05, "E2E _play_fanfare BGM duck must recover to -18.0 dB"): return

	mc.clear_radar_pings()
	m.missions.clear_waypoint()
	send_key_state.call(KEY_G, true)
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint and mc.radar_pings.size() == 1, "E2E KEY_G must set waypoint and trigger Minimap ripple"): return
	if not Helpers.check(self, mc.radar_pings[0]["color"].is_equal_approx(Color(0.25, 0.95, 1.0)) and is_equal_approx(float(mc.radar_pings[0]["duration"]), 1.1), "E2E KEY_G waypoint ripple must be Cyan 1.1s"): return
	mc.clear_radar_pings()

	send_minimap_click.call(MOUSE_BUTTON_RIGHT, mc.size * Vector2(0.82, 0.24))
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint and mc.radar_pings.size() == 1, "E2E Minimap Ping must move waypoint and trigger Cyan ripple"): return
	if not Helpers.check(self, mc.radar_pings[0]["color"].is_equal_approx(Color(0.25, 0.95, 1.0)) and is_equal_approx(float(mc.radar_pings[0]["duration"]), 1.1), "E2E Minimap Ping ripple must be Cyan 1.1s"): return

	m._start_wave(2)
	var e2e_w2_bosses: Array = m.enemies.get_minimap_markers().filter(func(em: Dictionary) -> bool: return bool(em.get("is_boss", false)))
	if not Helpers.check(self, not e2e_w2_bosses.is_empty() and mc.radar_pings.size() == e2e_w2_bosses.size(), "E2E _start_wave(2) must clear Cyan ping and trigger Boss spawn ripple"): return
	if not Helpers.check(self, mc.radar_pings.all(func(rp: Dictionary) -> bool: return rp["color"].is_equal_approx(Color(1.0, 0.25, 0.2)) and is_equal_approx(float(rp["duration"]), 1.2)), "E2E Wave Boss spawn ripple must be red 1.2s"): return
	mc.clear_radar_pings()
	m.missions.clear_waypoint()

	# 31. Sprint 24: Minimap Hover Crosshair + ~XXm Readout & Boss Defeat / Wave Clear Gold Ripple E2E
	var send_minimap_motion := func(local_pt: Vector2) -> void:
		var mm := InputEventMouseMotion.new()
		var win_pos: Vector2 = root.get_final_transform() * (mc.get_global_rect().position + local_pt)
		mm.position = win_pos
		mm.global_position = win_pos
		root.push_input(mm)

	m.pause_menu.set_language("en")
	m.missions.set_minimap_zoom(210.0)
	m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_minimap_markers())
	await process_frame
	var h_pt24: Vector2 = mc.size * 0.5 + Vector2(42.5, 0.0)
	for cand_off24 in [Vector2(42.5, 0.0), Vector2(-42.5, 0.0), Vector2(0.0, 42.5), Vector2(0.0, -42.5)]:
		var p_c24: Vector2 = mc.size * 0.5 + (cand_off24 as Vector2)
		m.missions.set_minimap_zoom(210.0)
		var s210: bool = bool(mc.get_hover_snap(p_c24)["snap_active"])
		m.missions.set_minimap_zoom(420.0)
		var s420: bool = bool(mc.get_hover_snap(p_c24)["snap_active"])
		if not s210 and not s420:
			h_pt24 = p_c24
			break
	m.missions.set_minimap_zoom(210.0)
	send_minimap_motion.call(h_pt24)
	await process_frame
	if not Helpers.check(self, mc.hover_active and int(mc.get_hover_info()["dist_m"]) == 105 and str(mc.get_hover_info()["label"]) == "~105m", "E2E Minimap hover at 210m must display ~105m"): return

	send_key_state.call(KEY_N, true)
	await process_frame
	if not Helpers.check(self, mc.view_radius_m > 300.0 and int(mc.get_hover_info()["dist_m"]) == 210 and str(mc.get_hover_info()["label"]) == "~210m", "E2E KEY_N 420m zoom must update hover distance to ~210m"): return
	send_key_state.call(KEY_N, true)
	await process_frame

	mc.mouse_exited.emit()
	if not Helpers.check(self, not mc.hover_active, "E2E mouse_exited must disable Minimap hover_active"): return

	send_minimap_motion.call(mc.size * 0.5 + Vector2(20.0, -20.0))
	await process_frame
	if not Helpers.check(self, mc.hover_active, "E2E Minimap re-hover must re-enable hover_active"): return
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	if not Helpers.check(self, paused and not mc.hover_active, "E2E pausing via Esc must clear Minimap hover_active"): return
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame

	send_minimap_motion.call(mc.size * 0.5 + Vector2(20.0, -20.0))
	await process_frame
	mc.visible = false
	if not Helpers.check(self, not mc.hover_active, "E2E hiding Minimap must clear hover_active"): return
	mc.visible = true

	send_minimap_motion.call(mc.size * 0.5 + Vector2(20.0, -20.0))
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, not mc.hover_active, "E2E KEY_F5 must clear Minimap hover_active"): return

	# Boss defeat gold ripple E2E
	mc.clear_radar_pings()
	var boss24: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	boss24["hp"] = 1.0
	m.enemies._damage_enemy(boss24, 25.0, Vector2(0, 1), 0.0, false, 0.0)
	if not Helpers.check(self, mc.radar_pings.size() == 1 and mc.radar_pings[0]["color"].is_equal_approx(Color(1.0, 0.85, 0.25)) and is_equal_approx(float(mc.radar_pings[0]["duration"]), 1.4), "E2E Boss defeat must trigger gold 1.4s Minimap ripple"): return
	if not Helpers.check(self, mc.radar_pings[0]["xz"].is_equal_approx(Vector2(boss24["pos"].x, boss24["pos"].z)), "E2E Boss defeat gold ripple XZ must match Boss pos"): return

	# Wave clear gold ripple E2E
	m.enemies.respawn_wave(1)
	mc.clear_radar_pings()
	var alive24: Array = m.enemies.enemies.filter(func(x): return not x["dead"] and not x["is_boss"])
	var last_e24: Dictionary = alive24[0]
	for e24 in m.enemies.enemies:
		if e24 != last_e24:
			e24["dead"] = true
			e24["hp"] = 0.0
	m.enemies.defeated_count = m.enemies.total_enemies - 1
	last_e24["hp"] = 1.0
	m.enemies._damage_enemy(last_e24, 25.0, Vector2(0, 1), 0.0, false, 0.0)
	if not Helpers.check(self, mc.radar_pings.size() == 1 and mc.radar_pings[0]["color"].is_equal_approx(Color(1.0, 0.85, 0.25)) and is_equal_approx(float(mc.radar_pings[0]["duration"]), 1.4), "E2E Wave clear must trigger gold 1.4s Minimap ripple"): return
	if not Helpers.check(self, mc.radar_pings[0]["xz"].is_equal_approx(Vector2(last_e24["pos"].x, last_e24["pos"].z)), "E2E Wave clear gold ripple XZ must match final enemy pos"): return

	# 32. Sprint 25: Minimap Marker Hover Snap (Ichiraku/Boss/Scroll/Landmark VI/EN) & Snapped Waypoint Click E2E
	m.enemies.respawn_wave(1)
	for s25 in m.missions.scrolls: s25["done"] = false
	for l25 in m.missions.landmark_goals: l25["done"] = false
	m.missions.scrolls_done = 0; m.missions.landmarks_done = 0
	m.missions.clear_waypoint()
	mc.clear_radar_pings()
	m.missions.set_minimap_zoom(210.0)

	# Snap to Scroll (EN/VI) & Right-Click sets exact Scroll world XZ
	var s25_ground_list: Array = m.missions.scrolls.filter(func(x): return not bool(x.get("rooftop", false)) and (x["pos"] as Vector3).y < 3.5)
	var s25_target: Dictionary = s25_ground_list[0] if not s25_ground_list.is_empty() else m.missions.scrolls[0]
	var s25_pos: Vector3 = s25_target["pos"]
	m.char_pos = Vector3(clampf(s25_pos.x - 55.0, -bnd + 10.0, bnd - 10.0), m.char_pos.y, clampf(s25_pos.z + 30.0, -bnd + 10.0, bnd - 10.0))
	m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_minimap_markers())
	await process_frame
	var s25_pt: Vector2 = mc.world_to_minimap(Vector2(s25_pos.x, s25_pos.z))["pos"]
	m.pause_menu.set_language("en")
	send_minimap_motion.call(s25_pt + Vector2(6.0, -5.0))
	await process_frame
	var e2e_s_en: Dictionary = mc.get_hover_info()
	if not Helpers.check(self, mc.hover_active and bool(e2e_s_en["snap_active"]) and str(e2e_s_en["snap_kind"]) == "scroll" and "Scroll ~" in str(e2e_s_en["label"]), "E2E EN Minimap hover near Scroll must snap and show Scroll ~XXm"): return
	m.pause_menu.set_language("vi")
	var e2e_s_vi: Dictionary = mc.get_hover_info()
	if not Helpers.check(self, "Bí Kíp ~" in str(e2e_s_vi["label"]), "E2E VI Minimap hover near Scroll must show Bí Kíp ~XXm"): return
	send_minimap_click.call(MOUSE_BUTTON_RIGHT, s25_pt + Vector2(6.0, -5.0))
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint and absf(m.missions.waypoint_pos.x - clampf(s25_pos.x, -bnd, bnd)) < 0.05 and absf(m.missions.waypoint_pos.z - clampf(s25_pos.z, -bnd, bnd)) < 0.05, "E2E Right-Click during Scroll snap must place Waypoint at exact Scroll XZ"): return
	send_minimap_click.call(MOUSE_BUTTON_RIGHT, s25_pt + Vector2(6.0, -5.0))
	await process_frame
	if not Helpers.check(self, not m.missions.has_waypoint, "E2E Second Right-Click on snapped Scroll must toggle-clear Waypoint"): return

	# Snap to Boss (EN/VI) & Middle-Click sets exact Boss world XZ
	var b25: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	var b25_pos: Vector3 = b25["pos"]
	m.char_pos = Vector3(clampf(b25_pos.x - 60.0, -bnd + 10.0, bnd - 10.0), m.char_pos.y, clampf(b25_pos.z - 25.0, -bnd + 10.0, bnd - 10.0))
	m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_minimap_markers())
	await process_frame
	var b25_pt: Vector2 = mc.world_to_minimap(Vector2(b25_pos.x, b25_pos.z))["pos"]
	m.pause_menu.set_language("en")
	send_minimap_motion.call(b25_pt + Vector2(-5.0, 5.0))
	await process_frame
	var e2e_b_en: Dictionary = mc.get_hover_info()
	if not Helpers.check(self, bool(e2e_b_en["snap_active"]) and str(e2e_b_en["snap_kind"]) == "boss" and "Boss " in str(e2e_b_en["label"]), "E2E EN Minimap hover near Boss must snap with Boss title"): return
	m.pause_menu.set_language("vi")
	var e2e_b_vi: Dictionary = mc.get_hover_info()
	if not Helpers.check(self, "Thủ Lĩnh " in str(e2e_b_vi["label"]), "E2E VI Minimap hover near Boss must snap with Thủ Lĩnh title"): return
	send_minimap_click.call(MOUSE_BUTTON_RIGHT, b25_pt + Vector2(-5.0, 5.0))
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint and absf(m.missions.waypoint_pos.x - clampf(b25_pos.x, -bnd, bnd)) < 0.05 and absf(m.missions.waypoint_pos.z - clampf(b25_pos.z, -bnd, bnd)) < 0.05, "E2E Right-Click during Boss snap must place Waypoint at exact Boss XZ"): return
	m.missions.clear_waypoint()

	# Snap to Ichiraku [R] & Right-Click sets exact Ramen world XZ
	var r25_pos: Vector3 = m.city.ramen_pos
	m.char_pos = Vector3(clampf(r25_pos.x - 75.0, -bnd + 10.0, bnd - 10.0), m.char_pos.y, clampf(r25_pos.z + 40.0, -bnd + 10.0, bnd - 10.0))
	m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_minimap_markers())
	await process_frame
	var r25_proj: Dictionary = mc.world_to_minimap(Vector2(r25_pos.x, r25_pos.z))
	var r25_pt: Vector2 = r25_proj["pos"] if bool(r25_proj["inside"]) else r25_proj["clamped"]
	send_minimap_motion.call(r25_pt + Vector2(4.0, -3.5))
	await process_frame
	var e2e_r: Dictionary = mc.get_hover_info()
	if not Helpers.check(self, bool(e2e_r["snap_active"]) and str(e2e_r["snap_kind"]) == "ramen" and "Ichiraku ~" in str(e2e_r["label"]), "E2E Minimap hover near [R] must snap with Ichiraku ~XXm"): return
	send_minimap_click.call(MOUSE_BUTTON_RIGHT, r25_pt + Vector2(4.0, -3.5))
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint and absf(m.missions.waypoint_pos.x - clampf(r25_pos.x, -bnd, bnd)) < 0.05 and absf(m.missions.waypoint_pos.z - clampf(r25_pos.z, -bnd, bnd)) < 0.05, "E2E Right-Click during [R] snap must place Waypoint at exact Ichiraku XZ"): return
	m.missions.clear_waypoint()

	# Moving cursor > 12px away from all markers falls back to free ~XXm crosshair
	var free_pt25: Vector2 = mc.size * 0.5
	for _off_c in [Vector2(0.0, 0.0), Vector2(36.0, 36.0), Vector2(-36.0, -36.0), Vector2(48.0, -24.0), Vector2(-48.0, 24.0)]:
		var cand: Vector2 = mc.size * 0.5 + _off_c
		if not bool(mc.get_hover_snap(cand)["snap_active"]):
			free_pt25 = cand
			break
	send_minimap_motion.call(free_pt25)
	await process_frame
	var e2e_free: Dictionary = mc.get_hover_info()
	if not Helpers.check(self, not bool(e2e_free["snap_active"]) and str(e2e_free["label"]).begins_with("~"), "E2E moving > 12px from markers must restore free ~XXm crosshair"): return

	# 33. Sprint 26: Minimap Roof Tag, [RMB] WP Micro-Hint & Mission Card Nearest Left-Click E2E
	m.missions.clear_waypoint()
	mc.clear_radar_pings()
	m.missions.set_minimap_zoom(210.0)
	var roof_s26: Dictionary = {}
	var ground_s26: Dictionary = {}
	for sc26 in m.missions.scrolls:
		if not bool(sc26.get("done", false)):
			if bool(sc26.get("rooftop", false)) or (sc26["pos"] as Vector3).y >= 3.5:
				if roof_s26.is_empty():
					roof_s26 = sc26
			elif ground_s26.is_empty():
				ground_s26 = sc26
	if not Helpers.check(self, not roof_s26.is_empty() and not ground_s26.is_empty(), "E2E requires both rooftop and ground scrolls"): return

	var rs_pos26: Vector3 = roof_s26["pos"]
	m.char_pos = Vector3(clampf(rs_pos26.x - 50.0, -bnd + 10.0, bnd - 10.0), m.char_pos.y, clampf(rs_pos26.z + 32.0, -bnd + 10.0, bnd - 10.0))
	m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_minimap_markers())
	await process_frame
	var rs_pt26: Vector2 = mc.world_to_minimap(Vector2(rs_pos26.x, rs_pos26.z))["pos"]
	m.pause_menu.set_language("en")
	send_minimap_motion.call(rs_pt26 + Vector2(4.0, -4.0))
	await process_frame
	var e2e_rs_en: Dictionary = mc.get_hover_info()
	var e2e_hint_en: Dictionary = mc.get_hover_hint_info()
	if not Helpers.check(self, bool(e2e_rs_en["snap_active"]) and bool(e2e_rs_en["is_roof"]) and "(Roof) ~" in str(e2e_rs_en["label"]), "E2E EN hover on rooftop Scroll must display (Roof) ~XXm"): return
	if not Helpers.check(self, bool(e2e_hint_en["active"]) and str(e2e_hint_en["text"]) == "[RMB] WP · [MMB] Zoom", "E2E hover_active must show [RMB] WP · [MMB] Zoom micro-hint"): return
	m.pause_menu.set_language("vi")
	var e2e_rs_vi: Dictionary = mc.get_hover_info()
	var e2e_hint_vi: Dictionary = mc.get_hover_hint_info()
	if not Helpers.check(self, "(Nóc) ~" in str(e2e_rs_vi["label"]) and str(e2e_hint_vi["text"]) == "[P] Hẹn · [G] Zoom", "E2E VI hover on rooftop Scroll must show (Nóc) ~XXm and [P] Hẹn · [G] Zoom"): return

	# Ground Scroll must NOT show Roof tag
	var gs_pos26: Vector3 = ground_s26["pos"]
	m.char_pos = Vector3(clampf(gs_pos26.x - 45.0, -bnd + 10.0, bnd - 10.0), m.char_pos.y, clampf(gs_pos26.z + 25.0, -bnd + 10.0, bnd - 10.0))
	m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_minimap_markers())
	await process_frame
	var gs_pt26: Vector2 = mc.world_to_minimap(Vector2(gs_pos26.x, gs_pos26.z))["pos"]
	m.pause_menu.set_language("en")
	send_minimap_motion.call(gs_pt26 + Vector2(3.0, 3.0))
	await process_frame
	var e2e_gs_en: Dictionary = mc.get_hover_info()
	if not Helpers.check(self, bool(e2e_gs_en["snap_active"]) and not bool(e2e_gs_en["is_roof"]) and not ("(Roof)" in str(e2e_gs_en["label"])), "E2E ground Scroll hover must NOT display (Roof) tag"): return

	# Micro-hint hides on mouse_exited, Esc pause, and KEY_F5
	mc.mouse_exited.emit()
	if not Helpers.check(self, not bool(mc.get_hover_hint_info()["active"]), "E2E mouse_exited must hide micro-hint"): return
	send_minimap_motion.call(gs_pt26)
	await process_frame
	if not Helpers.check(self, bool(mc.get_hover_hint_info()["active"]), "E2E re-hover must show micro-hint"): return
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	if not Helpers.check(self, paused and not bool(mc.get_hover_hint_info()["active"]), "E2E Esc pause must hide micro-hint"): return
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	send_minimap_motion.call(gs_pt26)
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, not bool(mc.get_hover_hint_info()["active"]), "E2E KEY_F5 must hide micro-hint"): return

	# Left-Click on MissionCard / Nearest line sets Cyan Waypoint & toggles off on 2nd click WITHOUT triggering Taijutsu attack
	m.cam_mode = 0
	m.action_lock = 0.0
	m.combo_step = 0
	m.missions.clear_waypoint()
	m.missions.set_low_hp_aid(false)
	m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_minimap_markers())
	await process_frame
	var nearest26: Dictionary = m.missions.get_nearest_objective()
	var nearest_pos26: Vector3 = nearest26["pos"]
	var ml_rect26: Rect2 = m.missions.mission_label.get_global_rect()
	var click_nearest_pt: Vector2 = ml_rect26.position + Vector2(ml_rect26.size.x * 0.5, maxf(4.0, ml_rect26.size.y - 6.0))
	var send_ui_left_click := func(global_pt: Vector2) -> void:
		var win_pt: Vector2 = root.get_final_transform() * global_pt
		for is_down in [true, false]:
			var mb := InputEventMouseButton.new()
			mb.button_index = MOUSE_BUTTON_LEFT
			mb.pressed = is_down
			mb.position = win_pt
			mb.global_position = win_pt
			root.push_input(mb)
	# Release any prior simulated mouse buttons held from earlier Minimap/World click tests
	for rel_btn in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		var rel_mb := InputEventMouseButton.new()
		rel_mb.button_index = rel_btn
		rel_mb.pressed = false
		rel_mb.position = root.get_final_transform() * click_nearest_pt
		rel_mb.global_position = rel_mb.position
		root.push_input(rel_mb)
	await process_frame
	send_ui_left_click.call(click_nearest_pt)
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint and absf(m.missions.waypoint_pos.x - clampf(nearest_pos26.x, -bnd, bnd)) < 0.05 and absf(m.missions.waypoint_pos.z - clampf(nearest_pos26.z, -bnd, bnd)) < 0.05, "E2E Left-Click on Nearest tracker line must place Waypoint at nearest objective"): return
	if not Helpers.check(self, m.action_lock == 0.0 and m.combo_step == 0, "E2E Left-Click on MissionCard must consume event and NOT trigger Taijutsu melee"): return
	send_ui_left_click.call(click_nearest_pt)
	await process_frame
	if not Helpers.check(self, not m.missions.has_waypoint and m.action_lock == 0.0 and m.combo_step == 0, "E2E Second Left-Click on Nearest tracker line must toggle-clear Waypoint without triggering melee"): return

	# 34. Sprint 27: Mission Card Hover Highlight & Low-HP Ichiraku Quick-Ping E2E
	m.missions.clear_waypoint()
	m.missions.clear_card_hover()
	m.missions.set_low_hp_aid(false)
	m.pause_menu.set_language("en")
	await process_frame
	m.missions.mission_card.mouse_entered.emit()
	await process_frame
	if not Helpers.check(self, m.missions.card_hovered and m.missions._card_style.border_width_left == 2 and "[LMB: Ping Nearest]" in m.missions.minimap_legend.get_parsed_text(), "E2E mission_card mouse_entered must enable Cyan border and EN ping hint"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[Click: Hẹn Gần]" in m.missions.minimap_legend.get_parsed_text(), "E2E mission_card hover VI must show [Click: Hẹn Gần]"): return
	m.missions.mission_card.mouse_exited.emit()
	await process_frame
	if not Helpers.check(self, not m.missions.card_hovered and m.missions._card_style.border_width_left == 1 and not ("[Click: Hẹn Gần]" in m.missions.minimap_legend.get_parsed_text()), "E2E mission_card mouse_exited must restore border and hide hint"): return

	# Esc pause & KEY_F5 clear card hover
	m.missions.mission_card.mouse_entered.emit()
	await process_frame
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	if not Helpers.check(self, paused and not m.missions.card_hovered, "E2E Esc pause must clear mission_card hover"): return
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	m.missions.mission_card.mouse_entered.emit()
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, not m.missions.card_hovered, "E2E KEY_F5 must clear mission_card hover"): return

	# Low-HP Ichiraku Card Click-to-Ping (lower region & Shift+Click) + upper Nearest click
	m.cam_mode = 0
	m.hp = m.max_hp * 0.35
	m.ramen_cd = 0.0
	m.action_lock = 0.0
	m.combo_step = 0
	m.missions.clear_waypoint()
	m.missions.set_low_hp_aid(true)
	m.pause_menu.set_language("en")
	m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_minimap_markers())
	await process_frame
	var card_r27: Rect2 = m.missions.mission_card.get_global_rect()
	var ml_r27: Rect2 = m.missions.mission_label.get_global_rect()
	var click_ichi_pt: Vector2 = ml_r27.position + Vector2(ml_r27.size.x * 0.5, ml_r27.size.y - 8.0)
	var click_top_pt: Vector2 = card_r27.position + Vector2(card_r27.size.x * 0.5, 24.0)
	var rpos27: Vector3 = m.missions.minimap_ramen_pos
	send_ui_left_click.call(click_ichi_pt)
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint and absf(m.missions.waypoint_pos.x - clampf(rpos27.x, -bnd, bnd)) < 0.05 and absf(m.missions.waypoint_pos.z - clampf(rpos27.z, -bnd, bnd)) < 0.05, "E2E Left-Click on Ichiraku region must place Waypoint at minimap_ramen_pos"): return
	if not Helpers.check(self, m.action_lock == 0.0 and m.combo_step == 0, "E2E Ichiraku card click must consume event without triggering melee"): return
	ml_r27 = m.missions.mission_label.get_global_rect()
	click_ichi_pt = ml_r27.position + Vector2(ml_r27.size.x * 0.5, ml_r27.size.y - 8.0)
	send_ui_left_click.call(click_ichi_pt)
	await process_frame
	if not Helpers.check(self, not m.missions.has_waypoint and m.action_lock == 0.0 and m.combo_step == 0, "E2E Second Left-Click on Ichiraku region must toggle-clear Waypoint"): return

	# Shift+Click anywhere on card when low_hp_aid is active pings Ichiraku
	var win_top27: Vector2 = root.get_final_transform() * click_top_pt
	for is_down in [true, false]:
		var smb := InputEventMouseButton.new()
		smb.button_index = MOUSE_BUTTON_LEFT
		smb.shift_pressed = true
		smb.pressed = is_down
		smb.position = win_top27
		smb.global_position = win_top27
		root.push_input(smb)
	await process_frame
	if not Helpers.check(self, m.missions.has_waypoint and absf(m.missions.waypoint_pos.x - clampf(rpos27.x, -bnd, bnd)) < 0.05 and absf(m.missions.waypoint_pos.z - clampf(rpos27.z, -bnd, bnd)) < 0.05, "E2E Shift+Click on mission_card must ping Ichiraku when low_hp_aid is active"): return
	m.missions.clear_waypoint()
	send_ui_left_click.call(click_top_pt)
	await process_frame
	var near27: Dictionary = m.missions.get_nearest_objective()
	var npos27: Vector3 = near27["pos"]
	if not Helpers.check(self, m.missions.has_waypoint and absf(m.missions.waypoint_pos.x - clampf(npos27.x, -bnd, bnd)) < 0.05 and absf(m.missions.waypoint_pos.z - clampf(npos27.z, -bnd, bnd)) < 0.05, "E2E upper click on mission_card while low_hp_aid active must still ping Nearest objective"): return
	m.missions.clear_waypoint()
	m.missions.set_low_hp_aid(false)

	# 35. Sprint 28: Compass/3D Elevation Clue (▲/▼) & Alt+G Drone Jump-to-Waypoint E2E
	m.cam_mode = 0
	m.missions.clear_waypoint()
	var send_alt_g := func() -> void:
		for is_down in [true, false]:
			var ev := InputEventKey.new()
			ev.keycode = KEY_G
			ev.alt_pressed = true
			ev.pressed = is_down
			root.push_input(ev)
	send_alt_g.call()
	await process_frame
	if not Helpers.check(self, m.cam_mode == 0, "E2E Alt+G without active waypoint must keep cam_mode == 0"): return

	var wp28_target := Vector3(m.char_pos.x + 85.0, m.char_pos.y + 12.0, m.char_pos.z - 40.0)
	for sc28 in m.missions.scrolls:
		var sp28: Vector3 = sc28.get("pos", Vector3.ZERO)
		if sp28.y >= 3.5:
			wp28_target = sp28
			break
	m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
	m.missions.player_y = m.char_pos.y
	m.missions.set_waypoint(wp28_target)
	if m.missions.waypoint_pos.y - m.char_pos.y < 3.5:
		m.missions.waypoint_pos.y = m.char_pos.y + 12.0
		m.missions._update_waypoint_label()
	if not Helpers.check(self, m.missions.waypoint_label.text.ends_with(" ▲"), "E2E elevated 3D waypoint_label must show ▲"): return
	m.pause_menu.set_language("en")
	send_alt_g.call()
	await process_frame
	var exp_wp28: Vector3 = m.missions.waypoint_pos
	var bnd28: float = m.city.get_map_half_bound()
	if not Helpers.check(self, m.cam_mode == 1, "E2E Alt+G with active waypoint must switch to Drone cam_mode == 1"): return
	if not Helpers.check(self, absf(m.drone_target.x - clampf(exp_wp28.x, -bnd28, bnd28)) < 0.05 and absf(m.drone_target.z - clampf(exp_wp28.z, -bnd28, bnd28)) < 0.05 and absf(m.drone_target.y - clampf(exp_wp28.y, m.DRONE_ALT_MIN, m.DRONE_ALT_MAX)) < 0.05, "E2E Alt+G must jump drone_target to clamped waypoint_pos"): return
	if not Helpers.check(self, "Drone jumped" in m.missions.toast_label.text, "E2E Alt+G must show EN TOAST_DRONE_JUMP_WP"): return
	m.missions.clear_waypoint()

	# 36. Sprint 29: Tracker Elevation (▲/▼) & Alt+Left-Click Mission Card Drone Jump E2E
	m.cam_mode = 0
	m.action_lock = 0.0
	m.combo_step = 0
	m.missions.clear_waypoint()
	m.missions.set_low_hp_aid(false)
	m.pause_menu.set_language("en")
	await process_frame
	var card_r29: Rect2 = m.missions.mission_card.get_global_rect()
	var win_pt29: Vector2 = root.get_final_transform() * (card_r29.position + card_r29.size * 0.5)
	var send_alt_card_click := func() -> void:
		for is_down in [true, false]:
			var amb := InputEventMouseButton.new()
			amb.button_index = MOUSE_BUTTON_LEFT
			amb.alt_pressed = true
			amb.pressed = is_down
			amb.position = win_pt29
			amb.global_position = win_pt29
			root.push_input(amb)
	send_alt_card_click.call()
	await process_frame
	if not Helpers.check(self, m.cam_mode == 0 and m.action_lock == 0.0, "E2E Alt+Left-Click on mission_card without waypoint must keep cam_mode == 0 and action_lock == 0"): return

	var wp29_target := Vector3(m.char_pos.x + 70.0, m.char_pos.y + 12.0, m.char_pos.z - 35.0)
	for sc29 in m.missions.scrolls:
		var sp29: Vector3 = sc29.get("pos", Vector3.ZERO)
		if sp29.y >= 3.5:
			wp29_target = sp29
			break
	m.missions.set_waypoint(wp29_target)
	if m.missions.waypoint_pos.y - m.char_pos.y < 3.5:
		m.missions.waypoint_pos.y = m.char_pos.y + 12.0
	m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_minimap_markers())
	m.missions._refresh_tracker()
	if not Helpers.check(self, "• WP ~" in m.missions.mission_label.get_parsed_text() and "m ▲" in m.missions.mission_label.get_parsed_text(), "E2E EN tracker WP line must show ▲ when elevated"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "• Điểm Hẹn ~" in m.missions.mission_label.get_parsed_text() and "m ▲" in m.missions.mission_label.get_parsed_text(), "E2E VI tracker WP line must show ▲ when elevated"): return
	m.pause_menu.set_language("en")

	send_alt_card_click.call()
	await process_frame
	var exp_wp29: Vector3 = m.missions.waypoint_pos
	if not Helpers.check(self, m.cam_mode == 1 and m.missions.has_waypoint and m.action_lock == 0.0 and m.combo_step == 0, "E2E Alt+Left-Click on mission_card with active waypoint must switch to cam_mode == 1 without melee or clearing waypoint"): return
	if not Helpers.check(self, absf(m.drone_target.x - clampf(exp_wp29.x, -bnd28, bnd28)) < 0.05 and absf(m.drone_target.z - clampf(exp_wp29.z, -bnd28, bnd28)) < 0.05 and absf(m.drone_target.y - clampf(exp_wp29.y, m.DRONE_ALT_MIN, m.DRONE_ALT_MAX)) < 0.05, "E2E Alt+Left-Click on mission_card must jump drone_target to clamped waypoint_pos"): return
	m.missions.clear_waypoint()

	# 37. Sprint 30: Minimap Waypoint Elevation (▲/▼) & Right-Click Mission Card Clear WP E2E
	var mc30_e: Control = m.missions.minimap_widget
	m.cam_mode = 0
	m.rmb_held = false
	m.missions.clear_waypoint()
	m.pause_menu.set_language("en")
	m.missions.set_waypoint(wp29_target)
	if m.missions.waypoint_pos.y - m.char_pos.y < 3.5:
		m.missions.waypoint_pos.y = m.char_pos.y + 10.0
		mc30_e.waypoint_pos.y = m.missions.waypoint_pos.y
	m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_minimap_markers())
	if not Helpers.check(self, mc30_e.get_waypoint_minimap_badge() == "▲", "E2E MinimapCanvas waypoint badge must be ▲ when >= 3.5m above player"): return
	var wy30_e: float = mc30_e.waypoint_pos.y
	m.missions.update_missions(0.016, Vector3(m.char_pos.x, wy30_e + 6.0, m.char_pos.z), Vector2(0, -1), m.enemies.get_minimap_markers())
	if not Helpers.check(self, mc30_e.get_waypoint_minimap_badge() == "▼", "E2E MinimapCanvas waypoint badge must be ▼ when <= -3.5m below player"): return
	m.missions.update_missions(0.016, Vector3(m.char_pos.x, wy30_e - 1.5, m.char_pos.z), Vector2(0, -1), m.enemies.get_minimap_markers())
	if not Helpers.check(self, mc30_e.get_waypoint_minimap_badge() == "", "E2E MinimapCanvas waypoint badge must be empty within +-3.5m"): return

	var send_rmb_card_click := func() -> void:
		for is_down in [true, false]:
			var rmb := InputEventMouseButton.new()
			rmb.button_index = MOUSE_BUTTON_RIGHT
			rmb.pressed = is_down
			rmb.position = win_pt29
			rmb.global_position = win_pt29
			root.push_input(rmb)

	send_rmb_card_click.call()
	await process_frame
	if not Helpers.check(self, not m.missions.has_waypoint and mc30_e.get_waypoint_minimap_badge() == "" and not m.rmb_held, "E2E Right-Click mission_card must clear Waypoint without setting rmb_held"): return
	if not Helpers.check(self, "Waypoint cleared" in m.missions.toast_label.text, "E2E EN Right-Click mission_card must show TOAST_WAYPOINT_CLEARED"): return

	m.pause_menu.set_language("vi")
	m.missions.set_waypoint(Vector3(m.char_pos.x + 50.0, m.char_pos.y + 10.0, m.char_pos.z - 40.0))
	send_rmb_card_click.call()
	await process_frame
	if not Helpers.check(self, not m.missions.has_waypoint and not m.rmb_held and "Đã xóa Điểm hẹn" in m.missions.toast_label.text, "E2E VI Right-Click mission_card must clear Waypoint & show VI TOAST_WAYPOINT_CLEARED"): return

	# 26. Sprint 31: Minimap Scroll/Boss ▲/▼ at 210m (hidden at 420m), Middle-Click mission_card zoom toggle & [RMB: Clear] / [P: Xóa] hint
	m.missions.set_minimap_zoom(210.0)
	m.missions.set_waypoint(Vector3(m.char_pos.x + 50.0, m.char_pos.y + 12.0, m.char_pos.z - 40.0))
	if m.missions.waypoint_pos.y - m.char_pos.y < 3.5:
		m.missions.waypoint_pos.y = m.char_pos.y + 12.0
		mc30_e.waypoint_pos.y = m.missions.waypoint_pos.y
	m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_minimap_markers())
	if not Helpers.check(self, mc30_e.get_marker_elev_badge(m.char_pos.y + 12.0, true) == "▲" and mc30_e.get_marker_elev_badge(m.char_pos.y - 6.0, true) == "▼", "E2E MinimapCanvas Scroll/Boss must show ▲/▼ at 210m"): return
	m.pause_menu.set_language("en")
	m.missions.set_card_hovered(true)
	if not Helpers.check(self, "[RMB: Clear]" in m.missions.minimap_legend.get_parsed_text(), "E2E EN hovered mission_card with WP must show [RMB: Clear]"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[P: Xóa]" in m.missions.minimap_legend.get_parsed_text(), "E2E VI hovered mission_card with WP must show [P: Xóa]"): return
	m.action_lock = 0.0
	for is_down in [true, false]:
		var mmb := InputEventMouseButton.new()
		mmb.button_index = MOUSE_BUTTON_MIDDLE
		mmb.pressed = is_down
		mmb.position = win_pt29
		mmb.global_position = win_pt29
		root.push_input(mmb)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.missions.get_minimap_radius(), 420.0) and is_equal_approx(m.action_lock, 0.0), "E2E Middle-Click mission_card must toggle Minimap zoom 210 -> 420 without action_lock"): return
	if not Helpers.check(self, mc30_e.get_marker_elev_badge(m.char_pos.y + 12.0, true) == "" and mc30_e.get_waypoint_minimap_badge() == "▲", "E2E 420m zoom must hide Scroll/Boss elev badge while keeping Cyan Waypoint ▲"): return
	for is_down in [true, false]:
		var mmb2 := InputEventMouseButton.new()
		mmb2.button_index = MOUSE_BUTTON_MIDDLE
		mmb2.pressed = is_down
		mmb2.position = win_pt29
		mmb2.global_position = win_pt29
		root.push_input(mmb2)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.missions.get_minimap_radius(), 210.0) and is_equal_approx(m.action_lock, 0.0), "E2E Second Middle-Click mission_card must toggle Minimap zoom 420 -> 210"): return
	m.missions.clear_card_hover()
	m.missions.clear_waypoint()

	# 27. Sprint 32: Landmark ▲/▼ Elevation at 210m, MinimapCanvas MMB Zoom Toggle & [RMB] WP · [MMB] Zoom micro-hint
	m.missions.set_minimap_zoom(210.0)
	if not m.missions.landmark_goals.is_empty():
		var lm32_e: Dictionary = m.missions.landmark_goals[0]
		var lm32_sy: float = (lm32_e["pos"] as Vector3).y
		var lm32_sdone: bool = bool(lm32_e["done"])
		lm32_e["pos"].y = m.char_pos.y + 12.0
		lm32_e["done"] = false
		m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_minimap_markers())
		if not Helpers.check(self, mc30_e.get_marker_elev_badge(lm32_e["pos"].y, true) == "▲", "E2E rooftop Landmark (done=false) must show ▲ at 210m"): return
		m.missions.set_minimap_zoom(420.0)
		if not Helpers.check(self, mc30_e.get_marker_elev_badge(lm32_e["pos"].y, true) == "", "E2E rooftop Landmark elev badge must hide at 420m"): return
		m.missions.set_minimap_zoom(210.0)
		lm32_e["done"] = true
		var lm32_e_badge: String = "" if bool(lm32_e["done"]) else mc30_e.get_marker_elev_badge(lm32_e["pos"].y, true)
		if not Helpers.check(self, lm32_e_badge == "", "E2E completed Landmark (done=true) must hide radar elev badge"): return
		lm32_e["pos"].y = lm32_sy
		lm32_e["done"] = lm32_sdone

	var wp32_e := Vector3(m.char_pos.x + 40.0, m.char_pos.y + 4.0, m.char_pos.z - 30.0)
	m.missions.set_waypoint(wp32_e)
	var wp32_e_pos: Vector3 = m.missions.waypoint_pos
	m.action_lock = 0.0
	var mc32_win_pt: Vector2 = root.get_final_transform() * (mc30_e.get_global_rect().position + mc30_e.size * 0.5)
	for is_down in [true, false]:
		var mmb32_e := InputEventMouseButton.new()
		mmb32_e.button_index = MOUSE_BUTTON_MIDDLE
		mmb32_e.pressed = is_down
		mmb32_e.position = mc32_win_pt
		mmb32_e.global_position = mc32_win_pt
		root.push_input(mmb32_e)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.missions.get_minimap_radius(), 420.0) and m.missions.has_waypoint and m.missions.waypoint_pos.is_equal_approx(wp32_e_pos) and is_equal_approx(m.action_lock, 0.0), "E2E MinimapCanvas MMB must toggle 210 -> 420 without touching Waypoint or action_lock"): return
	for is_down in [true, false]:
		var mmb32_e2 := InputEventMouseButton.new()
		mmb32_e2.button_index = MOUSE_BUTTON_MIDDLE
		mmb32_e2.pressed = is_down
		mmb32_e2.position = mc32_win_pt
		mmb32_e2.global_position = mc32_win_pt
		root.push_input(mmb32_e2)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.missions.get_minimap_radius(), 210.0) and m.missions.has_waypoint and m.missions.waypoint_pos.is_equal_approx(wp32_e_pos), "E2E Second MinimapCanvas MMB must toggle 420 -> 210"): return
	m.pause_menu.set_language("en")
	send_minimap_motion.call(mc30_e.size * 0.5)
	await process_frame
	var h32_en: Dictionary = mc30_e.get_hover_hint_info()
	if not Helpers.check(self, bool(h32_en["active"]) and str(h32_en["text"]) == "[RMB] WP · [MMB] Zoom", "E2E MinimapCanvas hover EN must show [RMB] WP · [MMB] Zoom"): return
	m.pause_menu.set_language("vi")
	var h32_vi: Dictionary = mc30_e.get_hover_hint_info()
	if not Helpers.check(self, bool(h32_vi["active"]) and str(h32_vi["text"]) == "[P] Hẹn · [G] Zoom", "E2E MinimapCanvas hover VI must show [P] Hẹn · [G] Zoom"): return
	mc30_e.mouse_exited.emit()
	m.missions.clear_waypoint()

	# 28. Sprint 33: MinimapCanvas ZOOM_BADGE_RECT Hover & LMB Zoom Toggle (Trackpad UX)
	m.missions.set_minimap_zoom(210.0)
	var badge_local33: Vector2 = mc30_e.ZOOM_BADGE_RECT.get_center()
	send_minimap_motion.call(badge_local33)
	await process_frame
	if not Helpers.check(self, mc30_e.zoom_badge_hovered and not mc30_e.is_hover_visible(), "E2E Hovering inside ZOOM_BADGE_RECT must enable zoom_badge_hovered and hide crosshair"): return
	send_minimap_motion.call(mc30_e.size * 0.5)
	await process_frame
	if not Helpers.check(self, not mc30_e.zoom_badge_hovered and mc30_e.is_hover_visible(), "E2E Leaving ZOOM_BADGE_RECT must clear zoom_badge_hovered"): return
	m.action_lock = 0.0
	var badge_win33: Vector2 = root.get_final_transform() * (mc30_e.get_global_rect().position + badge_local33)
	for is_down in [true, false]:
		var lmb33_in := InputEventMouseButton.new()
		lmb33_in.button_index = MOUSE_BUTTON_LEFT
		lmb33_in.pressed = is_down
		lmb33_in.position = badge_win33
		lmb33_in.global_position = badge_win33
		root.push_input(lmb33_in)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.missions.get_minimap_radius(), 420.0) and is_equal_approx(m.action_lock, 0.0), "E2E LMB inside ZOOM_BADGE_RECT must toggle 210 -> 420 without triggering attack (action_lock == 0.0)"): return
	for is_down in [true, false]:
		var lmb33_in2 := InputEventMouseButton.new()
		lmb33_in2.button_index = MOUSE_BUTTON_LEFT
		lmb33_in2.pressed = is_down
		lmb33_in2.position = badge_win33
		lmb33_in2.global_position = badge_win33
		root.push_input(lmb33_in2)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.missions.get_minimap_radius(), 210.0) and is_equal_approx(m.action_lock, 0.0), "E2E Second LMB inside ZOOM_BADGE_RECT must toggle 420 -> 210"): return
	var outside_win33: Vector2 = root.get_final_transform() * (mc30_e.get_global_rect().position + mc30_e.size * 0.5)
	for is_down in [true, false]:
		var lmb33_out := InputEventMouseButton.new()
		lmb33_out.button_index = MOUSE_BUTTON_LEFT
		lmb33_out.pressed = is_down
		lmb33_out.position = outside_win33
		lmb33_out.global_position = outside_win33
		root.push_input(lmb33_out)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.missions.get_minimap_radius(), 210.0), "E2E LMB outside ZOOM_BADGE_RECT must not toggle minimap zoom"): return
	m.action_lock = 0.0
	mc30_e.clear_hover()

	# 29. Sprint 34: MinimapCanvas Mouse Wheel Zoom (No 3D Camera Bleed) & Zoom Badge Hover Micro-Hint E2E
	m.cam_mode = 0
	m.cam_zoom = 0.84
	m.cam_dist_smooth = 24.0 * m.cam_zoom
	m.drone_dist = 76.8
	m.missions.set_minimap_zoom(210.0, false)
	var cam_zoom_before34: float = m.cam_zoom
	var cam_dist_before34: float = m.cam_dist_smooth
	var drone_dist_before34: float = m.drone_dist
	var mc34_win_pt: Vector2 = root.get_final_transform() * (mc30_e.get_global_rect().position + mc30_e.size * 0.5)
	var send_minimap_wheel := func(btn: MouseButton) -> void:
		for is_down in [true, false]:
			var wb := InputEventMouseButton.new()
			wb.button_index = btn
			wb.pressed = is_down
			wb.position = mc34_win_pt
			wb.global_position = mc34_win_pt
			root.push_input(wb)
	send_minimap_wheel.call(MOUSE_BUTTON_WHEEL_DOWN)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.missions.get_minimap_radius(), 420.0) and is_equal_approx(m.cam_zoom, cam_zoom_before34) and is_equal_approx(m.cam_dist_smooth, cam_dist_before34) and is_equal_approx(m.drone_dist, drone_dist_before34), "E2E WHEEL_DOWN on MinimapCanvas must zoom minimap to 420m without changing cam_dist/drone_dist"): return
	send_minimap_wheel.call(MOUSE_BUTTON_WHEEL_UP)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.missions.get_minimap_radius(), 210.0) and is_equal_approx(m.cam_zoom, cam_zoom_before34) and is_equal_approx(m.cam_dist_smooth, cam_dist_before34) and is_equal_approx(m.drone_dist, drone_dist_before34), "E2E WHEEL_UP on MinimapCanvas must zoom minimap to 210m without changing cam_dist/drone_dist"): return
	# Also verify Drone Mode (cam_mode == 1) does not leak wheel zoom to drone_dist
	m.cam_mode = 1
	send_minimap_wheel.call(MOUSE_BUTTON_WHEEL_DOWN)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.missions.get_minimap_radius(), 420.0) and is_equal_approx(m.drone_dist, drone_dist_before34), "E2E Drone Mode WHEEL_DOWN on MinimapCanvas must not change drone_dist"): return
	m.cam_mode = 0
	m.missions.set_minimap_zoom(210.0, false)
	# Zoom badge hover micro-hint VI/EN + mouse_exited / F5 clear
	m.pause_menu.set_language("en")
	send_minimap_motion.call(badge_local33)
	await process_frame
	var zb34_en: Dictionary = mc30_e.get_zoom_badge_hint_info()
	if not Helpers.check(self, mc30_e.zoom_badge_hovered and bool(zb34_en["active"]) and str(zb34_en["text"]) == "[LMB/Wheel] 210↔420", "E2E Zoom badge hover EN must show micro-hint"): return
	m.pause_menu.set_language("vi")
	var zb34_vi: Dictionary = mc30_e.get_zoom_badge_hint_info()
	if not Helpers.check(self, bool(zb34_vi["active"]) and str(zb34_vi["text"]) == "[Click/Cuộn] 210↔420", "E2E Zoom badge hover VI must show micro-hint"): return
	mc30_e.mouse_exited.emit()
	await process_frame
	if not Helpers.check(self, not mc30_e.zoom_badge_hovered and not bool(mc30_e.get_zoom_badge_hint_info()["active"]), "E2E mouse_exited must hide zoom badge micro-hint"): return
	send_minimap_motion.call(badge_local33)
	await process_frame
	if not Helpers.check(self, bool(mc30_e.get_zoom_badge_hint_info()["active"]), "E2E re-hovering ZOOM_BADGE_RECT must restore micro-hint"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, not mc30_e.zoom_badge_hovered and not bool(mc30_e.get_zoom_badge_hint_info()["active"]), "E2E KEY_F5 must clear zoom badge micro-hint"): return

	# 30. Sprint 35: Minimap Legend Focus Filter [V] / LMB Click + F5 Reset + VI/EN E2E
	m.cam_mode = 0
	m.action_lock = 0.0
	m.missions.reset_radar_filter()
	m.pause_menu.set_language("en")
	send_key_state.call(KEY_V, true)
	await process_frame
	if not Helpers.check(self, m.missions.get_radar_filter() == "scroll" and "[V] Focus: Scrolls" in m.missions.minimap_legend.get_parsed_text() and m.missions.toast_label.text == "Radar Focus: Scrolls", "E2E KEY_V #1 must select 'scroll'"): return
	var legend_pt35: Vector2 = m.missions.minimap_legend.get_global_rect().position + Vector2(24.0, 12.0)
	send_ui_left_click.call(m.missions.minimap_legend.get_global_rect().position + Vector2(24.0, 12.0))
	await process_frame
	if not Helpers.check(self, m.missions.get_radar_filter() == "boss" and is_equal_approx(m.action_lock, 0.0) and is_equal_approx(mc30_e.get_marker_alpha("boss"), 1.0) and is_equal_approx(mc30_e.get_marker_alpha("scroll"), 0.28), "E2E LMB on minimap_legend must cycle to 'boss' without melee action_lock"): return
	send_ui_left_click.call(m.missions.minimap_legend.get_global_rect().position + Vector2(24.0, 12.0))
	await process_frame
	if not Helpers.check(self, m.missions.get_radar_filter() == "ramen" and is_equal_approx(m.action_lock, 0.0) and "[V] Focus: Ichiraku" in m.missions.minimap_legend.get_parsed_text(), "E2E LMB on minimap_legend must cycle to 'ramen'"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "[V] Lọc: Ichiraku" in m.missions.minimap_legend.get_parsed_text(), "E2E VI minimap_legend must show [V] Lọc: Ichiraku"): return
	send_key_state.call(KEY_V, true)
	await process_frame
	if not Helpers.check(self, m.missions.get_radar_filter() == "all" and "[V] Lọc: Tất cả" in m.missions.minimap_legend.get_parsed_text() and m.missions.toast_label.text == "Lọc Radar: Tất cả", "E2E KEY_V must wrap back to 'all'"): return
	send_key_state.call(KEY_V, true)
	await process_frame
	if not Helpers.check(self, m.missions.get_radar_filter() == "scroll", "E2E KEY_V must select 'scroll' before F5 reset"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.missions.get_radar_filter() == "all", "E2E KEY_F5 must reset radar filter to 'all'"): return

	# 31. Sprint 36: 1-Click Radar Reset (Shift+V / RMB on minimap_legend) & Filter-Aware Nearest Routing E2E
	m.cam_mode = 0
	m.rmb_held = false
	m.pause_menu.set_language("en")
	m.missions.set_radar_filter("scroll", false)
	m.missions.toast_label.text = ""
	var ev_shift_v := InputEventKey.new()
	ev_shift_v.keycode = KEY_V
	ev_shift_v.shift_pressed = true
	ev_shift_v.pressed = true
	root.push_input(ev_shift_v)
	await process_frame
	if not Helpers.check(self, m.missions.get_radar_filter() == "all" and m.missions.toast_label.text == "Radar Focus: All", "E2E Shift+V must reset radar filter to 'all' with toast"): return

	m.missions.set_radar_filter("boss", true)
	var boss_e2e: Dictionary = m.missions.get_nearest_objective()
	if not Helpers.check(self, not boss_e2e.is_empty() and bool(boss_e2e.get("is_boss", false)) and "Nearest: " in m.missions.mission_label.get_parsed_text() and str(boss_e2e.get("label", "")) in m.missions.mission_label.get_parsed_text(), "E2E 'boss' filter must route Nearest tracker line to alive Boss"): return
	m.missions.clear_waypoint()
	if not Helpers.check(self, m.missions.ping_nearest_objective() and m.missions.has_waypoint and m.missions.waypoint_pos.distance_to(boss_e2e["pos"] as Vector3) < 0.1, "E2E ping_nearest_objective() under 'boss' filter must place Waypoint on Boss"): return
	m.missions.clear_waypoint()

	m.missions.set_radar_filter("ramen", true)
	await process_frame
	var ramen_e2e: Dictionary = m.missions.get_nearest_objective()
	if not Helpers.check(self, str(ramen_e2e.get("label", "")) == "Ichiraku Ramen" and "Ichiraku Ramen" in m.missions.mission_label.get_parsed_text(), "E2E 'ramen' filter must route Nearest tracker line to Ichiraku Ramen"): return

	# RMB on minimap_legend resets filter to 'all' without triggering rmb_held
	var legend_rmb_pt: Vector2 = root.get_final_transform() * m.missions.minimap_legend.get_global_rect().get_center()
	for is_down in [true, false]:
		var rmb36 := InputEventMouseButton.new()
		rmb36.button_index = MOUSE_BUTTON_RIGHT
		rmb36.pressed = is_down
		rmb36.position = legend_rmb_pt
		rmb36.global_position = legend_rmb_pt
		root.push_input(rmb36)
	await process_frame
	if not Helpers.check(self, m.missions.get_radar_filter() == "all" and not m.rmb_held and m.missions.toast_label.text == "Radar Focus: All", "E2E RMB on minimap_legend must reset filter to 'all' without setting rmb_held"): return

	# 32. Sprint 37: Auto-Reset Completed Filter & Legend Hover [RMB: Reset] E2E
	m.pause_menu.set_language("en")
	m.missions.reset_radar_filter()
	m.missions.minimap_legend.mouse_entered.emit()
	await process_frame
	if not Helpers.check(self, m.missions.legend_hovered and not ("[RMB: Reset]" in m.missions.minimap_legend.get_parsed_text()), "E2E hover on minimap_legend under 'all' must not show [RMB: Reset]"): return
	m.missions.set_radar_filter("boss", false)
	await process_frame
	if not Helpers.check(self, "[RMB: Reset]" in m.missions.minimap_legend.get_parsed_text(), "E2E hover on minimap_legend under 'boss' EN must show [RMB: Reset]"): return
	m.pause_menu.set_language("vi")
	await process_frame
	if not Helpers.check(self, "[P: Đặt lại]" in m.missions.minimap_legend.get_parsed_text(), "E2E hover on minimap_legend under 'boss' VI must show [P: Đặt lại]"): return
	m.missions.minimap_legend.mouse_exited.emit()
	await process_frame
	if not Helpers.check(self, not m.missions.legend_hovered and not ("[P: Đặt lại]" in m.missions.minimap_legend.get_parsed_text()), "E2E mouse_exited on minimap_legend must hide [P: Đặt lại]"): return

	# Hover again then KEY_F5 clears legend_hovered & filter
	m.missions.minimap_legend.mouse_entered.emit()
	await process_frame
	if not Helpers.check(self, m.missions.legend_hovered, "E2E re-hover on minimap_legend must set legend_hovered"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, not m.missions.legend_hovered and m.missions.get_radar_filter() == "all" and not ("[P: Đặt lại]" in m.missions.minimap_legend.get_parsed_text()), "E2E KEY_F5 must clear legend_hovered and reset filter"): return

	# E2E Auto-reset on last Scroll & last Boss
	m.pause_menu.set_language("en")
	if m.missions.scrolls.size() > 0:
		var last_i37: int = m.missions.scrolls.size() - 1
		for s_i in m.missions.scrolls.size():
			m.missions.scrolls[s_i]["done"] = (s_i != last_i37)
		m.missions.scrolls_done = last_i37
		m.missions.set_radar_filter("scroll", false)
		m.missions.toast_label.text = ""
		m.missions.update_missions(0.016, m.missions.scrolls[last_i37]["pos"] as Vector3, Vector2(0, -1), [])
		if not Helpers.check(self, m.missions.get_radar_filter() == "all" and m.missions.toast_label.text == "Radar Focus: All", "E2E collecting last scroll under 'scroll' filter must auto-reset to 'all'"): return

	for e_b37 in m.enemies.enemies:
		if bool(e_b37.get("is_boss", false)):
			e_b37["dead"] = true
	m.missions.set_radar_filter("boss", false)
	m.missions.toast_label.text = ""
	m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_minimap_markers())
	if not Helpers.check(self, m.missions.get_radar_filter() == "all" and m.missions.toast_label.text == "Radar Focus: All", "E2E defeating last boss under 'boss' filter must auto-reset to 'all'"): return

	m.pause_menu.set_language("vi")
	m._save_records()
	send_key_state.call(KEY_F5, true)
	await process_frame

	# 33. Sprint 38: 10-Hit Combo Milestone, Wave-Start Filter Reset & Legend Hover Tint E2E
	m.pause_menu.set_language("en")
	m.combo_hits = 8; m.max_combo = 8; m.ck = 40.0; m.score = 50; m.best_score = 50
	m.missions.toast_label.text = ""
	m.enemies.enemy_damaged.emit(m.char_pos + Vector3(0.0, 1.0, -1.0), 20.0, false)
	if not Helpers.check(self, m.combo_hits == 9 and is_equal_approx(m.ck, 40.0) and m.missions.toast_label.text == "", "E2E Combo x9 must not trigger milestone"): return
	var pre_s38: int = m.score
	m.enemies.enemy_damaged.emit(m.char_pos + Vector3(0.0, 1.0, -1.0), 20.0, false)
	var exp_h38: int = int(roundf(float(20 * mini(5, 1 + int(10 / 4))) * m._wave_score_mult()))
	if not Helpers.check(self, m.combo_hits == 10 and is_equal_approx(m.ck, 48.0) and m.score == pre_s38 + exp_h38 + 120 and m.missions.toast_label.text == "COMBO x10! (+8 CK / +120 pts)", "E2E Combo x10 via enemy_damaged must grant +8 CK, +120 pts, and EN toast"): return
	m.missions.toast_label.text = ""
	m.enemies.enemy_damaged.emit(m.char_pos + Vector3(0.0, 1.0, -1.0), 20.0, false)
	if not Helpers.check(self, m.combo_hits == 11 and is_equal_approx(m.ck, 48.0) and m.missions.toast_label.text == "", "E2E Combo x11 must not trigger milestone"): return
	m.pause_menu.set_language("vi")
	m.combo_hits = 19; m.ck = 60.0
	m.enemies.enemy_damaged.emit(m.char_pos + Vector3(0.0, 1.0, -1.0), 20.0, true)
	if not Helpers.check(self, m.combo_hits == 20 and is_equal_approx(m.ck, 68.0) and m.missions.toast_label.text == "LIÊN HOÀN x20! (+8 CK / +120 điểm)", "E2E Combo x20 VI must grant +8 CK and VI toast"): return

	m.missions.set_radar_filter("boss", false)
	m._start_wave(2)
	if not Helpers.check(self, m.missions.get_radar_filter() == "all", "E2E _start_wave(2) must reset radar_filter to 'all'"): return

	m.missions.minimap_legend.mouse_entered.emit()
	await process_frame
	if not Helpers.check(self, m.missions.minimap_legend.modulate.is_equal_approx(Color(1.18, 1.18, 1.18)), "E2E mouse_entered on minimap_legend must brighten modulate"): return
	m.missions.minimap_legend.mouse_exited.emit()
	await process_frame
	if not Helpers.check(self, m.missions.minimap_legend.modulate.is_equal_approx(Color.WHITE), "E2E mouse_exited on minimap_legend must restore Color.WHITE"): return
	m.missions.minimap_legend.mouse_entered.emit()
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.combo_hits == 0 and m.missions.minimap_legend.modulate.is_equal_approx(Color.WHITE), "E2E KEY_F5 must reset combo_hits=0 and restore minimap_legend Color.WHITE"): return

	# 34. Sprint 39: Combo Decay Countdown Bar & Urgent Pulse E2E
	m.enemies.enemy_damaged.emit(m.char_pos + Vector3(0.0, 1.0, -1.0), 18.0, false)
	await process_frame
	if not Helpers.check(self, m.combo_hits == 1 and not m.rpg_hud.combo_bar.visible, "E2E combo == 1 must keep combo_bar hidden"): return
	m.enemies.enemy_damaged.emit(m.char_pos + Vector3(0.0, 1.0, -1.0), 18.0, false)
	await process_frame
	var s39_norm_c: Color = (m.rpg_hud.combo_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color
	if not Helpers.check(self, m.combo_hits == 2 and m.rpg_hud.combo_bar.visible and m.rpg_hud.combo_bar.value > 50.0, "E2E combo == 2 must show combo_bar"): return
	m.combo_decay_t = 0.85
	await process_frame
	var s39_urg_c: Color = (m.rpg_hud.combo_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color
	if not Helpers.check(self, m.rpg_hud.combo_bar.visible and not s39_urg_c.is_equal_approx(s39_norm_c), "E2E combo_decay_t < 1.2s must switch combo_bar to urgent color"): return
	m.hitstop_t = 0.0
	m.combo_decay_t = 0.01
	m._process(0.05)
	await process_frame
	if not Helpers.check(self, m.combo_hits == 0 and not m.rpg_hud.combo_bar.visible, "E2E expired combo_decay_t must reset combo_hits=0 and hide combo_bar"): return
	m.enemies.enemy_damaged.emit(m.char_pos + Vector3(0.0, 1.0, -1.0), 18.0, false)
	m.enemies.enemy_damaged.emit(m.char_pos + Vector3(0.0, 1.0, -1.0), 18.0, false)
	await process_frame
	if not Helpers.check(self, m.rpg_hud.combo_bar.visible, "E2E combo_bar must be visible before F5 reset"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.combo_hits == 0 and not m.rpg_hud.combo_bar.visible, "E2E KEY_F5 must hide combo_bar"): return

	# 35. Sprint 40: Combat Shake & Hit-Stop Accessibility Toggle E2E
	m.pause_menu.toggle_open(true)
	m.pause_menu.set_language("en")
	if not Helpers.check(self, m.combat_shake and m.pause_menu.shake_btn.text == "Shake/FX: ON", "E2E Sprint 40 initial shake_btn EN ON mismatch"): return
	m.pause_menu.shake_btn.pressed.emit()
	if not Helpers.check(self, not m.combat_shake and m.pause_menu.shake_btn.text == "Shake/FX: OFF", "E2E Sprint 40 shake_btn OFF EN mismatch"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, m.pause_menu.shake_btn.text == "Rung/Khựng: TẮT", "E2E Sprint 40 shake_btn OFF VI live sync mismatch"): return
	m.pause_menu.toggle_open(false)
	# With combat_shake == false: Hit / Parry / Rasengan / Chidori keep cam_shake == 0.0 & hitstop_t == 0.0
	m.cam_shake = 0.0; m.hitstop_t = 0.0
	m.enemies.enemy_damaged.emit(m.char_pos + Vector3(0.0, 1.0, -1.0), 22.0, true)
	m.is_blocking = true; m.parry_window_t = 0.26; m.invuln_t = 0.0
	m.enemies.player_hit.emit(20.0, Vector2(0.0, 1.0))
	m.is_blocking = false; m.parry_window_t = 0.0; m.invuln_t = 0.0
	m.skill_cds["rasengan"] = 0.0; m.skill_cds["chidori"] = 0.0; m.ck = 100.0; m.lv = 2
	m._do_rasengan()
	m.rasengan_state = 0; m.action_lock = 0.0
	m._do_chidori()
	m.action_lock = 0.0
	if not Helpers.check(self, m.cam_shake == 0.0 and m.hitstop_t == 0.0, "E2E Sprint 40 combat_shake=false must keep cam_shake==0 and hitstop_t==0 across Hit/Parry/Rasengan/Chidori"): return
	# Re-enable combat_shake -> Hit/Chidori triggers cam_shake > 0.0 & hitstop_t > 0.0
	m.pause_menu.shake_btn.pressed.emit()
	m.enemies.enemy_damaged.emit(m.char_pos + Vector3(0.0, 1.0, -1.0), 25.0, true)
	if not Helpers.check(self, m.combat_shake and m.cam_shake > 0.0 and m.hitstop_t > 0.0, "E2E Sprint 40 combat_shake=true must trigger cam_shake>0 and hitstop_t>0"): return
	m.pause_menu.shake_btn.pressed.emit()
	if not Helpers.check(self, not m.combat_shake and m.cam_shake == 0.0 and m.hitstop_t == 0.0, "E2E Sprint 40 disabling combat_shake must immediately zero cam_shake and hitstop_t"): return
	m.pause_menu.shake_btn.pressed.emit()
	m.pause_menu.set_language("vi")
	m._save_records()
	send_key_state.call(KEY_F5, true)
	await process_frame

	# 36. Sprint 41: Floating Damage Numbers Toggle E2E
	m.pause_menu.toggle_open(true)
	m.pause_menu.set_language("en")
	if not Helpers.check(self, m.show_dmg_nums and m.pause_menu.dmg_btn.text == "Dmg Popups: ON", "E2E Sprint 41 initial dmg_btn EN ON mismatch"): return
	m.pause_menu.dmg_btn.pressed.emit()
	if not Helpers.check(self, not m.show_dmg_nums and m.pause_menu.dmg_btn.text == "Dmg Popups: OFF", "E2E Sprint 41 dmg_btn OFF EN mismatch"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, m.pause_menu.dmg_btn.text == "Số ST: TẮT", "E2E Sprint 41 dmg_btn OFF VI live sync mismatch"): return
	m.pause_menu.toggle_open(false)
	var s41_fx_before: int = m.vfx.fx_items.size()
	m.vfx.spawn_damage_num(m.char_pos + Vector3(0.0, 1.0, -1.0), "88", Color.YELLOW)
	if not Helpers.check(self, m.vfx.fx_items.size() == s41_fx_before, "E2E Sprint 41 show_dmg_nums=false must not spawn damage label"): return
	m.pause_menu.dmg_btn.pressed.emit()
	if not Helpers.check(self, m.show_dmg_nums and m.vfx.damage_numbers_enabled, "E2E Sprint 41 dmg_btn should re-enable show_dmg_nums"): return
	m.vfx.spawn_damage_num(m.char_pos + Vector3(0.0, 1.0, -1.0), "88", Color.YELLOW)
	if not Helpers.check(self, m.vfx.fx_items.size() == s41_fx_before + 1, "E2E Sprint 41 show_dmg_nums=true must spawn damage label"): return
	m.pause_menu.set_language("vi")
	m._save_records()
	send_key_state.call(KEY_F5, true)
	await process_frame

	# 37. Sprint 42: FPS/Perf Telemetry Toggle E2E
	m.pause_menu.toggle_open(true)
	m.pause_menu.set_language("en")
	if not Helpers.check(self, not m.show_fps and not m.rpg_hud.fps_visible and not m.fps_label.visible and m.pause_menu.fps_btn.text == "Show FPS: OFF", "E2E Sprint 95 initial fps_btn EN OFF mismatch"): return
	m.pause_menu.fps_btn.pressed.emit()
	if not Helpers.check(self, m.show_fps and m.rpg_hud.fps_visible and m.pause_menu.fps_btn.text == "Show FPS: ON", "E2E Sprint 95 fps_btn ON EN mismatch"): return
	if not Helpers.check(self, not m.missions.minimap_widget.visible, "E2E Sprint 95 menu open hides gameplay HUD"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, m.pause_menu.fps_btn.text == "Hiện FPS: BẬT", "E2E Sprint 95 fps_btn ON VI live sync mismatch"): return
	m.pause_menu.toggle_open(false)
	if not Helpers.check(self, m.missions.minimap_widget.visible, "E2E Sprint 95 menu close restores gameplay HUD"): return
	if not Helpers.check(self, m.show_fps and m.rpg_hud.fps_visible and m.fps_label.visible and m.fps_label.get_parent().visible, "E2E Sprint 95 fps HUD visible after menu close"): return
	m.pause_menu.set_language("vi")
	m._save_records()
	send_key_state.call(KEY_F5, true)
	await process_frame

	# 38. Sprint 43: Clean HUD / Photo Mode Toggle [H] E2E
	m.pause_menu.set_language("en")
	m.missions.card_hovered = true
	send_key_state.call(KEY_H, true)
	await process_frame
	if not Helpers.check(self, not m.hud_visible and not m.rpg_hud.visible and not m.missions.mission_card.visible and not m.missions.compass_widget.visible and not m.missions.card_hovered and m.missions.toast_label.visible and m.missions.toast_label.text == "HUD hidden (Press H to show)", "E2E Sprint 43 1st KEY_H must hide HUD, clear hover, and show EN toast"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.rpg_hud.visible and m.missions.mission_card.visible and m.missions.compass_widget.visible and m.missions.toast_label.text == "HUD shown", "E2E Sprint 43 2nd KEY_H must restore HUD and show EN toast"): return
	m.pause_menu.set_language("vi")
	send_key_state.call(KEY_H, true)
	await process_frame
	if not Helpers.check(self, not m.hud_visible and m.missions.toast_label.text == "Đã ẩn HUD (Nhấn H để hiện)", "E2E Sprint 43 VI KEY_H toast mismatch"): return
	# While HUD hidden, Esc still opens/closes PauseMenu
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	if not Helpers.check(self, m.pause_menu.is_open and paused, "E2E Sprint 43 KEY_ESCAPE must still open PauseMenu while HUD hidden"): return
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	if not Helpers.check(self, not m.pause_menu.is_open and not paused, "E2E Sprint 43 2nd KEY_ESCAPE must close PauseMenu"): return
	# While HUD hidden, KEY_F5 restores HUD visibility
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.rpg_hud.visible and m.missions.mission_card.visible and m.missions.compass_widget.visible, "E2E Sprint 43 KEY_F5 must restore hud_visible=true"): return

	# 39. Sprint 44: In-Game Screenshot [F12] E2E (Play, Drone, and HUD hidden)
	m.pause_menu.set_language("en")
	m.missions.toast_label.text = ""
	send_key_state.call(KEY_F12, true)
	await process_frame
	var en_toast: String = m.missions.toast_label.text
	if not Helpers.check(self, m.missions.toast_label.visible and en_toast.begins_with("Saved screenshot: hokage_") and en_toast.ends_with(".png"), "E2E Sprint 44 EN KEY_F12 toast mismatch: " + en_toast): return
	var en_shot_file: String = en_toast.replace("Saved screenshot: ", "")
	var en_shot_path: String = "user://screenshots/" + en_shot_file
	if FileAccess.file_exists(en_shot_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(en_shot_path))

	m.pause_menu.set_language("vi")
	m.cam_mode = 1
	m.set_hud_visible(false)
	m.missions.toast_label.text = ""
	send_key_state.call(KEY_F12, true)
	await process_frame
	var vi_toast: String = m.missions.toast_label.text
	if not Helpers.check(self, m.missions.toast_label.visible and vi_toast.begins_with("Đã lưu ảnh: hokage_") and vi_toast.ends_with(".png"), "E2E Sprint 44 VI KEY_F12 (Drone + HUD hidden) toast mismatch: " + vi_toast): return
	var vi_shot_file: String = vi_toast.replace("Đã lưu ảnh: ", "")
	var vi_shot_path: String = "user://screenshots/" + vi_shot_file
	if FileAccess.file_exists(vi_shot_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(vi_shot_path))
	m.cam_mode = 0
	m.set_hud_visible(true)

	# 40. Sprint 45: Photo Mode Shutter Flash & Close-Up Framing (3.5m) E2E
	m.missions.reset_shutter_flash()
	m.cam_mode = 0
	m.cam_zoom = 0.5
	m.set_hud_visible(true)
	var send_wheel_s45 := func(btn: MouseButton) -> void:
		var wb := InputEventMouseButton.new()
		wb.button_index = btn
		wb.pressed = true
		root.push_input(wb)
	for _i in 4:
		send_wheel_s45.call(MOUSE_BUTTON_WHEEL_UP)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.cam_zoom, m.PLAY_ZOOM_MIN), "E2E Sprint 45 wheel up with HUD visible must clamp at PLAY_ZOOM_MIN"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	if not Helpers.check(self, not m.hud_visible, "E2E Sprint 45 KEY_H must enter Photo Mode (hud_visible=false)"): return
	for _i in 6:
		send_wheel_s45.call(MOUSE_BUTTON_WHEEL_UP)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.cam_zoom, m.PHOTO_ZOOM_MIN) and is_equal_approx(24.0 * m.cam_zoom, 3.5), "E2E Sprint 45 Photo Mode wheel up must zoom to 3.5m (PHOTO_ZOOM_MIN)"): return
	send_key_state.call(KEY_F12, true)
	await process_frame
	var s45_toast: String = m.missions.toast_label.text
	var s45_file: String = s45_toast.replace("Đã lưu ảnh: ", "").replace("Saved screenshot: ", "")
	if FileAccess.file_exists("user://screenshots/" + s45_file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://screenshots/" + s45_file))
	if not Helpers.check(self, m.missions.shutter_flash.visible and m.missions.shutter_flash.color.a > 0.0, "E2E Sprint 45 KEY_F12 must trigger shutter_flash"): return
	m.missions._process(0.25)
	if not Helpers.check(self, not m.missions.shutter_flash.visible and is_equal_approx(m.missions.shutter_flash.color.a, 0.0), "E2E Sprint 45 shutter_flash must turn off after 0.25s"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and is_equal_approx(m.cam_zoom, m.PLAY_ZOOM_MIN), "E2E Sprint 45 restoring HUD must clamp cam_zoom to PLAY_ZOOM_MIN"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	for _i in 6:
		send_wheel_s45.call(MOUSE_BUTTON_WHEEL_UP)
	send_key_state.call(KEY_F12, true)
	await process_frame
	var s45_toast2: String = m.missions.toast_label.text
	var s45_file2: String = s45_toast2.replace("Đã lưu ảnh: ", "").replace("Saved screenshot: ", "")
	if FileAccess.file_exists("user://screenshots/" + s45_file2):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://screenshots/" + s45_file2))
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and is_equal_approx(m.cam_zoom, 1.0) and not m.missions.shutter_flash.visible, "E2E Sprint 45 KEY_F5 must restore hud_visible=true, cam_zoom=1.0, and reset shutter_flash"): return

	# 41. Sprint 46: Photo Mode Action Freeze [P] E2E
	m.pause_menu.set_language("en")
	m.set_hud_visible(true)
	send_key_state.call(KEY_P, true)
	await process_frame
	if not Helpers.check(self, not m.photo_frozen, "E2E Sprint 46 KEY_P while HUD visible must not freeze"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_P, true)
	await process_frame
	if not Helpers.check(self, m.photo_frozen and not m.vfx.is_processing() and m.missions.toast_label.text == "Photo Mode: Action Frozen", "E2E Sprint 46 KEY_H -> KEY_P must freeze and show EN toast"): return
	m.combo_hits = 5; m.combo_decay_t = 3.0; m.ramen_buff_t = 5.0
	var e_pos_before: Vector3 = m.enemies.enemies[0]["pos"]
	m._process(0.1)
	m._process(0.1)
	if not Helpers.check(self, is_equal_approx(m.combo_decay_t, 3.0) and is_equal_approx(m.ramen_buff_t, 5.0) and m.enemies.enemies[0]["pos"].is_equal_approx(e_pos_before), "E2E Sprint 46 frozen _process must not advance timers or enemy positions"): return
	var yaw_before_s46: float = m.cam_yaw
	m.mouse_look = true
	var mm_s46 := InputEventMouseMotion.new()
	mm_s46.relative = Vector2(30.0, 0.0)
	root.push_input(mm_s46)
	await process_frame
	m.mouse_look = false
	if not Helpers.check(self, not is_equal_approx(m.cam_yaw, yaw_before_s46), "E2E Sprint 46 camera orbit must still work while frozen"): return
	for _i in 8:
		send_wheel_s45.call(MOUSE_BUTTON_WHEEL_UP)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.cam_zoom, m.PHOTO_ZOOM_MIN), "E2E Sprint 46 zoom to 3.5m must still work while frozen"): return
	send_key_state.call(KEY_F12, true)
	await process_frame
	var s46_toast: String = m.missions.toast_label.text
	var s46_file: String = s46_toast.replace("Đã lưu ảnh: ", "").replace("Saved screenshot: ", "")
	if FileAccess.file_exists("user://screenshots/" + s46_file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://screenshots/" + s46_file))
	if not Helpers.check(self, m.missions.shutter_flash.visible, "E2E Sprint 46 KEY_F12 must still capture screenshot while frozen"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and not m.photo_frozen, "E2E Sprint 46 KEY_H restoring HUD must unfreeze"): return
	m.pause_menu.set_language("vi")
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_P, true)
	await process_frame
	if not Helpers.check(self, m.photo_frozen and m.missions.toast_label.text == "Chế độ ảnh: Đã đóng băng", "E2E Sprint 46 VI freeze toast mismatch"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and not m.photo_frozen, "E2E Sprint 46 KEY_F5 must unfreeze and restore HUD"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_P, true)
	await process_frame
	send_key_state.call(KEY_ESCAPE, true)
	await process_frame
	if not Helpers.check(self, m.pause_menu.is_open and not m.photo_frozen, "E2E Sprint 46 KEY_ESCAPE opening PauseMenu must unfreeze"): return
	m.pause_menu.toggle_open(false)
	m.set_hud_visible(true)
	await process_frame

	# 42. Sprint 47: Photo Mode Camera Tilt/Roll [Z]/[X] & Level [C] E2E
	m.set_hud_visible(true)
	send_key_state.call(KEY_X, true)
	m._process(0.25)
	send_key_state.call(KEY_X, false)
	send_key_state.call(KEY_Z, true)
	m._process(0.25)
	send_key_state.call(KEY_Z, false)
	if not Helpers.check(self, is_equal_approx(m.cam_roll_deg, 0.0), "E2E Sprint 47 KEY_Z/KEY_X while HUD visible must not tilt camera"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_X, true)
	m._process(0.25)
	if not Helpers.check(self, m.cam_roll_deg > 0.0 and m.cam_roll_deg <= 25.0, "E2E Sprint 47 KEY_X in Photo Mode must tilt right (>0, <=25)"): return
	for _r47 in 20:
		m._process(0.05)
	send_key_state.call(KEY_X, false)
	if not Helpers.check(self, is_equal_approx(m.cam_roll_deg, 25.0), "E2E Sprint 47 KEY_X hold must clamp at +25.0"): return
	send_key_state.call(KEY_P, true)
	await process_frame
	send_key_state.call(KEY_Z, true)
	for _r47b in 35:
		m._process(0.05)
	send_key_state.call(KEY_Z, false)
	if not Helpers.check(self, m.photo_frozen and is_equal_approx(m.cam_roll_deg, -25.0), "E2E Sprint 47 KEY_Z hold while photo_frozen must tilt left and clamp at -25.0"): return
	send_key_state.call(KEY_C, true)
	await process_frame
	send_key_state.call(KEY_C, false)
	if not Helpers.check(self, is_equal_approx(m.cam_roll_deg, 0.0), "E2E Sprint 47 KEY_C in Photo Mode must level cam_roll_deg to 0.0"): return
	send_key_state.call(KEY_X, true)
	m._process(0.25)
	send_key_state.call(KEY_X, false)
	send_key_state.call(KEY_H, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and is_equal_approx(m.cam_roll_deg, 0.0), "E2E Sprint 47 KEY_H restoring HUD must reset cam_roll_deg to 0.0"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_X, true)
	m._process(0.25)
	send_key_state.call(KEY_X, false)
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and is_equal_approx(m.cam_roll_deg, 0.0), "E2E Sprint 47 KEY_F5 must restore HUD and reset cam_roll_deg to 0.0"): return

	# 43. Sprint 48: Photo Mode Tele/Wide FOV [/] & Reset E2E
	m.set_hud_visible(true)
	send_key_state.call(KEY_BRACKETLEFT, true)
	m._process(0.25)
	send_key_state.call(KEY_BRACKETLEFT, false)
	send_key_state.call(KEY_BRACKETRIGHT, true)
	m._process(0.25)
	send_key_state.call(KEY_BRACKETRIGHT, false)
	if not Helpers.check(self, is_equal_approx(m.cam_fov_deg, m.CAM_DEFAULT_FOV) and is_equal_approx(m.cam.fov, m.CAM_DEFAULT_FOV), "E2E Sprint 48 [/] while HUD visible must not change FOV"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_BRACKETLEFT, true)
	m._process(0.25)
	if not Helpers.check(self, m.cam_fov_deg > m.CAM_DEFAULT_FOV and m.cam_fov_deg <= 85.0 and is_equal_approx(m.cam.fov, m.cam_fov_deg), "E2E Sprint 48 KEY_BRACKETLEFT in Photo Mode must widen FOV and update cam.fov"): return
	for _f48 in 35:
		m._process(0.05)
	send_key_state.call(KEY_BRACKETLEFT, false)
	if not Helpers.check(self, is_equal_approx(m.cam_fov_deg, 85.0) and is_equal_approx(m.cam.fov, 85.0), "E2E Sprint 48 KEY_BRACKETLEFT hold must clamp at 85.0"): return
	send_key_state.call(KEY_P, true)
	await process_frame
	send_key_state.call(KEY_BRACKETRIGHT, true)
	for _f48b in 40:
		m._process(0.05)
	send_key_state.call(KEY_BRACKETRIGHT, false)
	if not Helpers.check(self, m.photo_frozen and is_equal_approx(m.cam_fov_deg, 35.0) and is_equal_approx(m.cam.fov, 35.0), "E2E Sprint 48 KEY_BRACKETRIGHT hold while photo_frozen must narrow FOV to 35.0"): return
	send_key_state.call(KEY_C, true)
	await process_frame
	send_key_state.call(KEY_C, false)
	if not Helpers.check(self, is_equal_approx(m.cam_fov_deg, m.CAM_DEFAULT_FOV) and is_equal_approx(m.cam.fov, m.CAM_DEFAULT_FOV), "E2E Sprint 48 KEY_C in Photo Mode must reset cam_fov_deg and cam.fov to CAM_DEFAULT_FOV"): return
	send_key_state.call(KEY_BRACKETRIGHT, true)
	m._process(0.2)
	send_key_state.call(KEY_BRACKETRIGHT, false)
	send_key_state.call(KEY_H, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and is_equal_approx(m.cam_fov_deg, m.CAM_DEFAULT_FOV) and is_equal_approx(m.cam.fov, m.CAM_DEFAULT_FOV), "E2E Sprint 48 KEY_H restoring HUD must reset cam_fov_deg and cam.fov"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_BRACKETLEFT, true)
	m._process(0.25)
	send_key_state.call(KEY_BRACKETLEFT, false)
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and is_equal_approx(m.cam_fov_deg, m.CAM_DEFAULT_FOV) and is_equal_approx(m.cam.fov, m.CAM_DEFAULT_FOV), "E2E Sprint 48 KEY_F5 must restore HUD and reset cam_fov_deg and cam.fov"): return

	# 44. Sprint 49: Photo Mode Rule-of-Thirds Grid & Lens Readout [T] E2E
	m.set_hud_visible(true)
	send_key_state.call(KEY_T, true)
	await process_frame
	if not Helpers.check(self, not m.photo_grid and not m.missions.photo_overlay.visible, "E2E Sprint 49 KEY_T while HUD visible must keep photo_grid false"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_T, true)
	await process_frame
	var lt_e2e: String = m.missions.photo_overlay.lens_text
	if not Helpers.check(self, m.photo_grid and m.missions.photo_overlay.visible and "FOV" in lt_e2e and "Roll" in lt_e2e and "m" in lt_e2e, "E2E Sprint 49 KEY_H + KEY_T must enable photo_grid and lens_text"): return
	send_key_state.call(KEY_P, true)
	await process_frame
	if not Helpers.check(self, "[P] Frozen" in m.missions.photo_overlay.lens_text, "E2E Sprint 49 KEY_P must append [P] Frozen to lens_text"): return
	send_key_state.call(KEY_T, true)
	await process_frame
	if not Helpers.check(self, not m.photo_grid and not m.missions.photo_overlay.visible, "E2E Sprint 49 second KEY_T must hide photo_overlay"): return
	send_key_state.call(KEY_T, true)
	await process_frame
	send_key_state.call(KEY_H, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and not m.photo_grid and not m.missions.photo_overlay.visible, "E2E Sprint 49 KEY_H restoring HUD must disable photo_grid"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_T, true)
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and not m.photo_grid and not m.missions.photo_overlay.visible, "E2E Sprint 49 KEY_F5 must restore HUD and disable photo_grid"): return

	# 45. Sprint 50: Photo Mode Bokeh Depth-of-Field [O] E2E
	var attr50 := m.cam.attributes as CameraAttributesPractical
	if not Helpers.check(self, attr50 != null, "E2E Sprint 50 cam.attributes must be CameraAttributesPractical"): return
	m.set_hud_visible(true)
	send_key_state.call(KEY_O, true)
	await process_frame
	if not Helpers.check(self, not m.photo_dof and not attr50.dof_blur_far_enabled, "E2E Sprint 50 KEY_O while HUD visible must keep photo_dof false"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_T, true)
	await process_frame
	send_key_state.call(KEY_O, true)
	await process_frame
	if not Helpers.check(self, m.photo_dof and attr50.dof_blur_far_enabled and "DoF" in m.missions.photo_overlay.lens_text, "E2E Sprint 50 KEY_H + KEY_O must enable bokeh DoF and append DoF to lens_text"): return
	send_key_state.call(KEY_O, true)
	await process_frame
	if not Helpers.check(self, not m.photo_dof and not attr50.dof_blur_far_enabled and not ("DoF" in m.missions.photo_overlay.lens_text), "E2E Sprint 50 second KEY_O must disable DoF and remove DoF from lens_text"): return
	send_key_state.call(KEY_O, true)
	await process_frame
	send_key_state.call(KEY_H, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and not m.photo_dof and not attr50.dof_blur_far_enabled, "E2E Sprint 50 KEY_H restoring HUD must disable photo_dof"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_O, true)
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and not m.photo_dof and not attr50.dof_blur_far_enabled, "E2E Sprint 50 KEY_F5 must restore HUD and disable photo_dof"): return

	# 46. Sprint 51: Photo Mode Color Filter Presets [K] E2E
	var env51: Environment = m.world_env.environment
	if not Helpers.check(self, env51 != null, "E2E Sprint 51 world_env.environment must exist"): return
	m.set_hud_visible(true)
	send_key_state.call(KEY_K, true)
	await process_frame
	if not Helpers.check(self, m.photo_filter_idx == 0 and env51.adjustment_enabled, "E2E Sprint 51 KEY_K while HUD visible must keep photo_filter_idx 0"): return
	send_key_state.call(KEY_K, true) # close skill tree opened by K
	await process_frame
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_T, true)
	await process_frame
	for exp_e2e in [
		{"id": "vivid", "enabled": true, "tag": "· Vivid"},
		{"id": "drama", "enabled": true, "tag": "· Drama"},
		{"id": "noir", "enabled": true, "tag": "· Noir"},
		{"id": "normal", "enabled": true, "tag": ""},
	]:
		send_key_state.call(KEY_K, true)
		await process_frame
		var fid: String = str(exp_e2e["id"])
		if not Helpers.check(self, m.get_photo_filter_name() == fid and env51.adjustment_enabled == bool(exp_e2e["enabled"]), "E2E Sprint 51 KEY_K must cycle to %s" % fid): return
		if fid == "noir":
			if not Helpers.check(self, env51.adjustment_saturation <= 0.15, "E2E Sprint 51 noir saturation must be <= 0.15"): return
		var ftag: String = str(exp_e2e["tag"])
		if ftag != "":
			if not Helpers.check(self, ftag in m.missions.photo_overlay.lens_text, "E2E Sprint 51 lens_text must include %s" % ftag): return
		else:
			if not Helpers.check(self, not ("· Normal" in m.missions.photo_overlay.lens_text), "E2E Sprint 51 normal must omit filter tag"): return
	send_key_state.call(KEY_K, true)
	await process_frame
	send_key_state.call(KEY_C, true)
	await process_frame
	if not Helpers.check(self, m.photo_filter_idx == 0 and env51.adjustment_enabled and not ("· Vivid" in m.missions.photo_overlay.lens_text), "E2E Sprint 51 KEY_C in Photo Mode must reset filter to normal"): return
	send_key_state.call(KEY_K, true)
	await process_frame
	send_key_state.call(KEY_H, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.photo_filter_idx == 0 and env51.adjustment_enabled, "E2E Sprint 51 KEY_H restoring HUD must reset filter to normal"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_K, true)
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.photo_filter_idx == 0 and env51.adjustment_enabled, "E2E Sprint 51 KEY_F5 must restore HUD and reset filter to normal"): return

	# 47. Sprint 52: Photo Mode Exposure EV [-]/[=] & Reset E2E
	m.set_hud_visible(true)
	send_key_state.call(KEY_EQUAL, true)
	await process_frame
	send_key_state.call(KEY_MINUS, true)
	await process_frame
	if not Helpers.check(self, m.photo_ev_stops == 0 and env51.adjustment_enabled, "E2E Sprint 52 KEY_MINUS/KEY_EQUAL while HUD visible must keep photo_ev_stops 0"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_T, true)
	await process_frame
	for _ev_p in 3:
		send_key_state.call(KEY_EQUAL, true)
		await process_frame
	if not Helpers.check(self, m.photo_ev_stops == 2 and env51.adjustment_enabled and "· +0.5 EV" in m.missions.photo_overlay.lens_text, "E2E Sprint 52 KEY_EQUAL x3 must clamp to +2 (+0.5 EV)"): return
	for _ev_m in 5:
		send_key_state.call(KEY_MINUS, true)
		await process_frame
	if not Helpers.check(self, m.photo_ev_stops == -2 and env51.adjustment_enabled and "· -0.5 EV" in m.missions.photo_overlay.lens_text, "E2E Sprint 52 KEY_MINUS x5 must clamp to -2 (-0.5 EV)"): return
	send_key_state.call(KEY_K, true)
	await process_frame
	if not Helpers.check(self, m.get_photo_filter_name() == "vivid" and is_equal_approx(env51.adjustment_saturation, 1.32) and is_equal_approx(env51.adjustment_brightness, 0.76) and "· Vivid" in m.missions.photo_overlay.lens_text and "· -0.5 EV" in m.missions.photo_overlay.lens_text, "E2E Sprint 52 KEY_K vivid + -0.5 EV must keep both filter saturation and EV brightness"): return
	send_key_state.call(KEY_C, true)
	await process_frame
	if not Helpers.check(self, m.photo_ev_stops == 0 and m.photo_filter_idx == 0 and env51.adjustment_enabled and not ("EV" in m.missions.photo_overlay.lens_text), "E2E Sprint 52 KEY_C in Photo Mode must reset EV and filter"): return
	send_key_state.call(KEY_EQUAL, true)
	await process_frame
	send_key_state.call(KEY_H, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.photo_ev_stops == 0 and env51.adjustment_enabled, "E2E Sprint 52 KEY_H restoring HUD must reset EV to 0"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_MINUS, true)
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.photo_ev_stops == 0 and env51.adjustment_enabled, "E2E Sprint 52 KEY_F5 must restore HUD and reset EV to 0"): return

	# 48. Sprint 53: Photo Mode Cinema Letterbox [L] E2E
	m.set_hud_visible(true)
	send_key_state.call(KEY_L, true)
	await process_frame
	if not Helpers.check(self, m.photo_letterbox_idx == 0 and not m.missions.letterbox_overlay.visible, "E2E Sprint 53 KEY_L while HUD visible must keep letterbox off"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_T, true)
	await process_frame
	send_key_state.call(KEY_L, true)
	await process_frame
	if not Helpers.check(self, m.get_photo_letterbox_name() == "2.39:1" and m.missions.letterbox_overlay.visible and "· 2.39:1" in m.missions.photo_overlay.lens_text, "E2E Sprint 53 KEY_L #1 must enable 2.39:1 letterbox"): return
	var s53_shot := "user://screenshots/test_s53_letterbox.png"
	m.take_user_screenshot(s53_shot)
	if not Helpers.check(self, m.missions.letterbox_overlay.visible and m.missions.photo_overlay.visible, "E2E Sprint 53 letterbox_overlay must stay visible with take_user_screenshot"): return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(s53_shot))
	send_key_state.call(KEY_L, true)
	await process_frame
	if not Helpers.check(self, m.get_photo_letterbox_name() == "1:1" and m.missions.letterbox_overlay.visible and "· 1:1" in m.missions.photo_overlay.lens_text, "E2E Sprint 53 KEY_L #2 must switch to 1:1 letterbox"): return
	send_key_state.call(KEY_L, true)
	await process_frame
	if not Helpers.check(self, m.get_photo_letterbox_name() == "off" and not m.missions.letterbox_overlay.visible, "E2E Sprint 53 KEY_L #3 must turn letterbox off"): return
	send_key_state.call(KEY_L, true)
	await process_frame
	send_key_state.call(KEY_C, true)
	await process_frame
	if not Helpers.check(self, m.photo_letterbox_idx == 0 and not m.missions.letterbox_overlay.visible, "E2E Sprint 53 KEY_C in Photo Mode must reset letterbox to off"): return
	send_key_state.call(KEY_L, true)
	await process_frame
	send_key_state.call(KEY_H, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.photo_letterbox_idx == 0 and not m.missions.letterbox_overlay.visible, "E2E Sprint 53 KEY_H restoring HUD must reset letterbox to off"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_L, true)
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.photo_letterbox_idx == 0 and not m.missions.letterbox_overlay.visible, "E2E Sprint 53 KEY_F5 must restore HUD and reset letterbox to off"): return

	# 49. Sprint 54: Photo Mode Cinematic Vignette [V] E2E
	m.set_hud_visible(true)
	m.missions.set_radar_filter("ramen", false)
	var rf_before: String = m.missions.get_radar_filter()
	send_key_state.call(KEY_V, true)
	await process_frame
	if not Helpers.check(self, not m.photo_vignette and not m.missions.vignette_overlay.visible and m.missions.get_radar_filter() != rf_before, "E2E Sprint 54 KEY_V while HUD visible must cycle radar_filter and keep vignette off"): return
	var rf_photo: String = m.missions.get_radar_filter()
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_T, true)
	await process_frame
	send_key_state.call(KEY_V, true)
	await process_frame
	if not Helpers.check(self, m.photo_vignette and m.missions.vignette_overlay.visible and m.missions.get_radar_filter() == rf_photo and "· Vignette" in m.missions.photo_overlay.lens_text, "E2E Sprint 54 KEY_V in Photo Mode must enable vignette without changing radar_filter"): return
	var s54_shot := "user://screenshots/test_s54_vignette.png"
	m.take_user_screenshot(s54_shot)
	if not Helpers.check(self, m.missions.vignette_overlay.visible and m.missions.photo_overlay.visible, "E2E Sprint 54 vignette_overlay must stay visible with take_user_screenshot"): return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(s54_shot))
	send_key_state.call(KEY_C, true)
	await process_frame
	if not Helpers.check(self, not m.photo_vignette and not m.missions.vignette_overlay.visible and not ("Vignette" in m.missions.photo_overlay.lens_text), "E2E Sprint 54 KEY_C in Photo Mode must reset vignette to off"): return
	send_key_state.call(KEY_V, true)
	await process_frame
	if not Helpers.check(self, m.photo_vignette and m.missions.vignette_overlay.visible, "E2E Sprint 54 KEY_V must re-enable vignette before KEY_H test"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and not m.photo_vignette and not m.missions.vignette_overlay.visible, "E2E Sprint 54 KEY_H restoring HUD must reset vignette to off"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_V, true)
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and not m.photo_vignette and not m.missions.vignette_overlay.visible, "E2E Sprint 54 KEY_F5 must restore HUD and reset vignette to off"): return

	# E2E Sprint 55: Photo Mode 1-Key Curated Looks [J]
	m.pause_menu.set_language("vi")
	send_key_state.call(KEY_J, true)
	await process_frame
	if not Helpers.check(self, m.photo_look_idx == -1 and not m.photo_dof and m.photo_filter_idx == 0 and m.photo_letterbox_idx == 0 and not m.photo_vignette and m.photo_ev_stops == 0, "E2E Sprint 55 KEY_J while HUD visible must not change photo look or flags"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_T, true)
	await process_frame
	send_key_state.call(KEY_J, true)
	await process_frame
	if not Helpers.check(self, m.photo_look_idx == 0 and m.get_photo_look_name() == "hokage_cinema" and m.photo_dof and m.photo_filter_idx == 2 and m.photo_letterbox_idx == 1 and m.photo_vignette and m.photo_ev_stops == 0 and m.missions.toast_label.text == "Ảnh mẫu: Điện ảnh Hokage", "E2E Sprint 55 KEY_J #1 must apply hokage_cinema and VI toast"): return
	m.pause_menu.set_language("en")
	send_key_state.call(KEY_J, true)
	await process_frame
	if not Helpers.check(self, m.photo_look_idx == 1 and m.get_photo_look_name() == "anime_poster" and m.photo_dof and m.photo_filter_idx == 1 and m.photo_letterbox_idx == 2 and m.photo_vignette and m.photo_ev_stops == 1 and m.missions.toast_label.text == "Photo Look: Anime Poster" and "Vivid" in m.missions.photo_overlay.lens_text and "+0.25 EV" in m.missions.photo_overlay.lens_text and "1:1" in m.missions.photo_overlay.lens_text and "Vignette" in m.missions.photo_overlay.lens_text, "E2E Sprint 55 KEY_J #2 must apply anime_poster, EN toast, and sync pill"): return
	send_key_state.call(KEY_J, true)
	await process_frame
	if not Helpers.check(self, m.photo_look_idx == 2 and m.get_photo_look_name() == "clear" and not m.photo_dof and m.photo_filter_idx == 0 and m.photo_letterbox_idx == 0 and not m.photo_vignette and m.photo_ev_stops == 0 and m.missions.toast_label.text == "Photo Look: Clear", "E2E Sprint 55 KEY_J #3 must apply clear and EN toast"): return
	send_key_state.call(KEY_J, true)
	await process_frame
	if not Helpers.check(self, m.photo_look_idx == 0 and m.photo_dof and m.photo_vignette, "E2E Sprint 55 KEY_J #4 must wrap to hokage_cinema"): return
	send_key_state.call(KEY_C, true)
	await process_frame
	if not Helpers.check(self, m.photo_look_idx == -1 and not m.photo_dof and m.photo_filter_idx == 0 and m.photo_letterbox_idx == 0 and not m.photo_vignette and m.photo_ev_stops == 0, "E2E Sprint 55 KEY_C in Photo Mode must reset photo_look_idx and all flags"): return
	send_key_state.call(KEY_J, true)
	await process_frame
	send_key_state.call(KEY_H, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.photo_look_idx == -1 and not m.photo_dof and m.photo_filter_idx == 0 and m.photo_letterbox_idx == 0 and not m.photo_vignette and m.photo_ev_stops == 0, "E2E Sprint 55 KEY_H restoring HUD must reset photo_look_idx and all flags"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_J, true)
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.photo_look_idx == -1 and not m.photo_dof and m.photo_filter_idx == 0 and m.photo_letterbox_idx == 0 and not m.photo_vignette and m.photo_ev_stops == 0, "E2E Sprint 55 KEY_F5 must restore HUD and reset photo_look_idx and all flags"): return

	# E2E Sprint 56: Photo Mode Framing Angle Presets [1]/[2]/[3]
	m.ck = m.max_ck
	m.action_lock = 0.0
	m.skill_cds["rasengan"] = 0.0
	m.skill_cds["kunai"] = 0.0
	m.skill_cds["clones"] = 0.0
	send_key_state.call(KEY_E, true)
	await process_frame
	if not Helpers.check(self, (m.action_lock > 0.0 or m.ck < m.max_ck) and is_equal_approx(m.cam_fov_deg, m.CAM_DEFAULT_FOV) and is_equal_approx(m.cam_roll_deg, 0.0), "E2E Sprint 56 KEY_E while HUD visible must trigger Rasengan and keep FOV/Roll unchanged"): return
	m.action_lock = 0.0
	m.rasengan_state = 0
	m.ck = m.max_ck
	m.skill_cds["rasengan"] = 0.0
	if m.hero:
		m.hero.set_rasengan_visible(false)
	m.pause_menu.set_language("vi")
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_T, true)
	await process_frame
	send_key_state.call(KEY_1, true)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.cam_zoom, 3.5 / 24.0) and is_equal_approx(m.cam_fov_deg, 38.0) and is_equal_approx(m.cam.fov, 38.0) and is_equal_approx(m.cam_roll_deg, 0.0) and "3.5m" in m.missions.photo_overlay.lens_text and "FOV 38°" in m.missions.photo_overlay.lens_text and m.missions.toast_label.text == "Góc máy: Chân dung" and is_equal_approx(m.action_lock, 0.0) and is_equal_approx(m.ck, m.max_ck), "E2E Sprint 56 KEY_1 in Photo Mode must apply Portrait without consuming CK or triggering combat"): return
	m.pause_menu.set_language("en")
	send_key_state.call(KEY_2, true)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.cam_zoom, 5.2 / 24.0) and is_equal_approx(m.cam_fov_deg, 46.0) and is_equal_approx(m.cam.fov, 46.0) and is_equal_approx(m.cam_roll_deg, 12.0) and "5.2m" in m.missions.photo_overlay.lens_text and "FOV 46°" in m.missions.photo_overlay.lens_text and "Roll +12°" in m.missions.photo_overlay.lens_text and m.missions.toast_label.text == "Photo Angle: Heroic Dutch" and is_equal_approx(m.action_lock, 0.0) and is_equal_approx(m.ck, m.max_ck), "E2E Sprint 56 KEY_2 in Photo Mode must apply Heroic Dutch without consuming CK or triggering combat"): return
	send_key_state.call(KEY_3, true)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.cam_zoom, 14.0 / 24.0) and is_equal_approx(m.cam_fov_deg, 68.0) and is_equal_approx(m.cam.fov, 68.0) and is_equal_approx(m.cam_roll_deg, 0.0) and "14.0m" in m.missions.photo_overlay.lens_text and "FOV 68°" in m.missions.photo_overlay.lens_text and m.missions.toast_label.text == "Photo Angle: City Wide" and is_equal_approx(m.action_lock, 0.0) and is_equal_approx(m.ck, m.max_ck), "E2E Sprint 56 KEY_3 in Photo Mode must apply City Wide without consuming CK or triggering combat"): return
	send_key_state.call(KEY_2, true)
	await process_frame
	send_key_state.call(KEY_C, true)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.cam_roll_deg, 0.0) and is_equal_approx(m.cam_fov_deg, m.CAM_DEFAULT_FOV) and is_equal_approx(m.cam.fov, m.CAM_DEFAULT_FOV) and m.cam_zoom >= m.PHOTO_ZOOM_MIN, "E2E Sprint 56 KEY_C in Photo Mode must reset roll and FOV"): return
	send_key_state.call(KEY_1, true)
	await process_frame
	send_key_state.call(KEY_H, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and is_equal_approx(m.cam_roll_deg, 0.0) and is_equal_approx(m.cam_fov_deg, m.CAM_DEFAULT_FOV) and m.cam_zoom >= m.PLAY_ZOOM_MIN, "E2E Sprint 56 KEY_H restoring HUD must reset roll, FOV, and clamp cam_zoom"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_2, true)
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and is_equal_approx(m.cam_roll_deg, 0.0) and is_equal_approx(m.cam_fov_deg, m.CAM_DEFAULT_FOV) and is_equal_approx(m.cam_zoom, 1.0), "E2E Sprint 56 KEY_F5 must restore HUD and reset roll, FOV, and cam_zoom"): return

	# E2E Sprint 57: Photo Mode Pose Selector [Y]
	send_key_state.call(KEY_Y, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.photo_pose_idx == 0 and m.get_photo_pose_name() == "live", "E2E Sprint 57 KEY_Y while HUD visible must keep photo_pose_idx at 0 (live)"): return
	m.pause_menu.set_language("vi")
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_P, true)
	await process_frame
	send_key_state.call(KEY_Y, true)
	await process_frame
	if not Helpers.check(self, m.photo_frozen and not m.vfx.is_processing() and m.photo_pose_idx == 1 and m.get_photo_pose_name() == "rasengan" and m.hero.photo_pose_id == "rasengan" and m.hero.rasengan_active and m.missions.toast_label.text == "Tạo dáng: Rasengan", "E2E Sprint 57 KEY_Y #1 while frozen must apply rasengan and VI toast without unfreezing"): return
	m.pause_menu.set_language("en")
	send_key_state.call(KEY_Y, true)
	await process_frame
	if not Helpers.check(self, m.photo_frozen and not m.vfx.is_processing() and m.photo_pose_idx == 2 and m.get_photo_pose_name() == "wave" and m.hero.photo_pose_id == "wave" and not m.hero.rasengan_active and m.missions.toast_label.text == "Photo Pose: Wave", "E2E Sprint 57 KEY_Y #2 while frozen must apply wave and EN toast"): return
	send_key_state.call(KEY_Y, true)
	await process_frame
	if not Helpers.check(self, m.photo_frozen and m.photo_pose_idx == 3 and m.get_photo_pose_name() == "taijutsu" and m.hero.photo_pose_id == "taijutsu" and m.missions.toast_label.text == "Photo Pose: Taijutsu", "E2E Sprint 57 KEY_Y #3 while frozen must apply taijutsu and EN toast"): return
	send_key_state.call(KEY_Y, true)
	await process_frame
	if not Helpers.check(self, m.photo_frozen and m.photo_pose_idx == 0 and m.get_photo_pose_name() == "live" and m.hero.photo_pose_id == "live" and m.missions.toast_label.text == "Photo Pose: Live", "E2E Sprint 57 KEY_Y #4 while frozen must wrap to live"): return
	send_key_state.call(KEY_Y, true)
	await process_frame
	send_key_state.call(KEY_C, true)
	await process_frame
	if not Helpers.check(self, m.photo_pose_idx == 0 and m.get_photo_pose_name() == "live" and m.hero.photo_pose_id == "live", "E2E Sprint 57 KEY_C in Photo Mode must reset photo_pose_idx to live"): return
	send_key_state.call(KEY_Y, true)
	await process_frame
	send_key_state.call(KEY_H, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.photo_pose_idx == 0 and m.get_photo_pose_name() == "live" and m.hero.photo_pose_id == "live", "E2E Sprint 57 KEY_H restoring HUD must reset photo_pose_idx to live"): return
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_Y, true)
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.photo_pose_idx == 0 and m.get_photo_pose_name() == "live" and m.hero.photo_pose_id == "live", "E2E Sprint 57 KEY_F5 must restore HUD and reset photo_pose_idx to live"): return

	# E2E Sprint 58: Photo Mode Hero Turn [Q]/[E]
	m.ck = m.max_ck
	m.action_lock = 0.0
	m.rasengan_state = 0
	m.skill_cds["kunai"] = 0.0
	m.skill_cds["rasengan"] = 0.0
	for _k58 in m.kunais:
		_k58["node"].queue_free()
	m.kunais.clear()
	var ck_before_q: float = m.ck
	send_key_state.call(KEY_Q, true)
	await process_frame
	send_key_state.call(KEY_Q, false)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.ck < ck_before_q - 5.0 and m.skill_cds["kunai"] > 0.0, "E2E Sprint 58 KEY_Q while HUD visible must throw Kunai normally"): return
	var ck_before_e: float = m.ck
	m.action_lock = 0.0
	send_key_state.call(KEY_E, true)
	await process_frame
	send_key_state.call(KEY_E, false)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.ck < ck_before_e - 20.0 and m.rasengan_state == 1, "E2E Sprint 58 KEY_E while HUD visible must trigger Rasengan normally"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	m.skill_cds["kunai"] = 0.0
	m.skill_cds["rasengan"] = 0.0
	for _k58b in m.kunais:
		_k58b["node"].queue_free()
	m.kunais.clear()

	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_H, false)
	await process_frame
	send_key_state.call(KEY_P, true)
	await process_frame
	send_key_state.call(KEY_P, false)
	await process_frame
	var ck_photo58: float = m.ck
	var yaw_photo58: float = m.hero.rotation.y
	send_key_state.call(KEY_Q, true)
	for _q58 in 4:
		await process_frame
	send_key_state.call(KEY_Q, false)
	await process_frame
	if not Helpers.check(self, m.photo_frozen and not is_equal_approx(m.hero.rotation.y, yaw_photo58) and is_equal_approx(m.ck, ck_photo58) and m.rasengan_state == 0 and m.kunais.is_empty() and m.skill_cds["kunai"] <= 0.0, "E2E Sprint 58 KEY_Q while frozen in Photo Mode must turn hero without triggering Kunai"): return
	var yaw_after_q58: float = m.hero.rotation.y
	send_key_state.call(KEY_E, true)
	for _e58 in 4:
		await process_frame
	send_key_state.call(KEY_E, false)
	await process_frame
	if not Helpers.check(self, m.photo_frozen and not is_equal_approx(m.hero.rotation.y, yaw_after_q58) and is_equal_approx(m.ck, ck_photo58) and m.rasengan_state == 0 and m.kunais.is_empty(), "E2E Sprint 58 KEY_E while frozen in Photo Mode must turn hero back without triggering Rasengan"): return
	send_key_state.call(KEY_P, true)
	await process_frame
	send_key_state.call(KEY_P, false)
	await process_frame
	var yaw_live58: float = m.hero.rotation.y
	send_key_state.call(KEY_Q, true)
	for _ql58 in 3:
		await process_frame
	send_key_state.call(KEY_Q, false)
	await process_frame
	if not Helpers.check(self, not m.photo_frozen and not m.hud_visible and not is_equal_approx(m.hero.rotation.y, yaw_live58) and is_equal_approx(m.ck, ck_photo58) and m.rasengan_state == 0 and m.kunais.is_empty(), "E2E Sprint 58 KEY_Q in live Photo Mode must turn hero without triggering Kunai"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame

	# E2E Sprint 59: Photo Mode Camera Framing Pan [Arrows] & Reset [C]
	send_key_state.call(KEY_LEFT, true)
	for _l59 in 3:
		await process_frame
	send_key_state.call(KEY_LEFT, false)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.cam_pan_offset == Vector2.ZERO, "E2E Sprint 59 Arrows while HUD visible must keep cam_pan_offset at ZERO"): return

	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_H, false)
	await process_frame
	send_key_state.call(KEY_P, true)
	await process_frame
	send_key_state.call(KEY_P, false)
	await process_frame
	var pos_frozen59: Vector3 = m.char_pos
	send_key_state.call(KEY_LEFT, true)
	send_key_state.call(KEY_UP, true)
	for _lu59 in 5:
		await process_frame
	send_key_state.call(KEY_LEFT, false)
	send_key_state.call(KEY_UP, false)
	await process_frame
	if not Helpers.check(self, m.photo_frozen and m.cam_pan_offset.x < -0.05 and m.cam_pan_offset.y > 0.05 and m.char_pos.is_equal_approx(pos_frozen59), "E2E Sprint 59 Arrows while frozen must pan camera without moving hero"): return

	send_key_state.call(KEY_RIGHT, true)
	send_key_state.call(KEY_DOWN, true)
	for _rd59 in 10:
		await process_frame
	send_key_state.call(KEY_RIGHT, false)
	send_key_state.call(KEY_DOWN, false)
	await process_frame
	if not Helpers.check(self, m.cam_pan_offset.x > 0.0 and m.cam_pan_offset.x <= m.PHOTO_PAN_MAX_X and m.cam_pan_offset.y < 0.0 and m.cam_pan_offset.y >= m.PHOTO_PAN_MIN_Y, "E2E Sprint 59 Right/Down must pan within clamped bounds"): return

	send_key_state.call(KEY_C, true)
	await process_frame
	send_key_state.call(KEY_C, false)
	await process_frame
	if not Helpers.check(self, not m.hud_visible and m.cam_pan_offset == Vector2.ZERO, "E2E Sprint 59 KEY_C must reset cam_pan_offset to ZERO"): return

	send_key_state.call(KEY_P, true)
	await process_frame
	send_key_state.call(KEY_P, false)
	await process_frame
	var pos_live59: Vector3 = m.char_pos
	send_key_state.call(KEY_LEFT, true)
	for _ll59 in 4:
		await process_frame
	send_key_state.call(KEY_LEFT, false)
	await process_frame
	if not Helpers.check(self, not m.photo_frozen and not m.hud_visible and m.cam_pan_offset.x < -0.05 and m.char_pos.is_equal_approx(pos_live59), "E2E Sprint 59 Arrows in live Photo Mode must pan camera without moving hero"): return

	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_H, false)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.cam_pan_offset == Vector2.ZERO, "E2E Sprint 59 KEY_H exit must reset cam_pan_offset to ZERO"): return

	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_H, false)
	await process_frame
	send_key_state.call(KEY_RIGHT, true)
	for _r59b in 3:
		await process_frame
	send_key_state.call(KEY_RIGHT, false)
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.cam_pan_offset == Vector2.ZERO, "E2E Sprint 59 KEY_F5 must reset cam_pan_offset to ZERO"): return

	# E2E Sprint 60: Photo Mode Sun Azimuth Rotation [,]/[.] & Reset [C]
	send_key_state.call(KEY_COMMA, true)
	for _c60 in 3:
		await process_frame
	send_key_state.call(KEY_COMMA, false)
	await process_frame
	if not Helpers.check(self, m.hud_visible and is_equal_approx(m.photo_sun_offset_deg, 0.0) and is_equal_approx(m.sun.rotation_degrees.y, m._base_sun_yaw_deg), "E2E Sprint 60 Comma/Period while HUD visible must keep sun at base yaw"): return

	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_H, false)
	await process_frame
	send_key_state.call(KEY_P, true)
	await process_frame
	send_key_state.call(KEY_P, false)
	await process_frame
	send_key_state.call(KEY_PERIOD, true)
	for _p60 in 4:
		await process_frame
	send_key_state.call(KEY_PERIOD, false)
	await process_frame
	if not Helpers.check(self, m.photo_frozen and m.photo_sun_offset_deg > 0.5 and is_equal_approx(m.sun.rotation_degrees.y, m._base_sun_yaw_deg + m.photo_sun_offset_deg), "E2E Sprint 60 Period while frozen must rotate sun +yaw"): return

	send_key_state.call(KEY_COMMA, true)
	for _m60 in 8:
		await process_frame
	send_key_state.call(KEY_COMMA, false)
	await process_frame
	if not Helpers.check(self, m.photo_sun_offset_deg < 0.0 and is_equal_approx(m.sun.rotation_degrees.y, m._base_sun_yaw_deg + m.photo_sun_offset_deg), "E2E Sprint 60 Comma while frozen must rotate sun -yaw"): return

	send_key_state.call(KEY_C, true)
	await process_frame
	send_key_state.call(KEY_C, false)
	await process_frame
	if not Helpers.check(self, not m.hud_visible and is_equal_approx(m.photo_sun_offset_deg, 0.0) and is_equal_approx(m.sun.rotation_degrees.y, m._base_sun_yaw_deg), "E2E Sprint 60 KEY_C must reset sun yaw"): return

	send_key_state.call(KEY_P, true)
	await process_frame
	send_key_state.call(KEY_P, false)
	await process_frame
	send_key_state.call(KEY_PERIOD, true)
	for _l60 in 4:
		await process_frame
	send_key_state.call(KEY_PERIOD, false)
	await process_frame
	if not Helpers.check(self, not m.photo_frozen and not m.hud_visible and m.photo_sun_offset_deg > 0.5 and is_equal_approx(m.sun.rotation_degrees.y, m._base_sun_yaw_deg + m.photo_sun_offset_deg), "E2E Sprint 60 Period in live Photo Mode must rotate sun"): return

	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_H, false)
	await process_frame
	if not Helpers.check(self, m.hud_visible and is_equal_approx(m.photo_sun_offset_deg, 0.0) and is_equal_approx(m.sun.rotation_degrees.y, m._base_sun_yaw_deg), "E2E Sprint 60 KEY_H exit must reset sun yaw"): return

	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_H, false)
	await process_frame
	send_key_state.call(KEY_COMMA, true)
	for _f60 in 4:
		await process_frame
	send_key_state.call(KEY_COMMA, false)
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	if not Helpers.check(self, m.hud_visible and is_equal_approx(m.photo_sun_offset_deg, 0.0) and is_equal_approx(m.sun.rotation_degrees.y, m._base_sun_yaw_deg), "E2E Sprint 60 KEY_F5 must reset sun yaw"): return

	# E2E Sprint 61: Photo Mode Sun Elevation [;]/['] & Reset [C]
	send_key_state.call(KEY_SEMICOLON, true)
	for _s61 in 3:
		await process_frame
	send_key_state.call(KEY_SEMICOLON, false)
	await process_frame
	if not Helpers.check(self, m.hud_visible and is_equal_approx(m.photo_sun_pitch_deg, m._base_sun_pitch_deg) and is_equal_approx(m.sun.rotation_degrees.x, m._base_sun_pitch_deg), "E2E Sprint 61 Semicolon while HUD visible must keep sun at base pitch"): return

	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_H, false)
	await process_frame
	send_key_state.call(KEY_P, true)
	await process_frame
	send_key_state.call(KEY_P, false)
	await process_frame
	send_key_state.call(KEY_SEMICOLON, true)
	for _p61 in 4:
		await process_frame
	send_key_state.call(KEY_SEMICOLON, false)
	await process_frame
	if not Helpers.check(self, m.photo_frozen and m.photo_sun_pitch_deg > m._base_sun_pitch_deg and m.photo_sun_pitch_deg <= -10.0 and is_equal_approx(m.sun.rotation_degrees.x, m.photo_sun_pitch_deg), "E2E Sprint 61 Semicolon while frozen must lower sun pitch toward -10"): return

	send_key_state.call(KEY_APOSTROPHE, true)
	for _a61 in 10:
		await process_frame
	send_key_state.call(KEY_APOSTROPHE, false)
	await process_frame
	if not Helpers.check(self, m.photo_sun_pitch_deg < m._base_sun_pitch_deg and m.photo_sun_pitch_deg >= -80.0 and is_equal_approx(m.sun.rotation_degrees.x, m.photo_sun_pitch_deg), "E2E Sprint 61 Apostrophe while frozen must raise sun pitch toward -80"): return

	send_key_state.call(KEY_C, true)
	await process_frame
	send_key_state.call(KEY_C, false)
	await process_frame
	if not Helpers.check(self, not m.hud_visible and is_equal_approx(m.photo_sun_pitch_deg, m._base_sun_pitch_deg) and is_equal_approx(m.sun.rotation_degrees.x, m._base_sun_pitch_deg), "E2E Sprint 61 KEY_C must reset sun pitch"): return

	send_key_state.call(KEY_P, true)
	await process_frame
	send_key_state.call(KEY_P, false)
	await process_frame
	send_key_state.call(KEY_SEMICOLON, true)
	for _l61 in 4:
		await process_frame
	send_key_state.call(KEY_SEMICOLON, false)
	await process_frame
	if not Helpers.check(self, not m.photo_frozen and not m.hud_visible and m.photo_sun_pitch_deg > m._base_sun_pitch_deg and is_equal_approx(m.sun.rotation_degrees.x, m.photo_sun_pitch_deg), "E2E Sprint 61 Semicolon in live Photo Mode must adjust sun pitch"): return

	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_H, false)
	await process_frame
	if not Helpers.check(self, m.hud_visible and is_equal_approx(m.photo_sun_pitch_deg, m._base_sun_pitch_deg) and is_equal_approx(m.sun.rotation_degrees.x, m._base_sun_pitch_deg), "E2E Sprint 61 KEY_H exit must reset sun pitch"): return

	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_H, false)
	await process_frame
	send_key_state.call(KEY_APOSTROPHE, true)
	for _f61 in 4:
		await process_frame
	send_key_state.call(KEY_APOSTROPHE, false)
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	if not Helpers.check(self, m.hud_visible and is_equal_approx(m.photo_sun_pitch_deg, m._base_sun_pitch_deg) and is_equal_approx(m.sun.rotation_degrees.x, m._base_sun_pitch_deg), "E2E Sprint 61 KEY_F5 must reset sun pitch"): return

	# E2E Sprint 62: Photo Mode Time-of-Day Mood [U] & Reset [C]
	send_key_state.call(KEY_U, true)
	await process_frame
	send_key_state.call(KEY_U, false)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.photo_mood_idx == 0 and m.sun.light_color.is_equal_approx(m._base_sun_color), "E2E Sprint 62 KEY_U while HUD visible must keep mood at noon"): return

	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_H, false)
	await process_frame
	send_key_state.call(KEY_T, true)
	await process_frame
	send_key_state.call(KEY_T, false)
	await process_frame
	send_key_state.call(KEY_U, true)
	await process_frame
	send_key_state.call(KEY_U, false)
	await process_frame
	if not Helpers.check(self, not m.hud_visible and m.photo_mood_idx == 1 and m.get_photo_mood_name() == "golden" and m.sun.light_color.is_equal_approx(Color(1.0, 0.78, 0.48)) and is_equal_approx(m.sun.light_energy, m._base_sun_energy * 1.15) and m.world_env.environment.ambient_light_color.is_equal_approx(Color(0.58, 0.42, 0.34)) and m._sky_mat.sky_top_color.is_equal_approx(Color(0.38, 0.42, 0.62)) and m._sky_mat.sky_horizon_color.is_equal_approx(Color(1.0, 0.64, 0.34)) and m.world_env.environment.fog_light_color.is_equal_approx(Color(0.86, 0.62, 0.42)) and "Golden" in m.missions.photo_overlay.lens_text, "E2E Sprint 62/63 KEY_U #1 must set golden mood & sky/fog"): return

	send_key_state.call(KEY_U, true)
	await process_frame
	send_key_state.call(KEY_U, false)
	await process_frame
	if not Helpers.check(self, m.photo_mood_idx == 2 and m.get_photo_mood_name() == "dusk" and m.sun.light_color.is_equal_approx(Color(0.62, 0.76, 1.0)) and is_equal_approx(m.sun.light_energy, m._base_sun_energy * 0.78) and m.world_env.environment.ambient_light_color.is_equal_approx(Color(0.28, 0.38, 0.56)) and m._sky_mat.sky_top_color.is_equal_approx(Color(0.10, 0.14, 0.28)) and m._sky_mat.sky_horizon_color.is_equal_approx(Color(0.32, 0.42, 0.68)) and m.world_env.environment.fog_light_color.is_equal_approx(Color(0.28, 0.36, 0.56)) and "Dusk" in m.missions.photo_overlay.lens_text, "E2E Sprint 62/63 KEY_U #2 must set dusk mood & sky/fog"): return

	send_key_state.call(KEY_U, true)
	await process_frame
	send_key_state.call(KEY_U, false)
	await process_frame
	if not Helpers.check(self, m.photo_mood_idx == 0 and m.get_photo_mood_name() == "noon" and m.sun.light_color.is_equal_approx(m._base_sun_color) and is_equal_approx(m.sun.light_energy, m._base_sun_energy) and m.world_env.environment.ambient_light_color.is_equal_approx(m._base_ambient_color) and m._sky_mat.sky_top_color.is_equal_approx(m._base_sky_top) and m._sky_mat.sky_horizon_color.is_equal_approx(m._base_sky_horizon) and m.world_env.environment.fog_light_color.is_equal_approx(m._base_fog_color) and not ("Golden" in m.missions.photo_overlay.lens_text) and not ("Dusk" in m.missions.photo_overlay.lens_text), "E2E Sprint 62/63 KEY_U #3 must wrap back to noon & base sky/fog"): return

	send_key_state.call(KEY_U, true)
	await process_frame
	send_key_state.call(KEY_U, false)
	await process_frame
	send_key_state.call(KEY_C, true)
	await process_frame
	send_key_state.call(KEY_C, false)
	await process_frame
	if not Helpers.check(self, not m.hud_visible and m.photo_mood_idx == 0 and m.sun.light_color.is_equal_approx(m._base_sun_color) and is_equal_approx(m.sun.light_energy, m._base_sun_energy) and m.world_env.environment.ambient_light_color.is_equal_approx(m._base_ambient_color) and m._sky_mat.sky_top_color.is_equal_approx(m._base_sky_top) and m._sky_mat.sky_horizon_color.is_equal_approx(m._base_sky_horizon) and m.world_env.environment.fog_light_color.is_equal_approx(m._base_fog_color), "E2E Sprint 62/63 KEY_C must reset photo mood & sky/fog to noon"): return

	send_key_state.call(KEY_U, true)
	await process_frame
	send_key_state.call(KEY_U, false)
	await process_frame
	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_H, false)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.photo_mood_idx == 0 and m.sun.light_color.is_equal_approx(m._base_sun_color) and m.world_env.environment.ambient_light_color.is_equal_approx(m._base_ambient_color) and m._sky_mat.sky_top_color.is_equal_approx(m._base_sky_top) and m._sky_mat.sky_horizon_color.is_equal_approx(m._base_sky_horizon) and m.world_env.environment.fog_light_color.is_equal_approx(m._base_fog_color), "E2E Sprint 62/63 KEY_H exit must reset photo mood & sky/fog"): return

	send_key_state.call(KEY_H, true)
	await process_frame
	send_key_state.call(KEY_H, false)
	await process_frame
	send_key_state.call(KEY_U, true)
	await process_frame
	send_key_state.call(KEY_U, false)
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	if not Helpers.check(self, m.hud_visible and m.photo_mood_idx == 0 and m.sun.light_color.is_equal_approx(m._base_sun_color) and is_equal_approx(m.sun.light_energy, m._base_sun_energy) and m.world_env.environment.ambient_light_color.is_equal_approx(m._base_ambient_color) and m._sky_mat.sky_top_color.is_equal_approx(m._base_sky_top) and m._sky_mat.sky_horizon_color.is_equal_approx(m._base_sky_horizon) and m.world_env.environment.fog_light_color.is_equal_approx(m._base_fog_color), "E2E Sprint 62/63 KEY_F5 must reset photo mood & sky/fog"): return

	# Sprint 64: Boss Phase 2 Telegraph & Enrage Aura E2E
	var b64_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	if not Helpers.check(self, is_instance_valid(m.enemies.boss_aura) and not m.enemies.boss_aura.visible, "E2E Sprint 64 boss_aura must start hidden"): return
	b64_e2e["hp"] = float(b64_e2e["max_hp"]) * 0.60
	m.enemies._damage_enemy(b64_e2e, float(b64_e2e["max_hp"]) * 0.25, Vector2(0, -1), 0.0, false, 0.0)
	b64_e2e["state"] = "aoe_windup"
	b64_e2e["state_t"] = 0.55
	b64_e2e["hit_pending"] = false
	m.enemies.update_enemies(0.1, b64_e2e["pos"])
	if not Helpers.check(self, m.enemies.boss_aura.visible and m.enemies.boss_ring.visible and m.enemies._boss_ring_mat.emission_enabled, "E2E Sprint 64 Phase 2 must show boss_aura and emissive Phase 2 boss_ring telegraph"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	if not Helpers.check(self, not m.enemies.boss_aura.visible and not m.enemies.boss_ring.visible, "E2E Sprint 64 KEY_F5 must reset boss_aura and boss_ring"): return

	# Sprint 65: Enemy Ranged Kunai Aim Telegraph E2E
	var r65_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x.get("kind", "") == "ranged" and not x["dead"])[0]
	m.enemies.clear_projectiles()
	r65_e2e["pos"] = m.char_pos + Vector3(0.0, 0.0, -7.5)
	r65_e2e["node"].position = r65_e2e["pos"]
	r65_e2e["state"] = "chase"
	r65_e2e["shuriken_cd"] = 0.0
	m.enemies.update_enemies(0.016, m.char_pos)
	var kt65_e2e_idx: int = int(r65_e2e.get("telegraph_idx", -1))
	if not Helpers.check(self, r65_e2e["state"] == "kunai_windup" and kt65_e2e_idx >= 0 and m.enemies._kunai_telegraphs[kt65_e2e_idx]["node"].visible, "E2E Sprint 65 ranged enemy must show kunai aim telegraph on windup"): return
	m.enemies.update_enemies(0.24, m.char_pos)
	if not Helpers.check(self, m.enemies._kunai_telegraphs[kt65_e2e_idx]["mat"].emission_energy_multiplier > 2.5, "E2E Sprint 65 late windup telegraph must glow brighter"): return
	m.enemies.update_enemies(0.14, m.char_pos)
	if not Helpers.check(self, not m.enemies._kunai_telegraphs[kt65_e2e_idx]["node"].visible and m.enemies.enemy_shurikens.size() >= 1, "E2E Sprint 65 throw must hide telegraph and spawn kunai"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	if not Helpers.check(self, m.enemies._kunai_telegraphs.all(func(s): return not bool(s["in_use"]) and not s["node"].visible), "E2E Sprint 65 KEY_F5 must clear/hide all kunai telegraphs"): return

	# Sprint 66: Boss Shuriken Fan Aim Lines & Parry Cue E2E
	var b66_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	m.enemies.clear_projectiles()
	b66_e2e["pos"] = m.char_pos + Vector3(0.0, 0.0, -9.0)
	b66_e2e["node"].position = b66_e2e["pos"]
	b66_e2e["phase2"] = false
	b66_e2e["special_cd"] = 99.0
	b66_e2e["shuriken_cd"] = 0.0
	b66_e2e["state"] = "chase"
	m.enemies.update_enemies(0.016, m.char_pos)
	var b66_e2e_slots: Array = b66_e2e.get("telegraph_slots", [])
	if not Helpers.check(self, b66_e2e["state"] == "kunai_windup" and b66_e2e_slots.size() == 3 and b66_e2e_slots.all(func(idx): return m.enemies._kunai_telegraphs[int(idx)]["node"].visible), "E2E Sprint 66 boss fan windup must show 3 aim lines"): return
	m.enemies.update_enemies(0.32, m.char_pos)
	if not Helpers.check(self, bool(b66_e2e.get("cue_played", false)) and m.enemies._kunai_telegraphs[int(b66_e2e_slots[0])]["mat"].emission_energy_multiplier > 2.5, "E2E Sprint 66 boss late windup must trigger cue_played and brighten"): return
	m.enemies.update_enemies(0.12, m.char_pos)
	if not Helpers.check(self, b66_e2e.get("telegraph_slots", []).is_empty() and m.enemies.enemy_shurikens.size() >= 3 and m.enemies._kunai_telegraphs.all(func(s): return not s["node"].visible), "E2E Sprint 66 boss throw must hide fan lines and spawn 3 shurikens"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	if not Helpers.check(self, m.enemies._kunai_telegraphs.all(func(s): return not bool(s["in_use"]) and not s["node"].visible), "E2E Sprint 66 KEY_F5 must clear/hide all telegraphs"): return

	# Sprint 67: Boss Phase 2 5-Way Fan & Parry Deflect Counter E2E
	var b67_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	m.enemies.clear_projectiles()
	b67_e2e["pos"] = m.char_pos + Vector3(0.0, 0.0, -9.0)
	b67_e2e["node"].position = b67_e2e["pos"]
	b67_e2e["phase2"] = true
	b67_e2e["special_cd"] = 99.0
	b67_e2e["shuriken_cd"] = 0.0
	b67_e2e["state"] = "chase"
	m.enemies.update_enemies(0.016, m.char_pos)
	var b67_e2e_slots: Array = b67_e2e.get("telegraph_slots", [])
	if not Helpers.check(self, b67_e2e["state"] == "kunai_windup" and b67_e2e_slots.size() == 5, "E2E Sprint 67 Phase 2 boss windup must show 5-way fan telegraph"): return
	m.enemies.update_enemies(0.44, m.char_pos)
	if not Helpers.check(self, m.enemies.enemy_shurikens.size() >= 5, "E2E Sprint 67 Phase 2 boss throw must spawn 5 shurikens"): return

	# Real KEY_B Perfect Parry deflects incoming center shuriken back into Boss
	m.enemies.clear_projectiles()
	b67_e2e["hp"] = 300.0; b67_e2e["max_hp"] = 300.0; b67_e2e["stance"] = 100.0; b67_e2e["stance_grace_t"] = 0.0
	m.enemies._spawn_enemy_projectile(b67_e2e["pos"], Vector2(0, 1), false, b67_e2e)
	var sh67_e2e: Dictionary = m.enemies.enemy_shurikens[0]
	var dir67_e2e: Vector2 = sh67_e2e["dir"]
	var spd67_e2e: float = float(sh67_e2e["speed"])
	m.dash_timer = 0.0; m.rasengan_state = 0; m.invuln_t = 0.0
	send_key_state.call(KEY_B, true)
	await process_frame
	sh67_e2e["node"].position = m.char_pos + Vector3(0.0, 0.9, -0.1)
	var hp67_e2e_pre: float = float(b67_e2e["hp"])
	var st67_e2e_pre: float = float(b67_e2e["stance"])
	m.enemies._update_shurikens(0.01, m.char_pos)
	if not Helpers.check(self, bool(sh67_e2e.get("deflected", false)) and (sh67_e2e["dir"] as Vector2).is_equal_approx(-dir67_e2e) and absf(float(sh67_e2e["speed"]) - spd67_e2e * 1.45) < 0.01, "E2E Sprint 67 KEY_B Perfect Parry must deflect shuriken back at 1.45x speed"): return
	sh67_e2e["node"].position = (b67_e2e["pos"] as Vector3) + Vector3(0.0, 0.95, 0.2)
	m.enemies._update_shurikens(0.01, m.char_pos)
	if not Helpers.check(self, float(b67_e2e["hp"]) < hp67_e2e_pre and float(b67_e2e["stance"]) < st67_e2e_pre and m.enemies.enemy_shurikens.is_empty(), "E2E Sprint 67 deflected shuriken must damage Boss HP + stance and clean up"): return
	send_key_state.call(KEY_B, false)
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	if not Helpers.check(self, m.enemies.enemy_shurikens.is_empty(), "E2E Sprint 67 KEY_F5 must leave zero projectiles"): return

	# Sprint 68: Multi-Projectile Parry Chain & Deflect SFX E2E
	var b68_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	m.enemies.clear_projectiles()
	b68_e2e["pos"] = m.char_pos + Vector3(0.0, 0.0, -9.0)
	b68_e2e["node"].position = b68_e2e["pos"]
	b68_e2e["phase2"] = true; b68_e2e["special_cd"] = 99.0; b68_e2e["shuriken_cd"] = 99.0; b68_e2e["state"] = "chase"
	b68_e2e["hp"] = 300.0; b68_e2e["max_hp"] = 300.0; b68_e2e["stance"] = 100.0; b68_e2e["stance_grace_t"] = 0.0
	m.enemies._spawn_boss_shurikens(b68_e2e["pos"], Vector2(0, 1), b68_e2e)
	var deflect_e2e68 := []
	var cb68_e2e := func(_pos: Vector3, cnt: int): deflect_e2e68.append(cnt)
	m.enemies.projectile_deflected.connect(cb68_e2e)
	m.ck = 50.0; m.max_ck = 140.0; m.parry_streak = 0; m.parry_streak_t = 0.0
	m.dash_timer = 0.0; m.rasengan_state = 0; m.invuln_t = 0.0
	send_key_state.call(KEY_B, true)
	await process_frame
	m.ck = 50.0; m.max_ck = 140.0; m.parry_streak = 0; m.parry_streak_t = 0.0
	var parry_pt68_e2e: Vector3 = (m.char_pos as Vector3) + Vector3(0.0, 0.9, -0.1)
	m.enemies.enemy_shurikens[1]["node"].position = parry_pt68_e2e + Vector3(-0.4, 0.0, 0.0)
	m.enemies.enemy_shurikens[2]["node"].position = parry_pt68_e2e
	m.enemies.enemy_shurikens[3]["node"].position = parry_pt68_e2e + Vector3(0.4, 0.0, 0.0)
	m.enemies.enemy_shurikens[0]["node"].position = parry_pt68_e2e + Vector3(0.0, 0.0, -2.2)
	m.enemies.enemy_shurikens[4]["node"].position = parry_pt68_e2e + Vector3(0.0, 0.0, -2.6)
	m.enemies._update_shurikens(0.01, m.char_pos)
	m.enemies.projectile_deflected.disconnect(cb68_e2e)
	if not Helpers.check(self, deflect_e2e68.size() == 1 and int(deflect_e2e68[0]) == 3 and absf(m.ck - 65.0) < 0.05, "E2E Sprint 68 KEY_B must chain-deflect 3 inner shurikens once with +15 CK (events=%s ck=%s)" % [str(deflect_e2e68), str(m.ck)]): return
	if not Helpers.check(self, bool(m.enemies.enemy_shurikens[1]["deflected"]) and bool(m.enemies.enemy_shurikens[2]["deflected"]) and bool(m.enemies.enemy_shurikens[3]["deflected"]) and not bool(m.enemies.enemy_shurikens[0]["deflected"]) and not bool(m.enemies.enemy_shurikens[4]["deflected"]), "E2E Sprint 68 must deflect 3 within 1.4m and leave 2 outer undeflected"): return
	var hp68_e2e_pre: float = float(b68_e2e["hp"])
	var st68_e2e_pre: float = float(b68_e2e["stance"])
	for idx in [1, 2, 3]:
		m.enemies.enemy_shurikens[idx]["node"].position = (b68_e2e["pos"] as Vector3) + Vector3(0.0, 0.95, 0.2)
	m.enemies._update_shurikens(0.01, m.char_pos)
	if not Helpers.check(self, absf(float(b68_e2e["hp"]) - (hp68_e2e_pre - 19.8 * 3.0)) < 0.05 and absf(float(b68_e2e["stance"]) - maxf(0.0, st68_e2e_pre - 24.0 * 3.0)) < 0.05 and m.enemies.enemy_shurikens.size() == 2, "E2E Sprint 68 3 deflected shurikens must stack damage/stance and clean up"): return
	send_key_state.call(KEY_B, false)
	await process_frame
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	if not Helpers.check(self, m.enemies.enemy_shurikens.is_empty(), "E2E Sprint 68 KEY_F5 must leave zero projectiles"): return

	# 72. Sprint 69: Boss Stance Break Punish Window & Single-Use Finisher Multiplier + KEY_F5 cleanup
	var b69_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b69_e2e["hp"] = 500.0; b69_e2e["max_hp"] = 500.0; b69_e2e["stance"] = 20.0; b69_e2e["stance_grace_t"] = 0.0
	m.char_pos = (b69_e2e["pos"] as Vector3) + Vector3(0.0, 0.0, 1.8)
	m.facing_dir = Vector2(0.0, -1.0)
	m.pause_menu.set_language("en")
	m.hitstop_t = 0.0
	var fin_e2e69 := []
	var cb69_e2e := func(_pos: Vector3, dmg: float, _is_deep: bool = false): fin_e2e69.append(dmg)
	m.enemies.stance_finisher_landed.connect(cb69_e2e)
	m.enemies.apply_melee_hit(m.char_pos, Vector2(0.0, -1.0), 3.0, 20.0, 4.0, true, 32.0)
	if not Helpers.check(self, float(b69_e2e["broken_t"]) > 2.5 and bool(b69_e2e.get("finisher_ready", false)) and m.hitstop_t > 0.0, "E2E Sprint 69 stance break must set broken_t, finisher_ready, and hitstop"): return
	m._update_hud()
	if not Helpers.check(self, "STAGGERED · PUNISH!" in m.rpg_hud.boss_stance_label.text, "E2E Sprint 69 EN HUD must show STAGGERED · PUNISH!"): return
	m.pause_menu.set_language("vi")
	m._update_hud()
	if not Helpers.check(self, "CHOÁNG · KẾT LIỄU!" in m.rpg_hud.boss_stance_label.text, "E2E Sprint 69 VI HUD must show CHOÁNG · KẾT LIỄU!"): return
	var hp69_e2e_1: float = float(b69_e2e["hp"])
	m.lv = 1; m.ck = 100.0; m.skill_cds["chidori"] = 0.0
	m.enemies.apply_aoe_hit(b69_e2e["pos"], 3.0, 60.0, 0.0, true, 10.0)
	if not Helpers.check(self, absf((hp69_e2e_1 - float(b69_e2e["hp"])) - 90.0) < 0.05 and fin_e2e69.size() == 1 and not bool(b69_e2e.get("finisher_ready", false)), "E2E Sprint 69 first heavy/skill hit must deal 1.5x (90) and consume finisher_ready"): return
	var hp69_e2e_2: float = float(b69_e2e["hp"])
	m.enemies.apply_aoe_hit(b69_e2e["pos"], 3.0, 60.0, 0.0, true, 10.0)
	m.enemies.stance_finisher_landed.disconnect(cb69_e2e)
	if not Helpers.check(self, absf((hp69_e2e_2 - float(b69_e2e["hp"])) - 60.0) < 0.05 and fin_e2e69.size() == 1, "E2E Sprint 69 second heavy hit must return to 1.0x (60)"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	var b69_after_f5: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	if not Helpers.check(self, float(b69_after_f5.get("broken_t", 0.0)) == 0.0 and not bool(b69_after_f5.get("finisher_ready", false)), "E2E Sprint 69 KEY_F5 must reset broken_t and finisher_ready"): return

	# 73. Sprint 70: Boss Stance Recovery Burst, Floating Text Y-Stacking & KEY_F5 cleanup
	var b70_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b70_e2e["hp"] = 500.0; b70_e2e["max_hp"] = 500.0; b70_e2e["stance"] = 20.0; b70_e2e["stance_grace_t"] = 0.0
	m.char_pos = (b70_e2e["pos"] as Vector3) + Vector3(0.0, 0.0, 1.8)
	m.facing_dir = Vector2(0.0, -1.0)
	m.enemies.apply_melee_hit(m.char_pos, Vector2(0.0, -1.0), 3.0, 20.0, 4.0, true, 32.0)
	var rec70_e2e := []
	var cb70_e2e := func(p: Vector3): rec70_e2e.append(p)
	m.enemies.boss_stance_recovered.connect(cb70_e2e)
	var hp70_e2e: float = m.hp
	m.hurt_vel = Vector3.ZERO
	m.invuln_t = 0.0
	m.hitstop_t = 0.0
	b70_e2e["broken_t"] = 0.005
	for _f70 in 4:
		await process_frame
	m.enemies.boss_stance_recovered.disconnect(cb70_e2e)
	if not Helpers.check(self, rec70_e2e.size() == 1 and absf(m.hp - hp70_e2e) < 0.01 and m.hurt_vel.length() > 1.0, "E2E Sprint 70 broken_t expiry must trigger recovery burst & no-damage pushback"): return
	# Verify Finisher + Phase 2 floating text Y-stacking separation
	b70_e2e["hp"] = 270.0; b70_e2e["max_hp"] = 500.0; b70_e2e["phase2"] = false
	b70_e2e["stance"] = 20.0; b70_e2e["stance_grace_t"] = 0.0
	m.enemies._damage_enemy(b70_e2e, 10.0, Vector2(0.0, -1.0), 0.0, true, 30.0)
	m.enemies.apply_aoe_hit(b70_e2e["pos"], 3.0, 60.0, 0.0, true, 10.0)
	var y_fin70 := -999.0
	var y_p2_70 := -999.0
	for fx70 in m.vfx.fx_items:
		if fx70["type"] == "text" and is_instance_valid(fx70["node"]):
			var txt70: String = (fx70["node"] as Label3D).text
			if "FINISHER!" in txt70 or "KẾT LIỄU!" in txt70:
				y_fin70 = (fx70["node"] as Label3D).position.y
			elif "PHASE 2:" in txt70 or "PHA 2:" in txt70:
				y_p2_70 = (fx70["node"] as Label3D).position.y
	if not Helpers.check(self, y_fin70 > -900.0 and y_p2_70 > -900.0 and absf(y_p2_70 - y_fin70) >= 0.45, "E2E Sprint 70 Finisher and Phase 2 floating texts must be Y-separated"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	var b70_after_f5: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	if not Helpers.check(self, float(b70_after_f5.get("broken_t", 0.0)) == 0.0 and not bool(b70_after_f5.get("finisher_ready", false)), "E2E Sprint 70 KEY_F5 must leave clean boss stance state"): return

	# 74. Sprint 71: Boss Stance Grace Indicator HUD & KEY_F5 cleanup
	var b71_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b71_e2e["hp"] = 500.0; b71_e2e["max_hp"] = 500.0; b71_e2e["stance"] = 20.0; b71_e2e["stance_grace_t"] = 0.0
	m.char_pos = (b71_e2e["pos"] as Vector3) + Vector3(0.0, 0.0, 3.2)
	m.enemies._damage_enemy(b71_e2e, 10.0, Vector2(0.0, -1.0), 0.0, true, 30.0)
	m.hitstop_t = 0.0
	b71_e2e["broken_t"] = 0.005
	for _f71 in 4:
		await process_frame
	var b71_fill := m.rpg_hud.boss_stance_bar.get_theme_stylebox("fill") as StyleBoxFlat
	m.pause_menu.set_language("en")
	m._update_hud()
	if not Helpers.check(self, float(b71_e2e.get("stance_grace_t", 0.0)) > 0.0 and "GRACE (" in m.rpg_hud.boss_stance_label.text and b71_fill != null and b71_fill.bg_color.is_equal_approx(Color(0.75, 0.80, 0.88)), "E2E Sprint 71 EN Boss HUD must show GRACE and silver fill after recovery"): return
	m.pause_menu.set_language("vi")
	m._update_hud()
	if not Helpers.check(self, "MIỄN NHIỄM (" in m.rpg_hud.boss_stance_label.text, "E2E Sprint 71 VI Boss HUD must show MIỄN NHIỄM after recovery"): return
	b71_e2e["stance_grace_t"] = 0.0
	m._update_hud()
	if not Helpers.check(self, not ("MIỄN NHIỄM" in m.rpg_hud.boss_stance_label.text) and b71_fill != null and b71_fill.bg_color.is_equal_approx(Color(1.0, 0.82, 0.18)), "E2E Sprint 71 grace expiry must restore yellow stance bar"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	var b71_after_f5: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	if not Helpers.check(self, float(b71_after_f5.get("stance_grace_t", 0.0)) == 0.0, "E2E Sprint 71 KEY_F5 must reset stance_grace_t"): return

	# 75. Sprint 72: 3D Overhead Boss Stance Bar Grace Tint & KEY_F5 cleanup
	var b72_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b72_e2e["hp"] = 500.0; b72_e2e["max_hp"] = 500.0; b72_e2e["stance"] = 20.0; b72_e2e["stance_grace_t"] = 0.0
	m.char_pos = (b72_e2e["pos"] as Vector3) + Vector3(0.0, 0.0, 3.2)
	m.enemies._damage_enemy(b72_e2e, 10.0, Vector2(0.0, -1.0), 0.0, true, 30.0)
	m.hitstop_t = 0.0
	b72_e2e["broken_t"] = 0.005
	for _f72 in 4:
		await process_frame
	var b72_smat := b72_e2e.get("stance_mat") as StandardMaterial3D
	var b72_tag := b72_e2e.get("tag") as Label3D
	m.pause_menu.set_language("en")
	if not Helpers.check(self, b72_smat != null and b72_smat.albedo_color.is_equal_approx(Color(0.75, 0.80, 0.88)) and b72_tag != null and "[GRACE]" in b72_tag.text, "E2E Sprint 72 EN 3D stance_mat must turn silver and tag show [GRACE] after recovery"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, b72_tag != null and "[MIỄN NHIỄM]" in b72_tag.text, "E2E Sprint 72 VI 3D tag must show [MIỄN NHIỄM] after recovery"): return
	b72_e2e["stance_grace_t"] = 0.0
	await process_frame
	if not Helpers.check(self, b72_smat.albedo_color.is_equal_approx(Color(1.0, 0.82, 0.18)) and not ("MIỄN NHIỄM" in b72_tag.text), "E2E Sprint 72 grace expiry must restore gold 3D stance_mat"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	var b72_after_f5: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	var b72_smat_f5 := b72_after_f5.get("stance_mat") as StandardMaterial3D
	if not Helpers.check(self, b72_smat_f5 != null and b72_smat_f5.albedo_color.is_equal_approx(Color(1.0, 0.82, 0.18)), "E2E Sprint 72 KEY_F5 must restore gold 3D stance_mat"): return

	# 76. Sprint 73: Boss Stance Grace End Cue & Pulse E2E & KEY_F5 cleanup
	var b73_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	var vuln73_e2e: Array = []
	var cb73_e2e := func(p: Vector3): vuln73_e2e.append(p)
	m.enemies.boss_stance_vulnerable.connect(cb73_e2e)
	b73_e2e["hp"] = 500.0; b73_e2e["max_hp"] = 500.0; b73_e2e["stance"] = 20.0; b73_e2e["broken_t"] = 0.0; b73_e2e["stance_grace_t"] = 0.22; b73_e2e["stance_flash_t"] = 0.0
	m.char_pos = (b73_e2e["pos"] as Vector3) + Vector3(0.0, 0.0, 3.2)
	await process_frame
	m._update_hud()
	var b73_smat := b73_e2e.get("stance_mat") as StandardMaterial3D
	var b73_fill := m.rpg_hud.boss_stance_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if not Helpers.check(self, b73_smat != null and b73_smat.albedo_color.r > 0.76 and b73_fill != null and b73_fill.bg_color.r > 0.76, "E2E Sprint 73 grace <= 0.4s must pulse 3D stance_mat and 2D boss_stance_bar"): return
	b73_e2e["stance_grace_t"] = 0.01
	for _f73 in 3:
		await process_frame
	m.pause_menu.set_language("en")
	m._update_hud()
	if not Helpers.check(self, vuln73_e2e.size() == 1 and float(b73_e2e.get("stance_flash_t", 0.0)) > 0.0 and "VULNERABLE!" in m.rpg_hud.boss_stance_label.text, "E2E Sprint 73 grace expiry must emit boss_stance_vulnerable and show VULNERABLE! flash"): return
	m.enemies.boss_stance_vulnerable.disconnect(cb73_e2e)
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	var b73_after_f5: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	var b73_smat_f5 := b73_after_f5.get("stance_mat") as StandardMaterial3D
	if not Helpers.check(self, float(b73_after_f5.get("stance_grace_t", 0.0)) == 0.0 and float(b73_after_f5.get("stance_flash_t", 0.0)) == 0.0 and b73_smat_f5 != null and b73_smat_f5.albedo_color.is_equal_approx(Color(1.0, 0.82, 0.18)), "E2E Sprint 73 KEY_F5 must reset grace/flash and restore gold stance_mat"): return

	# 77. Sprint 74: Boss Stance Vulnerable 3D Tag Flash & Yellow boss_ring E2E & KEY_F5 cleanup
	var b74_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	var tag74_e2e := b74_e2e.get("tag") as Label3D
	b74_e2e["hp"] = 500.0; b74_e2e["max_hp"] = 500.0; b74_e2e["stance"] = 20.0; b74_e2e["broken_t"] = 0.0; b74_e2e["stance_grace_t"] = 0.01; b74_e2e["stance_flash_t"] = 0.0; b74_e2e["state"] = "chase"
	m.char_pos = (b74_e2e["pos"] as Vector3) + Vector3(0.0, 0.0, 4.0)
	m.pause_menu.set_language("en")
	for _f74 in 3:
		await process_frame
	if not Helpers.check(self, float(b74_e2e.get("stance_flash_t", 0.0)) > 0.0 and tag74_e2e != null and "[VULNERABLE!]" in tag74_e2e.text and m.enemies.boss_ring.visible and m.enemies._boss_ring_mat.albedo_color.g > 0.85, "E2E Sprint 74 grace expiry must show [VULNERABLE!] on 3D tag and yellow boss_ring"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	var b74_after_f5: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	var tag74_f5 := b74_after_f5.get("tag") as Label3D
	if not Helpers.check(self, float(b74_after_f5.get("stance_flash_t", 0.0)) == 0.0 and not m.enemies.boss_ring.visible and tag74_f5 != null and not ("VULNERABLE!" in tag74_f5.text), "E2E Sprint 74 KEY_F5 must clear 3D tag flash and hide boss_ring"): return

	# 78. Sprint 75: Boss Phase 2 Tighter Stance Grace (1.0s) & 3D Bar Pulse E2E & KEY_F5 cleanup
	var b75_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	var sbar75_e2e := b75_e2e.get("stance_bar") as MeshInstance3D
	b75_e2e["hp"] = 180.0; b75_e2e["max_hp"] = 500.0; b75_e2e["phase2"] = true
	b75_e2e["stance"] = 20.0; b75_e2e["broken_t"] = 0.001; b75_e2e["stance_grace_t"] = 0.0; b75_e2e["stance_flash_t"] = 0.0; b75_e2e["state"] = "stance_broken"
	m.char_pos = (b75_e2e["pos"] as Vector3) + Vector3(0.0, 0.0, 4.0)
	for _f75a in 4:
		await process_frame
	var gt75 := float(b75_e2e.get("stance_grace_t", 0.0))
	if not Helpers.check(self, gt75 > 0.80 and gt75 <= m.enemies.BOSS_STANCE_GRACE_P2_DUR, "E2E Sprint 75 Phase 2 recovery must apply tighter 1.0s stance_grace_t"): return
	b75_e2e["stance_grace_t"] = 0.001
	for _f75b in 4:
		await process_frame
	if not Helpers.check(self, float(b75_e2e.get("stance_flash_t", 0.0)) > 0.0 and sbar75_e2e != null and sbar75_e2e.scale.y > 1.15, "E2E Sprint 75 grace expiry must pulse 3D stance_bar.scale.y"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	var b75_after_f5: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	var sbar75_f5 := b75_after_f5.get("stance_bar") as MeshInstance3D
	if not Helpers.check(self, float(b75_after_f5.get("stance_grace_t", 0.0)) == 0.0 and float(b75_after_f5.get("stance_flash_t", 0.0)) == 0.0 and sbar75_f5 != null and is_equal_approx(sbar75_f5.scale.y, 1.0), "E2E Sprint 75 KEY_F5 must reset grace/flash and restore stance_bar.scale.y = 1.0"): return

	# 79. Sprint 76: Boss Phase 2 Stance Regen Pressure & HUD Label E2E & KEY_F5 cleanup
	var b76_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b76_e2e["hp"] = 180.0; b76_e2e["max_hp"] = 500.0; b76_e2e["phase2"] = true
	b76_e2e["stance"] = 40.0; b76_e2e["broken_t"] = 0.0; b76_e2e["stance_grace_t"] = 0.0; b76_e2e["stance_flash_t"] = 0.0; b76_e2e["stance_regen_delay"] = 0.0; b76_e2e["state"] = "chase"
	m.char_pos = (b76_e2e["pos"] as Vector3) + Vector3(0.0, 0.0, 4.0)
	for _f76 in 3:
		await process_frame
	m.pause_menu.set_language("en")
	m._update_hud()
	var b76_fill := m.rpg_hud.boss_stance_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if not Helpers.check(self, float(b76_e2e["stance"]) > 40.0 and "REGEN · " in m.rpg_hud.boss_stance_label.text and b76_fill != null and b76_fill.bg_color.is_equal_approx(Color(1.0, 0.72, 0.16)), "E2E Sprint 76 EN Boss Phase 2 regen must advance stance and show REGEN label + warm amber fill"): return
	m.pause_menu.set_language("vi")
	m._update_hud()
	if not Helpers.check(self, "HỒI THẾ · " in m.rpg_hud.boss_stance_label.text, "E2E Sprint 76 VI Boss Phase 2 regen must show HỒI THẾ label"): return
	m.enemies._damage_enemy(b76_e2e, 5.0, Vector2(0, -1), 0.0, false, 5.0)
	m._update_hud()
	if not Helpers.check(self, float(b76_e2e.get("stance_regen_delay", 0.0)) > 0.0 and not ("HỒI THẾ" in m.rpg_hud.boss_stance_label.text), "E2E Sprint 76 hit must clear HỒI THẾ label and set stance_regen_delay"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	var b76_after_f5: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	if not Helpers.check(self, float(b76_after_f5.get("stance_regen_delay", 0.0)) == 0.0 and not bool(b76_after_f5.get("phase2", false)), "E2E Sprint 76 KEY_F5 must reset stance_regen_delay and phase2"): return

	# 80. Sprint 77: Boss Phase 2 Stance Regen 3D Cue E2E & KEY_F5 cleanup
	var b77_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b77_e2e["hp"] = 180.0; b77_e2e["max_hp"] = 500.0; b77_e2e["phase2"] = true
	b77_e2e["stance"] = 40.0; b77_e2e["broken_t"] = 0.0; b77_e2e["stance_grace_t"] = 0.0; b77_e2e["stance_flash_t"] = 0.0; b77_e2e["stance_regen_delay"] = 0.0; b77_e2e["state"] = "chase"
	m.pause_menu.set_language("en")
	for _f77 in 2:
		await process_frame
	var tag77_e2e := b77_e2e.get("tag") as Label3D
	var smat77_e2e := b77_e2e.get("stance_mat") as StandardMaterial3D
	if not Helpers.check(self, tag77_e2e != null and "[PHASE 2 · REGEN]" in tag77_e2e.text and smat77_e2e != null and smat77_e2e.albedo_color.g < 0.78, "E2E Sprint 77 EN must show 3D [PHASE 2 · REGEN] and warm amber stance_mat"): return
	m.pause_menu.set_language("vi")
	await process_frame
	if not Helpers.check(self, "[PHA 2 · HỒI THẾ]" in tag77_e2e.text, "E2E Sprint 77 VI must show 3D [PHA 2 · HỒI THẾ]"): return
	m.enemies._damage_enemy(b77_e2e, 5.0, Vector2(0, -1), 0.0, false, 5.0)
	await process_frame
	if not Helpers.check(self, "[PHA 2]" in tag77_e2e.text and not ("HỒI THẾ" in tag77_e2e.text) and smat77_e2e.albedo_color.is_equal_approx(Color(1.0, 0.82, 0.18)), "E2E Sprint 77 hit must restore [PHA 2] tag and normal gold stance_mat"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	var b77_after_f5: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	var tag77_f5 := b77_after_f5.get("tag") as Label3D
	var smat77_f5 := b77_after_f5.get("stance_mat") as StandardMaterial3D
	if not Helpers.check(self, tag77_f5 != null and not ("HỒI THẾ" in tag77_f5.text) and not ("REGEN" in tag77_f5.text) and smat77_f5 != null and smat77_f5.albedo_color.is_equal_approx(Color(1.0, 0.82, 0.18)), "E2E Sprint 77 KEY_F5 must restore normal gold stance_mat and clean 3D tag"): return

	# 81. Sprint 78: Boss Phase 2 Stance Regen Interrupt Cue E2E & KEY_F5 cleanup
	var b78_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b78_e2e["hp"] = 180.0; b78_e2e["max_hp"] = 500.0; b78_e2e["phase2"] = true
	b78_e2e["stance"] = 40.0; b78_e2e["broken_t"] = 0.0; b78_e2e["stance_grace_t"] = 0.0; b78_e2e["stance_flash_t"] = 0.0; b78_e2e["stance_regen_delay"] = 0.0; b78_e2e["state"] = "chase"
	var ri78_e2e: Array = []
	var cb78_e2e := func(pos: Vector3): ri78_e2e.append(pos)
	m.enemies.boss_regen_interrupted.connect(cb78_e2e)
	m.enemies._damage_enemy(b78_e2e, 5.0, Vector2(0, -1), 0.0, false, 10.0)
	await process_frame
	if not Helpers.check(self, ri78_e2e.size() == 1 and is_equal_approx(float(b78_e2e["stance"]), 26.0) and float(b78_e2e.get("stance_regen_delay", 0.0)) > 0.0, "E2E Sprint 78 hit during Phase 2 regen must emit boss_regen_interrupted, deal +4 bonus stance chip, and reset stance_regen_delay"): return
	m.enemies._damage_enemy(b78_e2e, 5.0, Vector2(0, -1), 0.0, false, 10.0)
	m.enemies.boss_regen_interrupted.disconnect(cb78_e2e)
	if not Helpers.check(self, ri78_e2e.size() == 1 and is_equal_approx(float(b78_e2e["stance"]), 16.0), "E2E Sprint 78 consecutive 2nd hit must not double-trigger boss_regen_interrupted"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	var b78_after_f5: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	if not Helpers.check(self, float(b78_after_f5.get("stance_regen_delay", 0.0)) == 0.0 and not bool(b78_after_f5.get("phase2", false)), "E2E Sprint 78 KEY_F5 must reset stance_regen_delay and phase2"): return

	# 82. Sprint 79: Boss Phase 2 Stance Regen Stalled HUD Cue E2E & KEY_F5 cleanup
	var b79_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b79_e2e["hp"] = 180.0; b79_e2e["max_hp"] = 500.0; b79_e2e["phase2"] = true
	b79_e2e["stance"] = 40.0; b79_e2e["broken_t"] = 0.0; b79_e2e["stance_grace_t"] = 0.0; b79_e2e["stance_flash_t"] = 0.0; b79_e2e["stance_regen_delay"] = 0.0; b79_e2e["state"] = "chase"
	m.char_pos = (b79_e2e["pos"] as Vector3) + Vector3(0.0, 0.0, 4.0)
	m.enemies._damage_enemy(b79_e2e, 5.0, Vector2(0, -1), 0.0, false, 10.0)
	m.pause_menu.set_language("en")
	m._update_hud()
	if not Helpers.check(self, "ENRAGE · STALLED (" in m.rpg_hud.boss_stance_label.text, "E2E Sprint 79 EN hit during Phase 2 regen must show ENRAGE · STALLED (X.Xs)"): return
	m.pause_menu.set_language("vi")
	m._update_hud()
	if not Helpers.check(self, "CUỒNG NỘ · KHỰNG (" in m.rpg_hud.boss_stance_label.text, "E2E Sprint 79 VI hit during Phase 2 regen must show CUỒNG NỘ · KHỰNG (X.Xs)"): return
	b79_e2e["stance_regen_delay"] = 0.0; b79_e2e["state"] = "chase"
	m._update_hud()
	if not Helpers.check(self, "CUỒNG NỘ · HỒI THẾ · " in m.rpg_hud.boss_stance_label.text and not ("KHỰNG" in m.rpg_hud.boss_stance_label.text), "E2E Sprint 79 HUD must switch to HỒI THẾ when stance_regen_delay <= 0"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	var b79_after_f5: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	if not Helpers.check(self, float(b79_after_f5.get("stance_regen_delay", 0.0)) == 0.0 and not bool(b79_after_f5.get("phase2", false)) and not ("KHỰNG" in m.rpg_hud.boss_stance_label.text) and not ("STALLED" in m.rpg_hud.boss_stance_label.text), "E2E Sprint 79 KEY_F5 must reset stance_regen_delay, phase2, and clear STALLED/KHỰNG"): return

	# 83. Sprint 80: Boss Phase 2 Parry Stance-Delay Extension E2E & KEY_F5 cleanup
	var b80_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b80_e2e["hp"] = 180.0; b80_e2e["max_hp"] = 500.0; b80_e2e["phase2"] = true
	b80_e2e["stance"] = 95.0; b80_e2e["broken_t"] = 0.0; b80_e2e["stance_grace_t"] = 0.0; b80_e2e["stance_flash_t"] = 0.0; b80_e2e["stance_regen_delay"] = 0.0; b80_e2e["state"] = "chase"
	var sl80_e2e: Array = []
	var cb80_e2e := func(pos: Vector3): sl80_e2e.append(pos)
	m.enemies.boss_stance_locked.connect(cb80_e2e)
	m.char_pos = (b80_e2e["pos"] as Vector3) + Vector3(0.0, 0.0, 2.0)
	m.enemies.handle_parry(m.char_pos)
	await process_frame
	m.pause_menu.set_language("en")
	m._update_hud()
	if not Helpers.check(self, sl80_e2e.size() == 1 and float(b80_e2e.get("stance_regen_delay", 0.0)) > 1.5 and "ENRAGE · STALLED (" in m.rpg_hud.boss_stance_label.text, "E2E Sprint 80 Phase 2 parry must emit boss_stance_locked, extend stance_regen_delay > 1.5s, and show STALLED"): return
	b80_e2e["stance"] = 95.0
	m.enemies.handle_parry(m.char_pos)
	m.enemies.boss_stance_locked.disconnect(cb80_e2e)
	if not Helpers.check(self, sl80_e2e.size() == 2 and float(b80_e2e.get("stance_regen_delay", 0.0)) <= 2.0, "E2E Sprint 80 2nd parry must clamp stance_regen_delay <= 2.0s"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	var b80_after_f5: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	if not Helpers.check(self, float(b80_after_f5.get("stance_regen_delay", 0.0)) == 0.0 and not bool(b80_after_f5.get("phase2", false)), "E2E Sprint 80 KEY_F5 must reset stance_regen_delay and phase2"): return

	# 84. Sprint 81: Boss Phase 2 Max-Lock Cue & 3D Ice-Cyan Tint E2E & KEY_F5 cleanup
	var b81_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b81_e2e["hp"] = 180.0; b81_e2e["max_hp"] = 500.0; b81_e2e["phase2"] = true
	b81_e2e["stance"] = 60.0; b81_e2e["broken_t"] = 0.0; b81_e2e["stance_grace_t"] = 0.0; b81_e2e["stance_flash_t"] = 0.0; b81_e2e["stance_regen_delay"] = 1.5; b81_e2e["state"] = "chase"
	m.char_pos = (b81_e2e["pos"] as Vector3) + Vector3(0.0, 0.0, 2.0)
	m.enemies.handle_parry(m.char_pos)
	await process_frame
	m.pause_menu.set_language("en")
	m._update_hud()
	var smat81_e2e := b81_e2e.get("stance_mat") as StandardMaterial3D
	var tag81_e2e := b81_e2e.get("tag") as Label3D
	var bs_fill81_e2e := m.rpg_hud.boss_stance_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if not Helpers.check(self, float(b81_e2e.get("stance_regen_delay", 0.0)) >= 1.8 and smat81_e2e != null and smat81_e2e.albedo_color.is_equal_approx(Color(0.55, 0.90, 1.0)) and bs_fill81_e2e != null and bs_fill81_e2e.bg_color.is_equal_approx(Color(0.55, 0.90, 1.0)) and tag81_e2e != null and "[PHASE 2 · MAX LOCK]" in tag81_e2e.text and "ENRAGE · MAX LOCK (" in m.rpg_hud.boss_stance_label.text, "E2E Sprint 81 Phase 2 parry >= 1.8s must show 3D/2D ice-cyan MAX LOCK"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	var b81_after_f5: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	var smat81_after := b81_after_f5.get("stance_mat") as StandardMaterial3D
	m.char_pos = (b81_after_f5["pos"] as Vector3) + Vector3(0.0, 0.0, 2.0)
	m._update_hud()
	var bs_fill81_after := m.rpg_hud.boss_stance_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if not Helpers.check(self, float(b81_after_f5.get("stance_regen_delay", 0.0)) == 0.0 and not bool(b81_after_f5.get("phase2", false)) and smat81_after != null and smat81_after.albedo_color.is_equal_approx(Color(1.0, 0.82, 0.18)) and bs_fill81_after != null and bs_fill81_after.bg_color.is_equal_approx(Color(1.0, 0.82, 0.18)) and not ("MAX LOCK" in m.rpg_hud.boss_stance_label.text) and not ("KHÓA TỐI ĐA" in m.rpg_hud.boss_stance_label.text), "E2E Sprint 81 KEY_F5 must reset stance_regen_delay, phase2, gold tint, and clear MAX LOCK"): return

	# 85. Sprint 82: Boss Phase 2 Max-Lock Break Bonus E2E & KEY_F5 cleanup
	var b82_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b82_e2e["hp"] = 220.0; b82_e2e["max_hp"] = 500.0; b82_e2e["phase2"] = true
	b82_e2e["stance"] = 25.0; b82_e2e["broken_t"] = 0.0; b82_e2e["stance_grace_t"] = 0.0; b82_e2e["stance_flash_t"] = 0.0; b82_e2e["stance_regen_delay"] = 1.9; b82_e2e["state"] = "chase"
	m.pause_menu.set_language("en")
	m.enemies._damage_enemy(b82_e2e, 20.0, b82_e2e["facing"], 0.0, true, 30.0)
	var bt82_e2e := float(b82_e2e.get("broken_t", 0.0))
	await process_frame
	var has_deep_lbl: bool = m.vfx.fx_items.any(func(fx): return fx.get("type", "") == "text" and is_instance_valid(fx.get("node")) and (fx["node"] as Label3D).text == "DEEP BREAK! +0.6s")
	if not Helpers.check(self, is_equal_approx(bt82_e2e, 3.4) and has_deep_lbl, "E2E Sprint 82 MAX LOCK stance break must yield broken_t == 3.4s and DEEP BREAK! +0.6s floating text"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	var b82_after_f5: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	if not Helpers.check(self, float(b82_after_f5.get("broken_t", 0.0)) == 0.0 and float(b82_after_f5.get("stance_regen_delay", 0.0)) == 0.0 and not bool(b82_after_f5.get("phase2", false)), "E2E Sprint 82 KEY_F5 must reset broken_t, stance_regen_delay, and phase2"): return

	# 86. Sprint 83: Deep-Break Finisher Bonus (1.75x), HUD Cue & KEY_F5 cleanup
	var b83_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b83_e2e["hp"] = 400.0; b83_e2e["max_hp"] = 500.0; b83_e2e["phase2"] = true
	b83_e2e["stance"] = 25.0; b83_e2e["broken_t"] = 0.0; b83_e2e["stance_grace_t"] = 0.0; b83_e2e["stance_flash_t"] = 0.0; b83_e2e["stance_regen_delay"] = 1.9; b83_e2e["state"] = "chase"
	m.char_pos = (b83_e2e["pos"] as Vector3) + Vector3(0.0, 0.0, 2.0)
	m.pause_menu.set_language("en")
	m.enemies._damage_enemy(b83_e2e, 20.0, b83_e2e["facing"], 0.0, true, 30.0)
	m._update_hud()
	if not Helpers.check(self, bool(b83_e2e.get("deep_broken", false)) and "DEEP BREAK · PUNISH!" in m.rpg_hud.boss_stance_label.text, "E2E Sprint 83 EN Boss HUD must show DEEP BREAK · PUNISH!"): return
	var hp83_e2e_1 := float(b83_e2e["hp"])
	m.enemies._damage_enemy(b83_e2e, 40.0, b83_e2e["facing"], 0.0, true, 10.0)
	await process_frame
	var has_deep_fin_lbl: bool = m.vfx.fx_items.any(func(fx): return fx.get("type", "") == "text" and is_instance_valid(fx.get("node")) and "DEEP FINISHER! -70" in (fx["node"] as Label3D).text)
	if not Helpers.check(self, absf((hp83_e2e_1 - float(b83_e2e["hp"])) - 70.0) < 0.05 and has_deep_fin_lbl and not bool(b83_e2e.get("finisher_ready", false)), "E2E Sprint 83 Deep-Break Finisher must deal 1.75x (70) and show DEEP FINISHER! -70"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	var b83_after_f5: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	if not Helpers.check(self, not bool(b83_after_f5.get("deep_broken", false)) and float(b83_after_f5.get("broken_t", 0.0)) == 0.0 and not bool(b83_after_f5.get("phase2", false)), "E2E Sprint 83 KEY_F5 must reset deep_broken, broken_t, and phase2"): return

	# 87. Sprint 84: Deep-Break Finisher Chakra Surge (+20 CK clamped), Impact Polish & KEY_F5 cleanup
	var b84_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b84_e2e["hp"] = 400.0; b84_e2e["max_hp"] = 500.0; b84_e2e["phase2"] = true
	b84_e2e["stance"] = 25.0; b84_e2e["broken_t"] = 0.0; b84_e2e["stance_grace_t"] = 0.0; b84_e2e["stance_flash_t"] = 0.0; b84_e2e["stance_regen_delay"] = 1.9; b84_e2e["state"] = "chase"
	m.char_pos = (b84_e2e["pos"] as Vector3) + Vector3(0.0, 0.0, 2.0)
	m.pause_menu.set_language("en")
	m.combat_shake = true; m.hitstop_t = 0.0; m.cam_shake = 0.0; m.combo_hits = 0
	m.max_ck = 130.0; m.ck = 100.0
	m.enemies._damage_enemy(b84_e2e, 20.0, b84_e2e["facing"], 0.0, true, 30.0)
	m.enemies._damage_enemy(b84_e2e, 40.0, b84_e2e["facing"], 0.0, true, 10.0)
	if not Helpers.check(self, is_equal_approx(m.ck, 120.0) and m.hitstop_t >= 0.11 and m.cam_shake >= 0.46, "E2E Sprint 84 Deep-Break Finisher must grant +20 CK (100 -> 120) and trigger 0.46/0.11 impact FX"): return
	await process_frame
	var has_surge_lbl: bool = m.vfx.fx_items.any(func(fx): return fx.get("type", "") == "text" and is_instance_valid(fx.get("node")) and (fx["node"] as Label3D).text == "DEEP FINISHER! -70\n+20 CK")
	if not Helpers.check(self, has_surge_lbl, "E2E Sprint 84 Deep-Break Finisher must show +20 CK label"): return
	m.ck = 125.0
	b84_e2e["finisher_ready"] = true
	m.enemies._damage_enemy(b84_e2e, 40.0, b84_e2e["facing"], 0.0, true, 10.0)
	if not Helpers.check(self, is_equal_approx(m.ck, 130.0), "E2E Sprint 84 Deep-Break Finisher +20 CK must clamp to max_ck (130)"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	var b84_after_f5: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	if not Helpers.check(self, not bool(b84_after_f5.get("deep_broken", false)) and float(b84_after_f5.get("broken_t", 0.0)) == 0.0 and not bool(b84_after_f5.get("phase2", false)), "E2E Sprint 84 KEY_F5 must reset deep_broken, broken_t, and phase2"): return

	# 88. Sprint 85: Deep-Break Finisher HUD Toast (EN/VI), Chakra Bar Flash & KEY_F5 cleanup
	var b85_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b85_e2e["hp"] = 400.0; b85_e2e["max_hp"] = 500.0; b85_e2e["phase2"] = true
	b85_e2e["stance"] = 25.0; b85_e2e["broken_t"] = 0.0; b85_e2e["stance_grace_t"] = 0.0; b85_e2e["stance_flash_t"] = 0.0; b85_e2e["stance_regen_delay"] = 1.9; b85_e2e["state"] = "chase"
	m.char_pos = (b85_e2e["pos"] as Vector3) + Vector3(0.0, 0.0, 2.0)
	m.pause_menu.set_language("en")
	m.rpg_hud.reset_ck_flash()
	m.missions.toast_label.text = ""
	m.enemies._damage_enemy(b85_e2e, 20.0, b85_e2e["facing"], 0.0, true, 30.0)
	m.enemies._damage_enemy(b85_e2e, 40.0, b85_e2e["facing"], 0.0, true, 10.0)
	var ck_fill85_e2e := m.rpg_hud.ck_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if not Helpers.check(self, m.rpg_hud._ck_flash_t > 0.0 and ck_fill85_e2e != null and ck_fill85_e2e.bg_color.g > m.rpg_hud.CK_BASE_COLOR.g and m.missions.toast_label.visible and m.missions.toast_label.text == "DEEP FINISHER! +20 CK", "E2E Sprint 85 EN Deep-Break Finisher must flash ck_bar ice-cyan and show EN toast"): return
	m.pause_menu.set_language("vi")
	b85_e2e["finisher_ready"] = true
	m.enemies._damage_enemy(b85_e2e, 40.0, b85_e2e["facing"], 0.0, true, 10.0)
	if not Helpers.check(self, m.missions.toast_label.visible and m.missions.toast_label.text == "KẾT LIỄU SÂU! +20 CK", "E2E Sprint 85 VI Deep-Break Finisher must show VI toast"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.rpg_hud._ck_flash_t, 0.0) and ck_fill85_e2e.bg_color.is_equal_approx(m.rpg_hud.CK_BASE_COLOR), "E2E Sprint 85 KEY_F5 must reset ck_bar flash"): return

	# 89. Sprint 86: Deep-Break Finisher Skill Cooldown Shave, Hotbar Flash, EN/VI Toast & KEY_F5 cleanup
	var b86_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b86_e2e["hp"] = 400.0; b86_e2e["max_hp"] = 500.0; b86_e2e["phase2"] = true
	b86_e2e["stance"] = 25.0; b86_e2e["broken_t"] = 0.0; b86_e2e["stance_grace_t"] = 0.0; b86_e2e["stance_flash_t"] = 0.0; b86_e2e["stance_regen_delay"] = 1.9; b86_e2e["state"] = "chase"
	m.char_pos = (b86_e2e["pos"] as Vector3) + Vector3(0.0, 0.0, 2.0)
	m.pause_menu.set_language("en")
	m.rpg_hud.reset_ck_flash()
	m.missions.toast_label.text = ""
	m.skill_cds["rasengan"] = 2.8; m.skill_cds["clones"] = 0.8; m.skill_cds["chidori"] = 0.0
	m.enemies._damage_enemy(b86_e2e, 20.0, b86_e2e["facing"], 0.0, true, 30.0)
	m.enemies._damage_enemy(b86_e2e, 40.0, b86_e2e["facing"], 0.0, true, 10.0)
	var sb_ras86_e2e := (m.rpg_hud.skill_slots["rasengan"]["panel"] as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
	var sb_clo86_e2e := (m.rpg_hud.skill_slots["clones"]["panel"] as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
	if not Helpers.check(self, is_equal_approx(m.skill_cds["rasengan"], 1.3) and is_equal_approx(m.skill_cds["clones"], 0.0) and ("rasengan" in m.rpg_hud._shaved_slots) and ("clones" in m.rpg_hud._shaved_slots) and not ("chidori" in m.rpg_hud._shaved_slots), "E2E Sprint 86 Deep-Break Finisher must shave active skill CDs by 1.5s and mark shaved slots"): return
	if not Helpers.check(self, sb_ras86_e2e.border_color.is_equal_approx(m.rpg_hud.CK_SURGE_COLOR) and sb_clo86_e2e.border_color.is_equal_approx(m.rpg_hud.CK_SURGE_COLOR) and m.missions.toast_label.visible and m.missions.toast_label.text == "DEEP FINISHER! +20 CK · -1.5s CD", "E2E Sprint 86 EN Deep-Break Finisher must flash shaved hotbar slots and show EN CD shave toast"): return
	m.pause_menu.set_language("vi")
	m.skill_cds["chidori"] = 3.2; m.skill_cds["rasengan"] = 0.0; m.skill_cds["clones"] = 0.0
	b86_e2e["finisher_ready"] = true
	m.enemies._damage_enemy(b86_e2e, 40.0, b86_e2e["facing"], 0.0, true, 10.0)
	if not Helpers.check(self, is_equal_approx(m.skill_cds["chidori"], 1.7) and m.missions.toast_label.visible and m.missions.toast_label.text == "KẾT LIỄU SÂU! +20 CK · -1.5s HỒI CHIÊU", "E2E Sprint 86 VI Deep-Break Finisher must shave Chidori CD and show VI CD shave toast"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	var sb_chi86_e2e := (m.rpg_hud.skill_slots["chidori"]["panel"] as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
	if not Helpers.check(self, is_equal_approx(m.rpg_hud._ck_flash_t, 0.0) and m.rpg_hud._shaved_slots.is_empty() and sb_chi86_e2e.border_color.is_equal_approx(m.rpg_hud.skill_slots["chidori"]["base_border"]) and sb_chi86_e2e.bg_color.is_equal_approx(m.rpg_hud.SLOT_BASE_BG), "E2E Sprint 86 KEY_F5 must reset hotbar slot flash"): return

	# 90. Sprint 87: Deep-Break Finisher 3D Floating Text CD Shave Sync (EN/VI) & KEY_F5 cleanup
	var b87_e2e: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	b87_e2e["hp"] = 400.0; b87_e2e["max_hp"] = 500.0; b87_e2e["phase2"] = true
	b87_e2e["stance"] = 25.0; b87_e2e["broken_t"] = 0.0; b87_e2e["stance_grace_t"] = 0.0; b87_e2e["stance_flash_t"] = 0.0; b87_e2e["stance_regen_delay"] = 1.9; b87_e2e["state"] = "chase"
	m.char_pos = (b87_e2e["pos"] as Vector3) + Vector3(0.0, 0.0, 2.0)
	m.pause_menu.set_language("en")
	m.vfx.cleanup()
	m.skill_cds["rasengan"] = 2.8; m.skill_cds["clones"] = 0.0; m.skill_cds["chidori"] = 0.0
	m.enemies._damage_enemy(b87_e2e, 20.0, b87_e2e["facing"], 0.0, true, 30.0)
	m.enemies._damage_enemy(b87_e2e, 40.0, b87_e2e["facing"], 0.0, true, 10.0)
	var has_87_en_cd: bool = m.vfx.fx_items.any(func(fx): return fx.get("type", "") == "text" and is_instance_valid(fx.get("node")) and (fx["node"] as Label3D).text == "DEEP FINISHER! -70\n+20 CK · -1.5s CD")
	if not Helpers.check(self, has_87_en_cd, "E2E Sprint 87 EN Deep-Break Finisher with shaved CD must show 3D +20 CK · -1.5s CD"): return
	m.vfx.cleanup()
	b87_e2e["finisher_ready"] = true
	m.skill_cds["rasengan"] = 0.0; m.skill_cds["clones"] = 0.0; m.skill_cds["chidori"] = 0.0
	m.enemies._damage_enemy(b87_e2e, 40.0, b87_e2e["facing"], 0.0, true, 10.0)
	var has_87_en_empty: bool = m.vfx.fx_items.any(func(fx): return fx.get("type", "") == "text" and is_instance_valid(fx.get("node")) and (fx["node"] as Label3D).text == "DEEP FINISHER! -70\n+20 CK")
	if not Helpers.check(self, has_87_en_empty, "E2E Sprint 87 EN Deep-Break Finisher with no shaved CD must show 3D +20 CK"): return
	m.pause_menu.set_language("vi")
	m.vfx.cleanup()
	b87_e2e["finisher_ready"] = true
	m.skill_cds["chidori"] = 2.2
	m.enemies._damage_enemy(b87_e2e, 40.0, b87_e2e["facing"], 0.0, true, 10.0)
	var has_87_vi_cd: bool = m.vfx.fx_items.any(func(fx): return fx.get("type", "") == "text" and is_instance_valid(fx.get("node")) and (fx["node"] as Label3D).text == "KẾT LIỄU SÂU! -70\n+20 CK · -1.5s HỒI CHIÊU")
	if not Helpers.check(self, has_87_vi_cd, "E2E Sprint 87 VI Deep-Break Finisher with shaved CD must show 3D +20 CK · -1.5s HỒI CHIÊU"): return
	m.vfx.cleanup()
	b87_e2e["finisher_ready"] = true
	m.skill_cds["chidori"] = 0.0
	m.enemies._damage_enemy(b87_e2e, 40.0, b87_e2e["facing"], 0.0, true, 10.0)
	var has_87_vi_empty: bool = m.vfx.fx_items.any(func(fx): return fx.get("type", "") == "text" and is_instance_valid(fx.get("node")) and (fx["node"] as Label3D).text == "KẾT LIỄU SÂU! -70\n+20 CK")
	if not Helpers.check(self, has_87_vi_empty, "E2E Sprint 87 VI Deep-Break Finisher with no shaved CD must show 3D +20 CK"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	var b87_after_f5: Dictionary = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])[0]
	if not Helpers.check(self, not bool(b87_after_f5.get("deep_broken", false)) and is_equal_approx(m.rpg_hud._ck_flash_t, 0.0) and m.rpg_hud._shaved_slots.is_empty() and is_equal_approx(m.skill_cds["chidori"], 0.0), "E2E Sprint 87 KEY_F5 must reset deep_broken, hotbar flash, and skill CDs"): return
	m.vfx.cleanup()

	# 91. Sprint 88: Chakra Updraft Jump Pads E2E (3-4 pads, launch vel.y >= 17.5, cooldown, EN/VI label, KEY_F5 cleanup)
	if not Helpers.check(self, m._updraft_pads.size() >= 3 and m._updraft_pads.size() <= 4 and m._updraft_mesh != null and m._updraft_mat != null, "E2E Sprint 88 must build 3-4 shared Chakra Updraft pads"): return
	var pad88_e2e: Dictionary = m._updraft_pads[0]
	var pad88_pos: Vector3 = pad88_e2e["pos"]
	var rot0_88: float = (pad88_e2e["node"] as MeshInstance3D).rotation.y
	m.pause_menu.set_language("en")
	m.vfx.cleanup()
	m.char_pos = pad88_pos + Vector3(0.5, 0.0, 0.0)
	m.char_vy = 0.0
	pad88_e2e["cd"] = 0.0
	var trig88_e2e: bool = m._update_updraft_pads(0.05, true)
	var rot1_88: float = (pad88_e2e["node"] as MeshInstance3D).rotation.y
	var has_88_en: bool = m.vfx.fx_items.any(func(fx): return fx.get("type", "") == "text" and is_instance_valid(fx.get("node")) and (fx["node"] as Label3D).text == "WIND UPDRAFT!")
	if not Helpers.check(self, trig88_e2e and m.char_vy >= 17.5 and not is_equal_approx(rot0_88, rot1_88) and has_88_en, "E2E Sprint 88 updraft must launch char_vy >= 17.5, rotate torus, and spawn EN WIND UPDRAFT!"): return
	m.char_vy = 0.0
	if not Helpers.check(self, not m._update_updraft_pads(0.05, true) and is_equal_approx(m.char_vy, 0.0), "E2E Sprint 88 updraft cooldown must block immediate re-trigger"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	if not Helpers.check(self, is_equal_approx(float(m._updraft_pads[0]["cd"]), 0.0) and is_equal_approx(m.char_vy, 0.0), "E2E Sprint 88 KEY_F5 must reset updraft cooldown and char_vy"): return
	m.vfx.cleanup()

	# 92. Sprint 89: Chakra Updraft Minimap Markers, Hover Tooltip EN/VI, Rising Ring Cue & KEY_F5 Cleanup E2E
	var mc89_e2e = m.missions.minimap_widget
	var r2_89 := m._updraft_pads[0].get("ring2") as MeshInstance3D
	if not Helpers.check(self, mc89_e2e != null and m.missions.updraft_positions.size() == m._updraft_pads.size() and r2_89 != null and r2_89.mesh == m._updraft_mesh and r2_89.material_override == m._updraft_mat, "E2E Sprint 89 must sync updrafts and attach shared rising ring2"): return
	var r2_y0 := r2_89.position.y
	var r2_s0 := r2_89.scale.x
	m._update_updraft_pads(0.15, false)
	if not Helpers.check(self, not is_equal_approx(r2_y0, r2_89.position.y) and not is_equal_approx(r2_s0, r2_89.scale.x), "E2E Sprint 89 _update_updraft_pads must animate rising ring2 Y and scale"): return
	var up_pos89: Vector3 = m._updraft_pads[0]["pos"]
	m.missions.set_minimap_zoom(210.0, false)
	var up_proj89: Dictionary = mc89_e2e.world_to_minimap(Vector2(up_pos89.x, up_pos89.z))
	mc89_e2e.hover_local = up_proj89["pos"] if bool(up_proj89["inside"]) else up_proj89["clamped"]
	mc89_e2e.hover_active = true
	m.pause_menu.set_language("en")
	if not Helpers.check(self, "Updraft Pad" in str(mc89_e2e.get_hover_info().get("label", "")), "E2E Sprint 89 EN minimap updraft tooltip mismatch"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, "Luồng Phong Độn" in str(mc89_e2e.get_hover_info().get("label", "")), "E2E Sprint 89 VI minimap updraft tooltip mismatch"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	if not Helpers.check(self, not mc89_e2e.hover_active and m.missions.updraft_positions.size() == m._updraft_pads.size(), "E2E Sprint 89 KEY_F5 must clear minimap hover and keep updrafts synced"): return

	# 93. Sprint 90: Updraft Minimap Quick-Waypoint Click Snap, EN/VI Toast, Legend & KEY_F5 Cleanup E2E
	var up_pos90: Vector3 = m._updraft_pads[0]["pos"]
	m.missions.set_minimap_zoom(210.0, false)
	var up_proj90: Dictionary = mc89_e2e.world_to_minimap(Vector2(up_pos90.x, up_pos90.z))
	var click90_e2e: Vector2 = (up_proj90["pos"] if bool(up_proj90["inside"]) else up_proj90["clamped"]) + Vector2(2.0, -1.5)
	var rmb90 := InputEventMouseButton.new()
	rmb90.button_index = MOUSE_BUTTON_RIGHT
	rmb90.pressed = true
	rmb90.position = click90_e2e
	m.pause_menu.set_language("en")
	mc89_e2e._gui_input(rmb90)
	if not Helpers.check(self, m.missions.has_waypoint and Vector2(m.missions.waypoint_pos.x, m.missions.waypoint_pos.z).distance_to(Vector2(up_pos90.x, up_pos90.z)) < 0.05, "E2E Sprint 90 RMB near updraft must snap waypoint to pad"): return
	if not Helpers.check(self, m.missions.toast_label.text == "Waypoint -> Updraft Pad", "E2E Sprint 90 EN updraft waypoint toast mismatch"): return
	if not Helpers.check(self, "Updraft" in m.missions.minimap_legend.get_parsed_text(), "E2E Sprint 90 EN legend must contain Updraft"): return
	m.missions.clear_waypoint()
	m.pause_menu.set_language("vi")
	mc89_e2e._gui_input(rmb90)
	if not Helpers.check(self, m.missions.has_waypoint and m.missions.toast_label.text == "Định vị -> Luồng Phong Độn", "E2E Sprint 90 VI updraft waypoint toast mismatch"): return
	if not Helpers.check(self, "Luồng gió" in m.missions.minimap_legend.get_parsed_text(), "E2E Sprint 90 VI legend must contain Luồng gió"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	if not Helpers.check(self, not m.missions.has_waypoint and m.missions.waypoint_pos == Vector3.ZERO and not mc89_e2e.has_waypoint, "E2E Sprint 90 KEY_F5 must clear updraft waypoint"): return

	# 94. Sprint 91: Auto-Clear Updraft Waypoint on Launch E2E
	var up_pos91: Vector3 = m._updraft_pads[0]["pos"]
	m._updraft_pads[0]["cd"] = 0.0
	m.pause_menu.set_language("en")
	m.missions.ping_waypoint_at(up_pos91)
	if not Helpers.check(self, m.missions.has_waypoint and mc89_e2e.has_waypoint, "E2E Sprint 91 waypoint must be active before updraft launch"): return
	m.char_pos = up_pos91
	var launched91: bool = m._update_updraft_pads(0.016, true)
	if not Helpers.check(self, launched91 and not m.missions.has_waypoint and m.missions.waypoint_pos == Vector3.ZERO and not mc89_e2e.has_waypoint, "E2E Sprint 91 updraft launch must auto-clear near waypoint"): return
	if not Helpers.check(self, m.missions.toast_label.text == "Reached Updraft!", "E2E Sprint 91 EN auto-clear toast mismatch"): return
	var far_pos91: Vector3 = up_pos91 + Vector3(12.0, 0.0, 0.0)
	var placed_far91: Vector3 = m.missions.ping_waypoint_at(far_pos91)
	m._updraft_pads[0]["cd"] = 0.0
	m.char_pos = up_pos91
	var launched91_far: bool = m._update_updraft_pads(0.016, true)
	if not Helpers.check(self, launched91_far and m.missions.has_waypoint and m.missions.waypoint_pos == placed_far91, "E2E Sprint 91 updraft launch must preserve >2.5m waypoint"): return
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	if not Helpers.check(self, not m.missions.has_waypoint and m.missions.waypoint_pos == Vector3.ZERO, "E2E Sprint 91 KEY_F5 must clear remaining waypoint"): return

	# 95. Sprint 92: Updraft Mid-Air Wind-Dash Boost E2E (launch -> 0.72x fall -> 1.25x Shift air-dash -> landing & KEY_F5 reset)
	m.pause_menu.set_language("en")
	var pad92_e2e: Dictionary = m._updraft_pads[0]
	var p92_e2e: Vector3 = pad92_e2e["pos"]
	pad92_e2e["cd"] = 0.0
	m.char_pos = p92_e2e
	m.char_vy = 0.0
	m.hitstop_t = 0.0; m.photo_frozen = false
	m.dash_timer = 0.0; m.dash_cd = 0.0; m.slide_timer = 0.0; m.rasengan_state = 0; m.action_lock = 0.0; m.is_climbing = false
	if not Helpers.check(self, m._update_updraft_pads(0.016, true) and is_equal_approx(m.updraft_glide_t, 1.6), "E2E Sprint 92 updraft launch must set updraft_glide_t = 1.6"): return
	m.char_pos = Vector3(p92_e2e.x, p92_e2e.y + 10.0, p92_e2e.z)
	m.char_vy = -2.0
	m.is_grounded = false
	m._process(0.05)
	if not Helpers.check_near(self, m.char_vy, -2.0 - 21.0 * 0.72 * 0.05, 0.02, "E2E Sprint 92 falling gravity must be 0.72x"): return
	# Sprint 93 E2E: glide HUD badge + dash slot cyan tint (EN/VI)
	var dash_sb93 := (m.rpg_hud.skill_slots["dash"]["panel"] as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
	if not Helpers.check(self, m.rpg_hud.glide_badge.visible and m.rpg_hud.glide_label.text.begins_with("WIND GLIDE ("), "E2E Sprint 93 glide_badge must show EN WIND GLIDE timer"): return
	if not Helpers.check(self, dash_sb93.bg_color.is_equal_approx(m.rpg_hud.SLOT_SURGE_BG), "E2E Sprint 93 dash slot must tint cyan while wind_dash_ready"): return
	m.pause_menu.set_language("vi")
	if not Helpers.check(self, m.rpg_hud.glide_label.text.begins_with("LƯỚT GIÓ ("), "E2E Sprint 93 glide_badge must localize to LƯỚT GIÓ"): return
	m.pause_menu.set_language("en")
	m.vfx.fx_items.clear()
	m.facing_dir = Vector2(1.0, 0.0)
	send_key_state.call(KEY_SHIFT, true)
	await process_frame
	send_key_state.call(KEY_SHIFT, false)
	var has_92_en: bool = m.vfx.fx_items.any(func(fx): return fx.get("type", "") == "text" and is_instance_valid(fx.get("node")) and (fx["node"] as Label3D).text == "WIND GLIDE!")
	if not Helpers.check(self, m.updraft_wind_dash_active and m.updraft_wind_dash_used and has_92_en, "E2E Sprint 92 Shift air-dash must trigger 1.25x boost + WIND GLIDE!"): return
	var p92_before := Vector2(m.char_pos.x, m.char_pos.z)
	m.dash_timer = 0.24
	m._process(0.05)
	if not Helpers.check_near(self, Vector2(m.char_pos.x, m.char_pos.z).distance_to(p92_before), 19.5 * 1.25 * 0.05, 0.06, "E2E Sprint 92 air-dash must move at 1.25x speed"): return
	if not Helpers.check(self, dash_sb93.bg_color.is_equal_approx(m.rpg_hud.SLOT_BASE_BG), "E2E Sprint 93 dash slot cyan tint must clear after air-dash used"): return
	m.char_pos = Vector3(p92_e2e.x, m.city.get_floor_height(p92_e2e.x, p92_e2e.z, p92_e2e.y) + 0.01, p92_e2e.z)
	m.char_vy = -1.0
	m._process(0.05)
	if not Helpers.check(self, is_equal_approx(m.updraft_glide_t, 0.0) and not m.updraft_wind_dash_used and m.is_grounded, "E2E Sprint 92 landing must reset updraft_glide_t"): return
	if not Helpers.check(self, not m.rpg_hud.glide_badge.visible and dash_sb93.bg_color.is_equal_approx(m.rpg_hud.SLOT_BASE_BG), "E2E Sprint 93 landing must hide glide_badge and reset dash slot"): return
	# Re-launch then KEY_F5 reset cleanup
	pad92_e2e["cd"] = 0.0
	m.char_pos = p92_e2e
	m._update_updraft_pads(0.016, true)
	m._process(0.016)
	send_key_state.call(KEY_F5, true)
	await process_frame
	send_key_state.call(KEY_F5, false)
	await process_frame
	if not Helpers.check(self, is_equal_approx(m.updraft_glide_t, 0.0) and not m.updraft_wind_dash_active and not m.updraft_wind_dash_used, "E2E Sprint 92 KEY_F5 must clear updraft_glide_t"): return
	if not Helpers.check(self, not m.rpg_hud.glide_badge.visible and dash_sb93.bg_color.is_equal_approx(m.rpg_hud.SLOT_BASE_BG), "E2E Sprint 93 KEY_F5 must clear glide_badge and dash cyan tint"): return

	print("TESTS_PASSED: traffic=", m.city.traffic_cars.size(), " enemies=", m.enemies.total_enemies, " sfx=", m.sfx.sounds.size())
	await Helpers.quit_clean(self, m, 0)
