extends SceneTree
## 300-frame soak + performance stability + localization check.

const Helpers = preload("res://tests/helpers/test_helpers.gd")

func _init() -> void:
	create_timer(25.0).timeout.connect(func(): push_error("SOAK_TIMEOUT"); quit(1))
	var m: Node = load("res://main.tscn").instantiate()
	root.add_child(m)
	call_deferred("_soak", m)

func _soak(m: Node) -> void:
	await process_frame
	if not Helpers.check(self, m.pause_menu.loc_table.has("MENU_START"), "strings.csv not loaded"): return
	var mem0 := OS.get_static_memory_usage()
	var t0 := Time.get_ticks_usec()
	for i in 300:
		m.city.update_traffic(0.016)
		m.enemies.update_enemies(0.016, m.char_pos)
		m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_alive_positions_xz())
		if i % 60 == 0:
			m.vfx.spawn_slash(m.char_pos, Vector2(0, -1), i % 3)
			m.vfx.spawn_damage_num(m.char_pos, "22", Color.YELLOW)
		await process_frame
	var dt_s := float(Time.get_ticks_usec() - t0) / 1e6
	var mem1 := OS.get_static_memory_usage()
	var delta_mb := float(mem1 - mem0) / (1024.0 * 1024.0)
	var draw_calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	if not Helpers.check(self, delta_mb <= 1.0, "Memory grew too much during soak: %.2f MB" % delta_mb): return
	print("SOAK_PASSED frames=300 dur=%.2fs mem_delta_mb=%.2f draw_calls=%d" % [dt_s, delta_mb, draw_calls])
	await Helpers.quit_clean(self, m, 0)
