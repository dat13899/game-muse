extends SceneTree
## Persistent headless integration test suite for Millbrook Hokage 3D.

func _init() -> void:
	var m: Node = load("res://main.tscn").instantiate()
	root.add_child(m)
	call_deferred("_run_suite", m)

func _run_suite(m: Node) -> void:
	await process_frame

	# 1. City, Minimap, Traffic & Ichiraku Ramen
	assert(m.city.minimap_tex != null, "Minimap texture missing")
	assert(m.city.traffic_cars.size() > 0, "No moving traffic cars spawned")
	m.city.update_traffic(0.1)
	assert(m.city.ramen_pos != Vector3.ZERO, "Ichiraku Ramen stall missing")

	# 2. Audio (12 SFX + BGM loop)
	assert(m.sfx.sounds.size() == 12, "Expected 12 procedural SFX")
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
	m.lang_code = "vi"
	m._load_records()
	assert(m.lang_code == "en", "Language EN persistence across _save_records/_load_records failed")
	m.pause_menu.lang_btn.pressed.emit()
	assert(m.lang_code == "vi" and m.pause_menu.lang_code == "vi" and m.rpg_hud.lang_code == "vi" and m.missions.lang_code == "vi", "VI propagation failed")
	assert("NHIỆM VỤ HOKAGE" in m.missions.mission_label.text and "[Click] Đánh" in m.rpg_hud.skill_slots["melee"]["top"].text, "HUD/Mission VI restore failed")
	assert(m.city.ramen_label.text == "Ichiraku Ramen (Hồi HP/CK)" and "Thủ Lĩnh" in boss_list[0]["tag"].text, "3D VI restore failed")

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

	m.enemies.respawn_wave(2)
	assert(m.enemies.wave_level == 2 and m.enemies.total_enemies >= 5, "Wave respawn failed")

	print("TESTS_PASSED: traffic=", m.city.traffic_cars.size(), " enemies=", m.enemies.total_enemies, " sfx=", m.sfx.sounds.size())
	quit(0)
