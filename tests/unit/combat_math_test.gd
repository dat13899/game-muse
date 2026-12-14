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

	print("UNIT_TESTS_PASSED")
	quit(0)
