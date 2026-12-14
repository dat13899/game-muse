extends SceneTree
const Helpers = preload("res://tests/helpers/test_helpers.gd")

func _init() -> void:
	var m: Node = load("res://main.tscn").instantiate()
	root.add_child(m)
	call_deferred("_test_unit", m)

func _test_unit(m: Node) -> void:
	await process_frame
	Helpers.assert_near(m.city.get_floor_height(0.0, 0.0, 0.25), 0.25, 0.05, "Ground floor height")
	assert(m._compute_wave_rank(60.0, 10.0, 8) == "S", "Rank S failed")
	assert(m._compute_wave_rank(120.0, 50.0, 2) == "A", "Rank A failed")
	assert(m._compute_wave_rank(250.0, 120.0, 0) == "C", "Rank C failed")
	print("UNIT_TESTS_PASSED")
	quit(0)
