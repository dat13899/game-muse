extends SceneTree
func _init() -> void:
	var runner := load("res://tests/run_tests.gd")
	assert(runner != null, "Main integration suite missing")
	print("INTEGRATION_ENTRY_OK")
	quit(0)
