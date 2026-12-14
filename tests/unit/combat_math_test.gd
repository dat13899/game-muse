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
	print("UNIT_TESTS_PASSED")
	quit(0)
