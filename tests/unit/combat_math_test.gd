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
	m.enemies._damage_enemy(boss, 40.0, Vector2(0, -1), 0.0, false, 10.0)
	if not Helpers.check_near(self, hp_before_punish - float(boss["hp"]), 60.0, 0.01, "Broken boss should take 1.5x damage (40 -> 60)"): return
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

	print("UNIT_TESTS_PASSED")
	await Helpers.quit_clean(self, m, 0)
