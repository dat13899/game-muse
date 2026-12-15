extends Node
## QA capture poses (HERO_OUT/HERO_POSE/HERO_BENCH), extracted from main.gd.
## m = main scene node; all game state lives there.

const MissionSystem = preload("res://mission_system.gd")

var m: Node

func _init(main_node: Node) -> void:
	m = main_node

func capture() -> void:
	var bench := OS.get_environment("HERO_BENCH")
	if bench != "":
		for _w in 20:
			await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		var frames := 90
		for i in frames:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var dt_s := float(Time.get_ticks_usec() - t0) / 1e6
		var prims := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		var calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		print("BENCHMARK: avg_fps=%.1f avg_ms=%.1f prims=%d calls=%d" % [float(frames) / maxf(0.001, dt_s), dt_s * 1000.0 / float(frames), prims, calls])
		if OS.get_environment("HERO_OUT") == "":
			await quit_capture()
			return
	var out := OS.get_environment("HERO_OUT")
	if out == "":
		return
	var lang_env := OS.get_environment("HERO_LANG")
	if lang_env != "" and m.pause_menu:
		m.pause_menu.set_language(lang_env)
	var pose_env := OS.get_environment("HERO_POSE")
	if pose_env in ["sprint9_hof", "sprint10_skills_reset", "sprint12_settings", "sprint40_shake_toggle_ui", "sprint41_dmg_toggle_ui", "sprint42_fps_toggle_ui"]:
		m.lv = 3; m.exp_cur = 60; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 124.0; m.ck = 110.0; m.score = 2640; m.combo_hits = 12; m.max_combo = 14
		m.best_score = 2640; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 14; m.best_wave = 3
		if pose_env in ["sprint12_settings", "sprint40_shake_toggle_ui", "sprint41_dmg_toggle_ui", "sprint42_fps_toggle_ui"]:
			m.audio_vol = 0.85; m.cam_sens = 1.0; m.invert_y = false; m.compass_obj = true; m.bgm_enabled = true; m.combat_shake = true; m.show_dmg_nums = true
			m.show_fps = false if pose_env == "sprint42_fps_toggle_ui" else true
			m._sync_settings_ui()
		if m.enemies:
			m.enemies.wave_level = 3
			if m.missions:
				m.missions.set_wave_modifier(3, m.enemies.get_wave_modifier())
		m.top_runs = [
			{"score": 2640, "wave": 3, "streak": 4, "rank": "S"},
			{"score": 2180, "wave": 2, "streak": 3, "rank": "A"},
			{"score": 1490, "wave": 1, "streak": 2, "rank": "S"},
		]
	var ui_env := OS.get_environment("HERO_UI_SCREEN")
	if ui_env != "":
		for _w in 8:
			await get_tree().process_frame
		if ui_env == "help" and m.rpg_hud:
			m.rpg_hud.toggle_help()
		elif ui_env in ["start", "victory", "defeat", "pause"] and m.pause_menu:
			m.pause_menu.show_screen(ui_env, m.format_records_summary(ui_env, "S"))
		for _w2 in 6:
			await get_tree().process_frame
	elif pose_env in ["sprint40_shake_toggle_ui", "sprint41_dmg_toggle_ui", "sprint42_fps_toggle_ui"] and m.pause_menu:
		for _w in 8:
			await get_tree().process_frame
		m.pause_menu.set_language("en")
		m.pause_menu.show_screen("pause", m.format_records_summary("pause", "S"))
		for _w2 in 6:
			await get_tree().process_frame
	if pose_env == "treeclose":
		for _w in 14:
			await get_tree().process_frame
		m.cam_zoom = 0.55
		for i in 4:
			await get_tree().process_frame
	elif pose_env == "skilltree":
		for _w in 14:
			await get_tree().process_frame
		m.skill_tree.toggle()
		for i in 4:
			await get_tree().process_frame
	elif pose_env == "chase106":
		for _w in 14:
			await get_tree().process_frame
		m.events.start_chase()
		m.events.chase_pos = m.char_pos + Vector3(3.5, 0.0, -4.5)
		m.events.chase_node.position = m.events.chase_pos
		m.cam_zoom = 1.3
		for i in 4:
			await get_tree().process_frame
	elif pose_env == "susanoo":
		for _w in 14:
			await get_tree().process_frame
		m.lv = 6; m.ck = 100.0
		var i103 := 0
		for e103 in m.enemies.enemies:
			if e103.get("kind", "") == "swarm" and i103 < 10:
				e103["pos"] = m.char_pos + Vector3(-4.0 + float(i103) * 0.9, 0.0, -4.5)
				e103["node"].position = e103["pos"]
				i103 += 1
		m._do_susanoo()
		m._do_amaterasu()
		m.cam_zoom = 1.35
		for i in 5:
			await get_tree().process_frame
	elif pose_env == "swarm":
		for _w in 14:
			await get_tree().process_frame
		var i102 := 0
		for e102 in m.enemies.enemies:
			if e102.get("kind", "") == "swarm" and i102 < 18:
				var ang102 := TAU * float(i102) / 18.0
				e102["pos"] = m.char_pos + Vector3(cos(ang102) * (3.0 + float(i102 % 3) * 1.6), 0.0, sin(ang102) * (3.0 + float(i102 % 3) * 1.6) - 2.0)
				e102["node"].position = e102["pos"]
				i102 += 1
		m.cam_zoom = 1.5
		for i in 4:
			await get_tree().process_frame
	elif pose_env == "gfx99":
		for _w in 14:
			await get_tree().process_frame
		m.char_pos += Vector3(55.0, 6.0, -55.0)
		m.cam_zoom = 1.9
		for i in 6:
			await get_tree().process_frame
	elif pose_env == "akatsuki":
		for _w in 14:
			await get_tree().process_frame
		m.enemies.respawn_wave(6)
		var i98 := 0
		for e98 in m.enemies.enemies:
			if e98.get("kind", "") in ["brute", "assassin"]:
				e98["pos"] = m.char_pos + Vector3(-2.5 + float(i98) * 2.5, 0.0, -3.5)
				e98["node"].position = e98["pos"]
				i98 += 1
		for i in 3:
			await get_tree().process_frame
	elif pose_env == "bijuu":
		for _w in 14:
			await get_tree().process_frame
		m.lv = 3; m.bijuu_gauge = 100.0
		m._do_bijuu()
		for i in 2:
			await get_tree().process_frame
	elif pose_env == "vfx96":
		for _w in 14:
			await get_tree().process_frame
		m.lv = 3; m.ck = 130.0
		m._do_chidori()
		m.vfx.spawn_burst(m.char_pos + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.72, 0.22, 0.95), 30, 5.0, 0.6, 0.07)
		for i in 2:
			await get_tree().process_frame
	elif pose_env in ["rasengan", "slide", "attack3"]:
		for _w in 14:
			await get_tree().process_frame
		if pose_env == "rasengan":
			m.hero.trigger_action("Rasengan_Dash")
		elif pose_env == "slide":
			m.hero.trigger_action("Slide")
		elif pose_env == "attack3":
			m.hero.trigger_action("Attack_3")
		for i in 12:
			await get_tree().process_frame
	elif pose_env == "parry_orb":
		m.cam_zoom = 0.54
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.hp = 82.0; m.ck = 65.0; m.score = 480; m.combo_hits = 6
		for _w in 16:
			await get_tree().process_frame
		if m.enemies:
			m.enemies.spawn_orb(m.char_pos + Vector3(2.25, 0.0, 1.35))
		if m.vfx:
			m.vfx.spawn_shockwave(m.char_pos, Color(1.0, 0.85, 0.25), 2.8, 0.55)
			m.vfx.spawn_damage_num(m.char_pos, "PARRY! +15 CK", Color(1.0, 0.9, 0.3), 1.15)
		if m.missions:
			m.missions.show_toast("Chakra Orb: +12 HP / +20 CK", Color(0.38, 1.0, 0.75))
		for i in 2:
			await get_tree().process_frame
	elif pose_env == "sprint5_streak":
		m.cam_zoom = 0.62
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.hp = 90.0; m.ck = 75.0; m.score = 720; m.combo_hits = 8; m.parry_streak = 2; m.parry_streak_t = 3.5
		var re_cap: Dictionary = {}
		if m.enemies:
			var r_list: Array = m.enemies.enemies.filter(func(x): return x.get("kind", "") == "ranged" and not x["dead"])
			if not r_list.is_empty():
				re_cap = r_list[0]
				var r_xz: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x + 2.4, m.char_pos.z - 5.2), 0.0, 8.0)
				var r_fy: float = m.city.get_floor_height(r_xz.x, r_xz.y, m.char_pos.y)
				re_cap["pos"] = Vector3(r_xz.x, r_fy, r_xz.y)
				re_cap["node"].position = re_cap["pos"]
				re_cap["facing"] = Vector2(m.char_pos.x - r_xz.x, m.char_pos.z - r_xz.y).normalized()
				m.facing_dir = -re_cap["facing"]
		for _w in 16:
			await get_tree().process_frame
		if m.enemies and not re_cap.is_empty():
			re_cap["node"].trigger_action("Throw")
			m.enemies._spawn_enemy_projectile(re_cap["pos"], re_cap["facing"], true, re_cap)
		if m.vfx:
			m.vfx.spawn_shockwave(m.char_pos, Color(1.0, 0.85, 0.25), 2.8, 0.55)
			m.vfx.spawn_damage_num(m.char_pos, "PARRY x2! +25 CK", Color(1.0, 0.9, 0.3), 1.2)
		if m.missions:
			var fb := "PARRY STREAK x2! (+25 CK / +200 pts)"
			var msg = (m.pause_menu.tr_loc("TOAST_PARRY_STREAK", fb) % [2, 25, 200]) if m.pause_menu else fb
			m.missions.show_toast(msg, Color(1.0, 0.86, 0.25))
		for i in 4:
			await get_tree().process_frame
	elif pose_env == "sprint6_wave":
		m.cam_zoom = 0.60
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.lv = 3; m.exp_cur = 40; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 112.0; m.ck = 98.0; m.score = 1450; m.combo_hits = 7; m.parry_streak = 2; m.parry_streak_t = 3.5
		m.best_score = 1450; m.best_rank = "S"; m.best_streak = 3; m.best_combo = 9
		if m.enemies:
			m.enemies.respawn_wave(3)
			var mod3 = m.enemies.get_wave_modifier()
			if m.missions:
				m.missions.set_enemy_counts(0, m.enemies.total_enemies)
				m.missions.set_wave_modifier(3, mod3)
			var r_list: Array = m.enemies.enemies.filter(func(x): return x.get("kind", "") == "ranged" and not x["dead"])
			if not r_list.is_empty():
				var re_cap: Dictionary = r_list[0]
				var r_xz: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x + 2.6, m.char_pos.z - 5.4), 0.0, 8.0)
				var r_fy: float = m.city.get_floor_height(r_xz.x, r_xz.y, m.char_pos.y)
				re_cap["pos"] = Vector3(r_xz.x, r_fy, r_xz.y)
				re_cap["node"].position = re_cap["pos"]
				re_cap["facing"] = Vector2(m.char_pos.x - r_xz.x, m.char_pos.z - r_xz.y).normalized()
				m.facing_dir = -re_cap["facing"]
				for _w in 16:
					await get_tree().process_frame
				re_cap["node"].trigger_action("Throw")
				m.enemies._spawn_enemy_projectile(re_cap["pos"], re_cap["facing"], true, re_cap)
				# Advance kunai slightly into clear view so its glowing trail is prominent
				if not m.enemies.enemy_shurikens.is_empty():
					var p_n: MeshInstance3D = m.enemies.enemy_shurikens.back()["node"]
					p_n.position += Vector3(re_cap["facing"].x, 0.0, re_cap["facing"].y) * 1.4
		if m.vfx:
			m.vfx.spawn_shockwave(m.char_pos, Color(1.0, 0.85, 0.25), 2.8, 0.55)
			m.vfx.spawn_damage_num(m.char_pos, "PARRY x2! +25 CK", Color(1.0, 0.9, 0.3), 1.2)
		m._show_wave_mod_toast()
		for i in 4:
			await get_tree().process_frame
	elif pose_env == "sprint7_stance":
		m.cam_zoom = 0.68
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.lv = 3; m.exp_cur = 55; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 118.0; m.ck = 94.0; m.score = 1880; m.combo_hits = 9; m.parry_streak = 3; m.parry_streak_t = 3.2
		m.best_score = 1880; m.best_rank = "S"; m.best_streak = 3; m.best_combo = 11
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		var boss_cap: Dictionary = {}
		if m.enemies:
			var b_list: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list.is_empty():
				boss_cap = b_list[0]
				var b_xz: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x - 2.0, m.char_pos.z - 3.8), 0.0, 8.0)
				var b_fy: float = m.city.get_floor_height(b_xz.x, b_xz.y, m.char_pos.y)
				boss_cap["pos"] = Vector3(b_xz.x, b_fy, b_xz.y)
				boss_cap["node"].position = boss_cap["pos"]
				boss_cap["facing"] = Vector2(m.char_pos.x - b_xz.x, m.char_pos.z - b_xz.y).normalized()
				m.facing_dir = -boss_cap["facing"]
				boss_cap["stance"] = 20.0
		for _w in 16:
			await get_tree().process_frame
		if m.enemies and not boss_cap.is_empty():
			m.enemies._damage_enemy(boss_cap, 48.0, boss_cap["facing"], 0.0, true, 48.0)
		for i in 8:
			await get_tree().process_frame
	elif pose_env == "sprint69_stance_punish":
		m.cam_zoom = 0.68
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.lv = 3; m.exp_cur = 85; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 122.0; m.ck = 86.0; m.score = 2640; m.combo_hits = 11; m.parry_streak = 2; m.parry_streak_t = 3.1
		m.best_score = 2640; m.best_rank = "S"; m.best_streak = 3; m.best_combo = 12
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		var boss_cap69: Dictionary = {}
		if m.enemies:
			var b_list69: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list69.is_empty():
				boss_cap69 = b_list69[0]
				var b_xz69: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x - 1.6, m.char_pos.z - 3.6), 0.0, 8.0)
				var b_fy69: float = m.city.get_floor_height(b_xz69.x, b_xz69.y, m.char_pos.y)
				boss_cap69["pos"] = Vector3(b_xz69.x, b_fy69, b_xz69.y)
				boss_cap69["node"].position = boss_cap69["pos"]
				boss_cap69["facing"] = Vector2(m.char_pos.x - b_xz69.x, m.char_pos.z - b_xz69.y).normalized()
				m.facing_dir = -boss_cap69["facing"]
				boss_cap69["hp"] = boss_cap69["max_hp"]
				boss_cap69["stance"] = 20.0
		for _w in 16:
			await get_tree().process_frame
		if m.enemies and not boss_cap69.is_empty():
			m.enemies._damage_enemy(boss_cap69, 20.0, boss_cap69["facing"], 0.0, true, 48.0)
			for _w2 in 4:
				await get_tree().process_frame
			m.enemies._damage_enemy(boss_cap69, 60.0, boss_cap69["facing"], 0.0, true, 0.0)
		for i in 6:
			await get_tree().process_frame
	elif pose_env == "sprint70_stance_recovery":
		m.cam_zoom = 0.70
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.lv = 3; m.exp_cur = 85; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 122.0; m.ck = 86.0; m.score = 2640; m.combo_hits = 11; m.parry_streak = 2; m.parry_streak_t = 3.1
		m.best_score = 2640; m.best_rank = "S"; m.best_streak = 3; m.best_combo = 12
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		var boss_cap70: Dictionary = {}
		if m.enemies:
			var b_list70: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list70.is_empty():
				boss_cap70 = b_list70[0]
				var b_xz70: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x - 1.1, m.char_pos.z - 1.9), 0.0, 8.0)
				var b_fy70: float = m.city.get_floor_height(b_xz70.x, b_xz70.y, m.char_pos.y)
				boss_cap70["pos"] = Vector3(b_xz70.x, b_fy70, b_xz70.y)
				boss_cap70["node"].position = boss_cap70["pos"]
				boss_cap70["facing"] = Vector2(m.char_pos.x - b_xz70.x, m.char_pos.z - b_xz70.y).normalized()
				m.facing_dir = -boss_cap70["facing"]
				boss_cap70["hp"] = boss_cap70["max_hp"]
				boss_cap70["stance"] = 20.0
				boss_cap70["stance_grace_t"] = 0.0
		for _w in 16:
			await get_tree().process_frame
		if m.enemies and not boss_cap70.is_empty():
			m.enemies._damage_enemy(boss_cap70, 20.0, boss_cap70["facing"], 0.0, true, 48.0)
			boss_cap70["broken_t"] = 0.03
			for _w2 in 4:
				await get_tree().process_frame
	elif pose_env in ["sprint71_stance_grace", "sprint72_3d_grace", "sprint73_grace_end_pulse", "sprint74_vuln_cue", "sprint75_p2_grace_pulse", "sprint76_p2_stance_regen", "sprint77_p2_regen_3d", "sprint78_regen_interrupt", "sprint79_regen_stalled", "sprint80_parry_stall_ext", "sprint81_max_lock", "sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"]:
		m.cam_zoom = 0.70
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.lv = 3; m.exp_cur = 85; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 122.0; m.ck = 86.0; m.score = 2780; m.combo_hits = 12; m.parry_streak = 2; m.parry_streak_t = 3.1
		m.best_score = 2780; m.best_rank = "S"; m.best_streak = 3; m.best_combo = 12
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		var boss_cap71: Dictionary = {}
		if m.enemies:
			var b_list71: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list71.is_empty():
				boss_cap71 = b_list71[0]
				var b_xz71: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x - 1.4, m.char_pos.z - 2.8), 0.0, 8.0)
				var b_fy71: float = m.city.get_floor_height(b_xz71.x, b_xz71.y, m.char_pos.y)
				boss_cap71["pos"] = Vector3(b_xz71.x, b_fy71, b_xz71.y)
				boss_cap71["node"].position = boss_cap71["pos"]
				boss_cap71["facing"] = Vector2(m.char_pos.x - b_xz71.x, m.char_pos.z - b_xz71.y).normalized()
				m.facing_dir = -boss_cap71["facing"]
				boss_cap71["hp"] = boss_cap71["max_hp"] * (0.38 if pose_env in ["sprint75_p2_grace_pulse", "sprint76_p2_stance_regen", "sprint77_p2_regen_3d", "sprint78_regen_interrupt", "sprint79_regen_stalled", "sprint80_parry_stall_ext", "sprint81_max_lock", "sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"] else 0.72)
				if pose_env in ["sprint75_p2_grace_pulse", "sprint76_p2_stance_regen", "sprint77_p2_regen_3d", "sprint78_regen_interrupt", "sprint79_regen_stalled", "sprint80_parry_stall_ext", "sprint81_max_lock", "sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"]:
					boss_cap71["phase2"] = true
					m.enemies._sync_boss_aura(true, boss_cap71["pos"], 0.0)
				boss_cap71["broken_t"] = 0.0
				boss_cap71["stance"] = 25.0 if pose_env in ["sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"] else (60.0 if pose_env in ["sprint80_parry_stall_ext", "sprint81_max_lock"] else (42.0 if pose_env in ["sprint76_p2_stance_regen", "sprint77_p2_regen_3d", "sprint78_regen_interrupt", "sprint79_regen_stalled"] else 18.0))
				boss_cap71["stance_grace_t"] = 0.0 if pose_env in ["sprint76_p2_stance_regen", "sprint77_p2_regen_3d", "sprint78_regen_interrupt", "sprint79_regen_stalled", "sprint80_parry_stall_ext", "sprint81_max_lock", "sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"] else (0.02 if pose_env in ["sprint73_grace_end_pulse", "sprint74_vuln_cue", "sprint75_p2_grace_pulse"] else 1.25)
				boss_cap71["stance_regen_delay"] = 1.9 if pose_env in ["sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"] else (1.5 if pose_env == "sprint81_max_lock" else (0.9 if pose_env == "sprint79_regen_stalled" else 0.0))
				m.enemies._refresh_boss_tag(boss_cap71)
		if pose_env in ["sprint72_3d_grace", "sprint75_p2_grace_pulse", "sprint77_p2_regen_3d", "sprint78_regen_interrupt", "sprint79_regen_stalled", "sprint80_parry_stall_ext", "sprint81_max_lock", "sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"]:
			m.cam_mode = 0
			m.cam_zoom = 0.28 if pose_env == "sprint72_3d_grace" else (0.44 if pose_env in ["sprint77_p2_regen_3d", "sprint78_regen_interrupt", "sprint79_regen_stalled", "sprint80_parry_stall_ext", "sprint81_max_lock", "sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"] else 0.46)
			m.cam_dist_smooth = 24.0 * m.cam_zoom
			m.cam_yaw = 0.35 if pose_env == "sprint72_3d_grace" else (0.24 if pose_env in ["sprint77_p2_regen_3d", "sprint78_regen_interrupt", "sprint79_regen_stalled", "sprint80_parry_stall_ext", "sprint81_max_lock", "sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"] else 0.22)
			m.cam_yaw_smooth = m.cam_yaw
			m.cam_pitch = 0.34 if pose_env in ["sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"] else (0.24 if pose_env == "sprint72_3d_grace" else (0.25 if pose_env in ["sprint77_p2_regen_3d", "sprint78_regen_interrupt", "sprint79_regen_stalled", "sprint80_parry_stall_ext", "sprint81_max_lock", "sprint82_deep_break"] else 0.26))
			m._update_camera(10.0)
		for _w71 in 4:
			await get_tree().process_frame
		if pose_env == "sprint78_regen_interrupt" and m.enemies and not boss_cap71.is_empty():
			m.enemies._damage_enemy(boss_cap71, 14.0, -boss_cap71["facing"], 0.0, false, 10.0)
			for _w78 in 2:
				await get_tree().process_frame
		elif pose_env in ["sprint80_parry_stall_ext", "sprint81_max_lock"] and m.enemies and not boss_cap71.is_empty():
			if pose_env == "sprint81_max_lock":
				boss_cap71["stance_regen_delay"] = 1.5
			if m.vfx:
				m.vfx.spawn_shockwave(m.char_pos, Color(1.0, 0.85, 0.25), 2.8, 0.35)
				m.vfx.spawn_damage_num(m.char_pos, "PARRY! +15 CK", Color(1.0, 0.9, 0.3), 1.1)
			m.enemies.handle_parry(m.char_pos)
			for _w80 in 2:
				await get_tree().process_frame
		elif pose_env in ["sprint82_deep_break", "sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"] and m.enemies and not boss_cap71.is_empty():
			if pose_env in ["sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"]:
				boss_cap71["max_hp"] = maxf(boss_cap71["max_hp"], 300.0)
				boss_cap71["hp"] = boss_cap71["max_hp"] * 0.45
			if pose_env in ["sprint86_cd_shave", "sprint87_cd_floating"]:
				m.skill_cds["rasengan"] = 2.8
				m.skill_cds["clones"] = 5.4
				m.skill_cds["chidori"] = 1.1
			boss_cap71["stance_regen_delay"] = 1.9
			boss_cap71["stance"] = 25.0
			m.enemies._damage_enemy(boss_cap71, 20.0, boss_cap71["facing"], 0.0, true, 30.0)
			if pose_env in ["sprint83_deep_finisher", "sprint84_deep_surge", "sprint85_ck_flash", "sprint86_cd_shave", "sprint87_cd_floating"]:
				await get_tree().process_frame
				m.enemies._damage_enemy(boss_cap71, 40.0, boss_cap71["facing"], 0.0, true, 10.0)
			for _w82 in 3:
				await get_tree().process_frame
	elif pose_env == "sprint88_wind_updraft":
		if m.pause_menu and lang_env == "":
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_zoom = 0.36
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_pitch = 0.30
		m.lv = 3; m.exp_cur = 120; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 124.0; m.ck = 112.0; m.score = 4200
		if not m._updraft_pads.is_empty():
			var pad_pos88: Vector3 = m._updraft_pads[mini(2, m._updraft_pads.size() - 1)]["pos"]
			for yaw_c in [0.35, -0.35, 1.1, -1.1, 2.0, -2.0, PI]:
				var h_c88 = cos(m.cam_pitch) * m.cam_dist_smooth
				var v_c88 = sin(m.cam_pitch) * m.cam_dist_smooth
				var c_try := pad_pos88 + Vector3(sin(yaw_c) * h_c88, v_c88, cos(yaw_c) * h_c88)
				var m1 := pad_pos88.lerp(c_try, 0.5)
				if not m.city.is_blocked(c_try.x, c_try.z, 1.6, 0.5) and not m.city.is_blocked(m1.x, m1.z, 1.4, 0.5):
					m.cam_yaw = yaw_c; m.cam_yaw_smooth = yaw_c
					break
			m.facing_dir = Vector2(-sin(m.cam_yaw), -cos(m.cam_yaw))
			m.char_pos = pad_pos88
			m._update_updraft_pads(0.016, true)
			m.hero.abort_action()
			m.char_pos.y = pad_pos88.y + 1.85
			m.hero.position = m.char_pos
			m.hero.update_hero(0.05, m.facing_dir, 0.35, false, m.char_vy, false, false, false)
			var sh_s88 = clampf(1.0 - maxf(0.0, m.char_pos.y - pad_pos88.y) * 0.20, 0.45, 1.0)
			m.char_shadow.position = Vector3(m.char_pos.x + 0.12, pad_pos88.y + 0.02, m.char_pos.z + 0.10)
			m.char_shadow.scale = Vector3(sh_s88, 1.0, sh_s88)
			m.cam_look_pos = pad_pos88 + Vector3(0.0, 1.1, 0.0)
			var h_f88 = cos(m.cam_pitch) * m.cam_dist_smooth
			var v_f88 = sin(m.cam_pitch) * m.cam_dist_smooth
			m.cam.position = m.cam_look_pos + Vector3(sin(m.cam_yaw) * h_f88, v_f88, cos(m.cam_yaw) * h_f88)
			m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w88 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint89_updraft_minimap":
		if m.pause_menu and lang_env == "":
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_zoom = 0.40
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_pitch = 0.34
		m.lv = 3; m.exp_cur = 120; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 124.0; m.ck = 112.0; m.score = 4350
		if not m._updraft_pads.is_empty():
			var pad89: Dictionary = m._updraft_pads[0]
			var pad_pos89: Vector3 = pad89["pos"]
			pad89["phase"] = 0.52
			for yaw_c in [0.45, -0.45, 1.15, -1.15, 2.0, -2.0, PI]:
				var h_c89 = cos(m.cam_pitch) * m.cam_dist_smooth
				var v_c89 = sin(m.cam_pitch) * m.cam_dist_smooth
				var c_try := pad_pos89 + Vector3(sin(yaw_c) * h_c89, v_c89, cos(yaw_c) * h_c89)
				var m1 := pad_pos89.lerp(c_try, 0.5)
				if not m.city.is_blocked(c_try.x, c_try.z, 1.6, 0.5) and not m.city.is_blocked(m1.x, m1.z, 1.4, 0.5):
					m.cam_yaw = yaw_c; m.cam_yaw_smooth = yaw_c
					break
			m.facing_dir = Vector2(-sin(m.cam_yaw), -cos(m.cam_yaw))
			m.char_pos = pad_pos89 + Vector3(2.2, 0.0, 0.6)
			m.char_pos.y = m.city.get_floor_height(m.char_pos.x, m.char_pos.z, 0.3)
			m._update_updraft_pads(0.016, false)
			m.hero.abort_action()
			m.hero.position = m.char_pos
			m.hero.update_hero(0.05, m.facing_dir, 0.0, true, 0.0, false, false, false)
			m.char_shadow.position = Vector3(m.char_pos.x + 0.12, m.char_pos.y + 0.02, m.char_pos.z + 0.10)
			m.char_shadow.scale = Vector3.ONE
			if m.missions and m.missions.minimap_widget:
				m.missions.update_missions(0.016, m.char_pos, m.facing_dir, [])
				var mc89 = m.missions.minimap_widget as MissionSystem.MinimapCanvas
				var proj89 := mc89.world_to_minimap(Vector2(pad_pos89.x, pad_pos89.z))
				mc89.hover_local = proj89["pos"] if bool(proj89["inside"]) else proj89["clamped"]
				mc89.hover_active = true
				mc89.queue_redraw()
			m.cam_look_pos = pad_pos89 + Vector3(0.0, 0.9, 0.0)
			var h_f89 = cos(m.cam_pitch) * m.cam_dist_smooth
			var v_f89 = sin(m.cam_pitch) * m.cam_dist_smooth
			m.cam.position = m.cam_look_pos + Vector3(sin(m.cam_yaw) * h_f89, v_f89, cos(m.cam_yaw) * h_f89)
			m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w89 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint90_updraft_waypoint":
		if m.pause_menu and lang_env == "":
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_zoom = 0.40
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_pitch = 0.34
		m.lv = 3; m.exp_cur = 120; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 124.0; m.ck = 112.0; m.score = 4480
		if not m._updraft_pads.is_empty():
			var pad90: Dictionary = m._updraft_pads[0]
			var pad_pos90: Vector3 = pad90["pos"]
			pad90["phase"] = 0.52
			for yaw_c in [0.45, -0.45, 1.15, -1.15, 2.0, -2.0, PI]:
				var h_c90 = cos(m.cam_pitch) * m.cam_dist_smooth
				var v_c90 = sin(m.cam_pitch) * m.cam_dist_smooth
				var c_try := pad_pos90 + Vector3(sin(yaw_c) * h_c90, v_c90, cos(yaw_c) * h_c90)
				var m1 := pad_pos90.lerp(c_try, 0.5)
				if not m.city.is_blocked(c_try.x, c_try.z, 1.6, 0.5) and not m.city.is_blocked(m1.x, m1.z, 1.4, 0.5):
					m.cam_yaw = yaw_c; m.cam_yaw_smooth = yaw_c
					break
			m.facing_dir = Vector2(-sin(m.cam_yaw), -cos(m.cam_yaw))
			m.char_pos = pad_pos90 + Vector3(2.2, 0.0, 0.6)
			m.char_pos.y = m.city.get_floor_height(m.char_pos.x, m.char_pos.z, 0.3)
			m._update_updraft_pads(0.016, false)
			m.hero.abort_action()
			m.hero.position = m.char_pos
			m.hero.update_hero(0.05, m.facing_dir, 0.0, true, 0.0, false, false, false)
			m.char_shadow.position = Vector3(m.char_pos.x + 0.12, m.char_pos.y + 0.02, m.char_pos.z + 0.10)
			m.char_shadow.scale = Vector3.ONE
			if m.missions and m.missions.minimap_widget:
				m.missions.update_missions(0.016, m.char_pos, m.facing_dir, [])
				var mc90 = m.missions.minimap_widget as MissionSystem.MinimapCanvas
				var proj90 := mc90.world_to_minimap(Vector2(pad_pos90.x, pad_pos90.z))
				var click_pos90: Vector2 = proj90["pos"] if bool(proj90["inside"]) else proj90["clamped"]
				mc90.hover_local = click_pos90
				mc90.hover_active = true
				m.missions._on_minimap_ping(click_pos90)
				m.missions.update_missions(0.016, m.char_pos, m.facing_dir, [])
			m.cam_look_pos = pad_pos90 + Vector3(0.0, 0.9, 0.0)
			var h_f90 = cos(m.cam_pitch) * m.cam_dist_smooth
			var v_f90 = sin(m.cam_pitch) * m.cam_dist_smooth
			m.cam.position = m.cam_look_pos + Vector3(sin(m.cam_yaw) * h_f90, v_f90, cos(m.cam_yaw) * h_f90)
			m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w90 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint91_updraft_autoclear":
		if m.pause_menu and lang_env == "":
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_zoom = 0.36
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_pitch = 0.30
		m.lv = 3; m.exp_cur = 120; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 124.0; m.ck = 112.0; m.score = 4620
		if not m._updraft_pads.is_empty():
			var pad91: Dictionary = m._updraft_pads[mini(2, m._updraft_pads.size() - 1)]
			var pad_pos91: Vector3 = pad91["pos"]
			for yaw_c in [0.35, -0.35, 1.1, -1.1, 2.0, -2.0, PI]:
				var h_c91 = cos(m.cam_pitch) * m.cam_dist_smooth
				var v_c91 = sin(m.cam_pitch) * m.cam_dist_smooth
				var c_try := pad_pos91 + Vector3(sin(yaw_c) * h_c91, v_c91, cos(yaw_c) * h_c91)
				var m1 := pad_pos91.lerp(c_try, 0.5)
				if not m.city.is_blocked(c_try.x, c_try.z, 1.6, 0.5) and not m.city.is_blocked(m1.x, m1.z, 1.4, 0.5):
					m.cam_yaw = yaw_c; m.cam_yaw_smooth = yaw_c
					break
			m.facing_dir = Vector2(-sin(m.cam_yaw), -cos(m.cam_yaw))
			if m.missions:
				m.missions.update_missions(0.016, pad_pos91 + Vector3(12.0, 0.0, 0.0), m.facing_dir, [])
				m.missions.ping_waypoint_at(pad_pos91)
			m.char_pos = pad_pos91
			m._update_updraft_pads(0.016, true)
			m.hero.abort_action()
			m.char_pos.y = pad_pos91.y + 1.85
			m.hero.position = m.char_pos
			m.hero.update_hero(0.05, m.facing_dir, 0.35, false, m.char_vy, false, false, false)
			var sh_s91 = clampf(1.0 - maxf(0.0, m.char_pos.y - pad_pos91.y) * 0.20, 0.45, 1.0)
			m.char_shadow.position = Vector3(m.char_pos.x + 0.12, pad_pos91.y + 0.02, m.char_pos.z + 0.10)
			m.char_shadow.scale = Vector3(sh_s91, 1.0, sh_s91)
			if m.missions:
				m.missions.update_missions(0.016, m.char_pos, m.facing_dir, [])
			m.cam_look_pos = pad_pos91 + Vector3(0.0, 1.1, 0.0)
			var h_f91 = cos(m.cam_pitch) * m.cam_dist_smooth
			var v_f91 = sin(m.cam_pitch) * m.cam_dist_smooth
			m.cam.position = m.cam_look_pos + Vector3(sin(m.cam_yaw) * h_f91, v_f91, cos(m.cam_yaw) * h_f91)
			m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w91 in 4:
			await get_tree().process_frame
	elif pose_env in ["sprint92_wind_glide", "sprint93_glide_hud"]:
		if m.pause_menu and lang_env == "":
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_zoom = 0.46
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_pitch = 0.30
		m.lv = 3; m.exp_cur = 120; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 124.0; m.ck = 112.0; m.score = 4850
		if not m._updraft_pads.is_empty():
			var pad92: Dictionary = m._updraft_pads[mini(2, m._updraft_pads.size() - 1)]
			var pad_pos92: Vector3 = pad92["pos"]
			for yaw_c in [0.35, -0.35, 1.1, -1.1, 2.0, -2.0, PI]:
				var h_c92 = cos(m.cam_pitch) * m.cam_dist_smooth
				var v_c92 = sin(m.cam_pitch) * m.cam_dist_smooth
				var c_try := pad_pos92 + Vector3(sin(yaw_c) * h_c92, v_c92, cos(yaw_c) * h_c92)
				var m1 := pad_pos92.lerp(c_try, 0.5)
				if not m.city.is_blocked(c_try.x, c_try.z, 1.6, 0.5) and not m.city.is_blocked(m1.x, m1.z, 1.4, 0.5):
					m.cam_yaw = yaw_c; m.cam_yaw_smooth = yaw_c
					break
			m.facing_dir = Vector2(-sin(m.cam_yaw), -cos(m.cam_yaw))
			m.char_pos = pad_pos92
			m.updraft_glide_t = 1.6 if pose_env == "sprint92_wind_glide" else 1.3
			m.updraft_wind_dash_active = false
			m.updraft_wind_dash_used = false
			m.hero.abort_action()
			m.char_pos.y = pad_pos92.y + 1.55
			m.char_vy = -1.8
			m.is_grounded = false
			m.dash_cd = 0.0
			if pose_env == "sprint92_wind_glide":
				m._do_dash()
				if m.vfx:
					m.vfx._process(0.12)
			m.hero.position = m.char_pos
			m.hero.update_hero(0.05, m.facing_dir, 0.85 if pose_env == "sprint92_wind_glide" else 0.0, false, m.char_vy, false, false, false)
			var sh_s92 = clampf(1.0 - maxf(0.0, m.char_pos.y - pad_pos92.y) * 0.20, 0.45, 1.0)
			m.char_shadow.position = Vector3(m.char_pos.x + 0.12, pad_pos92.y + 0.02, m.char_pos.z + 0.10)
			m.char_shadow.scale = Vector3(sh_s92, 1.0, sh_s92)
			m.cam_look_pos = m.char_pos + Vector3(0.0, 1.35, 0.0)
			var h_f92 = cos(m.cam_pitch) * m.cam_dist_smooth
			var v_f92 = sin(m.cam_pitch) * m.cam_dist_smooth
			m.cam.position = m.cam_look_pos + Vector3(sin(m.cam_yaw) * h_f92, v_f92, cos(m.cam_yaw) * h_f92)
			m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w92 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint8_boss_phase2" or pose_env == "sprint64_boss_phase2":
		m.cam_zoom = 0.72
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.lv = 3; m.exp_cur = 80; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 110.0; m.ck = 88.0; m.score = 2460; m.combo_hits = 10; m.parry_streak = 2; m.parry_streak_t = 3.4
		m.best_score = 2460; m.best_rank = "S"; m.best_streak = 3; m.best_combo = 12
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		var boss_cap8: Dictionary = {}
		if m.enemies:
			var b_list8: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list8.is_empty():
				boss_cap8 = b_list8[0]
				var b_xz8: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x - 1.8, m.char_pos.z - 5.2), 0.0, 8.0)
				var b_fy8: float = m.city.get_floor_height(b_xz8.x, b_xz8.y, m.char_pos.y)
				boss_cap8["pos"] = Vector3(b_xz8.x, b_fy8, b_xz8.y)
				boss_cap8["node"].position = boss_cap8["pos"]
				boss_cap8["facing"] = Vector2(m.char_pos.x - b_xz8.x, m.char_pos.z - b_xz8.y).normalized()
				m.facing_dir = -boss_cap8["facing"]
				boss_cap8["hp"] = float(boss_cap8["max_hp"]) * 0.60
		for _w in 16:
			await get_tree().process_frame
		if m.enemies and not boss_cap8.is_empty():
			m.enemies._damage_enemy(boss_cap8, float(boss_cap8["max_hp"]) * 0.25, boss_cap8["facing"], 0.0, true, 30.0)
			boss_cap8["state"] = "aoe_windup"
			boss_cap8["state_t"] = 0.55
			boss_cap8["hit_pending"] = false
			m.enemies._spawn_boss_shurikens(boss_cap8["pos"], boss_cap8["facing"], boss_cap8)
			for pr in m.enemies.enemy_shurikens:
				var pn: MeshInstance3D = pr["node"]
				var pd: Vector2 = pr["dir"]
				pn.position += Vector3(pd.x, 0.0, pd.y) * 1.1
		for i in 2:
			await get_tree().process_frame
	elif pose_env == "sprint65_kunai_telegraph":
		m.cam_zoom = 0.66
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.lv = 3; m.exp_cur = 80; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 115.0; m.ck = 95.0; m.score = 1480; m.combo_hits = 5; m.parry_streak = 1; m.parry_streak_t = 2.8
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		var r_cap65: Dictionary = {}
		if m.enemies:
			var r_list65: Array = m.enemies.enemies.filter(func(x): return x.get("kind", "") == "ranged" and not x["dead"])
			if not r_list65.is_empty():
				r_cap65 = r_list65[0]
				var r_xz65: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x + 1.8, m.char_pos.z - 6.8), 0.0, 8.0)
				var r_fy65: float = m.city.get_floor_height(r_xz65.x, r_xz65.y, m.char_pos.y)
				r_cap65["pos"] = Vector3(r_xz65.x, r_fy65, r_xz65.y)
				r_cap65["node"].position = r_cap65["pos"]
				r_cap65["facing"] = Vector2(m.char_pos.x - r_xz65.x, m.char_pos.z - r_xz65.y).normalized()
				m.facing_dir = -r_cap65["facing"]
				r_cap65["shuriken_cd"] = 99.0
		for _w in 16:
			await get_tree().process_frame
		if m.enemies and not r_cap65.is_empty():
			r_cap65["state"] = "kunai_windup"
			r_cap65["state_t"] = 0.16
			r_cap65["hit_pending"] = true
			r_cap65["node"].trigger_action("Throw")
			m.enemies._update_kunai_telegraph(r_cap65, r_cap65["pos"], m.char_pos, 0.76)
		for i in 2:
			await get_tree().process_frame
	elif pose_env == "sprint66_boss_fan_telegraph":
		m.cam_zoom = 0.68
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.lv = 4; m.exp_cur = 110; m.exp_next = 230; m.max_hp = 140.0; m.max_ck = 140.0
		m.hp = 122.0; m.ck = 104.0; m.score = 2140; m.combo_hits = 7; m.parry_streak = 2; m.parry_streak_t = 3.1
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		var boss_cap66: Dictionary = {}
		if m.enemies:
			var b_list66: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list66.is_empty():
				boss_cap66 = b_list66[0]
				var b_xz66: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x + 1.8, m.char_pos.z - 8.4), 0.0, 8.0)
				var b_fy66: float = m.city.get_floor_height(b_xz66.x, b_xz66.y, m.char_pos.y)
				boss_cap66["pos"] = Vector3(b_xz66.x, b_fy66, b_xz66.y)
				boss_cap66["node"].position = boss_cap66["pos"]
				boss_cap66["facing"] = Vector2(m.char_pos.x - b_xz66.x, m.char_pos.z - b_xz66.y).normalized()
				m.facing_dir = -boss_cap66["facing"]
				boss_cap66["shuriken_cd"] = 99.0
		for _w in 16:
			await get_tree().process_frame
		if m.enemies and not boss_cap66.is_empty():
			boss_cap66["state"] = "kunai_windup"
			boss_cap66["state_t"] = 0.16
			boss_cap66["hit_pending"] = true
			boss_cap66["node"].trigger_action("Throw")
			m.enemies._update_kunai_telegraph(boss_cap66, boss_cap66["pos"], m.char_pos, 0.78)
		for i in 2:
			await get_tree().process_frame
	elif pose_env == "sprint67_parry_deflect":
		m.cam_zoom = 0.68
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.lv = 4; m.exp_cur = 120; m.exp_next = 230; m.max_hp = 140.0; m.max_ck = 140.0
		m.hp = 126.0; m.ck = 115.0; m.score = 2480; m.combo_hits = 9; m.parry_streak = 3; m.parry_streak_t = 3.4
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		var boss_cap67: Dictionary = {}
		if m.enemies:
			var b_list67: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list67.is_empty():
				boss_cap67 = b_list67[0]
				var b_xz67: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x + 1.6, m.char_pos.z - 8.2), 0.0, 8.0)
				var b_fy67: float = m.city.get_floor_height(b_xz67.x, b_xz67.y, m.char_pos.y)
				boss_cap67["pos"] = Vector3(b_xz67.x, b_fy67, b_xz67.y)
				boss_cap67["node"].position = boss_cap67["pos"]
				boss_cap67["facing"] = Vector2(m.char_pos.x - b_xz67.x, m.char_pos.z - b_xz67.y).normalized()
				m.facing_dir = -boss_cap67["facing"]
				boss_cap67["shuriken_cd"] = 99.0
				m.enemies._damage_enemy(boss_cap67, float(boss_cap67["max_hp"]) * 0.60, Vector2(0, -1), 0.0, false, 20.0)
				m.enemies._sync_boss_aura(true, boss_cap67["pos"], 0.1)
		for _w in 16:
			await get_tree().process_frame
		if m.enemies and not boss_cap67.is_empty():
			m.enemies._spawn_boss_shurikens(boss_cap67["pos"], boss_cap67["facing"], boss_cap67)
			if m.enemies.enemy_shurikens.size() >= 5:
				var mid_s: Dictionary = m.enemies.enemy_shurikens[2]
				var mid_n: MeshInstance3D = mid_s["node"]
				mid_n.position = m.char_pos + Vector3(m.facing_dir.x * 1.4, 1.1, m.facing_dir.y * 1.4)
				m.enemies._deflect_projectile(mid_s, mid_n)
				for si in m.enemies.enemy_shurikens.size():
					if si != 2:
						var sn: MeshInstance3D = m.enemies.enemy_shurikens[si]["node"]
						var sd: Vector2 = m.enemies.enemy_shurikens[si]["dir"]
						sn.position = boss_cap67["pos"] + Vector3(sd.x * 3.6, 1.1, sd.y * 3.6)
			if m.vfx:
				m.vfx.spawn_shockwave(m.char_pos, Color(1.0, 0.85, 0.25), 2.8, 0.35)
				m.vfx.spawn_damage_num(m.char_pos, "PARRY x3! +30 CK", Color(1.0, 0.9, 0.3), 1.2)
		for i in 2:
			await get_tree().process_frame
	elif pose_env == "sprint68_multi_deflect":
		m.cam_zoom = 0.68
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.lv = 4; m.exp_cur = 140; m.exp_next = 230; m.max_hp = 140.0; m.max_ck = 140.0
		m.hp = 132.0; m.ck = 125.0; m.score = 2760; m.combo_hits = 11; m.parry_streak = 3; m.parry_streak_t = 3.5
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		var boss_cap68: Dictionary = {}
		if m.enemies:
			var b_list68: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list68.is_empty():
				boss_cap68 = b_list68[0]
				var b_xz68: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x + 1.6, m.char_pos.z - 8.2), 0.0, 8.0)
				var b_fy68: float = m.city.get_floor_height(b_xz68.x, b_xz68.y, m.char_pos.y)
				boss_cap68["pos"] = Vector3(b_xz68.x, b_fy68, b_xz68.y)
				boss_cap68["node"].position = boss_cap68["pos"]
				boss_cap68["facing"] = Vector2(m.char_pos.x - b_xz68.x, m.char_pos.z - b_xz68.y).normalized()
				m.facing_dir = -boss_cap68["facing"]
				boss_cap68["shuriken_cd"] = 99.0
				m.enemies._damage_enemy(boss_cap68, float(boss_cap68["max_hp"]) * 0.60, Vector2(0, -1), 0.0, false, 20.0)
				m.enemies._sync_boss_aura(true, boss_cap68["pos"], 0.1)
		for _w in 16:
			await get_tree().process_frame
		if m.enemies and not boss_cap68.is_empty():
			m.enemies._spawn_boss_shurikens(boss_cap68["pos"], boss_cap68["facing"], boss_cap68)
			if m.enemies.enemy_shurikens.size() >= 5:
				var parry_origin = m.char_pos + Vector3(m.facing_dir.x * 1.4, 1.1, m.facing_dir.y * 1.4)
				var side_dir = Vector2(-m.facing_dir.y, m.facing_dir.x)
				m.enemies.enemy_shurikens[1]["node"].position = parry_origin + Vector3(side_dir.x * -0.55, 0.0, side_dir.y * -0.55)
				m.enemies.enemy_shurikens[2]["node"].position = parry_origin
				m.enemies.enemy_shurikens[3]["node"].position = parry_origin + Vector3(side_dir.x * 0.55, 0.0, side_dir.y * 0.55)
				for si in [0, 4]:
					var sn: MeshInstance3D = m.enemies.enemy_shurikens[si]["node"]
					var sd: Vector2 = m.enemies.enemy_shurikens[si]["dir"]
					sn.position = boss_cap68["pos"] + Vector3(sd.x * 4.2, 1.1, sd.y * 4.2)
				m.enemies._deflect_projectile(m.enemies.enemy_shurikens[2], m.enemies.enemy_shurikens[2]["node"])
			if m.vfx:
				m.vfx.spawn_shockwave(m.char_pos, Color(1.0, 0.85, 0.25), 2.8, 0.35)
		for i in 2:
			await get_tree().process_frame
	elif pose_env == "sprint11_clones":
		m.cam_zoom = 0.68
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.lv = 3; m.exp_cur = 65; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 118.0; m.ck = 80.0; m.score = 2180; m.combo_hits = 8; m.parry_streak = 2; m.parry_streak_t = 3.2
		m.best_score = 2640; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 14; m.best_wave = 3
		m.facing_dir = Vector2(0.0, -1.0)
		if m.enemies:
			var melee_list: Array = m.enemies.enemies.filter(func(x): return not x["dead"] and not x["is_boss"])
			var spots := [Vector2(-1.8, -4.4), Vector2(1.9, -4.8), Vector2(0.2, -5.8)]
			for si in mini(melee_list.size(), spots.size()):
				var ec: Dictionary = melee_list[si]
				var exz: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x, m.char_pos.z) + spots[si], 0.0, 8.0)
				var efy: float = m.city.get_floor_height(exz.x, exz.y, m.char_pos.y)
				ec["pos"] = Vector3(exz.x, efy, exz.y)
				ec["node"].position = ec["pos"]
				ec["facing"] = Vector2(m.char_pos.x - exz.x, m.char_pos.z - exz.y).normalized()
		for _w in 14:
			await get_tree().process_frame
		m._spawn_clones()
		m.skill_cds["clones"] = 7.6
		for _cstep in 8:
			await get_tree().process_frame
		if m.vfx:
			m.vfx.spawn_hiraishin_flash(m.char_pos + Vector3(-1.4, 0.0, 0.4), m.char_pos + Vector3(0.4, 0.0, -2.0))
			m.vfx.spawn_shockwave(m.char_pos, Color(1.0, 0.94, 0.68), 3.4, 0.45)
		if m.missions:
			m.missions.show_toast("Shadow Clone Jutsu! (x3 Clones)" if m.lang_code == "en" else "Ảnh Phân Thân! (x3 Phân thân)", Color(1.0, 0.88, 0.34))
		for _w2 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint13_ramen_drone":
		m.cam_zoom = 0.62
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = 0.35; m.cam_yaw_smooth = 0.35; m.cam_pitch = 0.48
		m.lv = 3; m.exp_cur = 72; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 130.0; m.ck = 130.0; m.score = 1920; m.combo_hits = 6; m.parry_streak = 2; m.parry_streak_t = 3.2
		m.best_score = 2640; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 14; m.best_wave = 3
		m.ramen_buff_t = 18.4; m.ramen_cd = 28.4
		if m.city:
			var r_xz = m.city.find_clear_ground(Vector2(m.city.ramen_pos.x - 1.6, m.city.ramen_pos.z + 2.2), 0.0, 4.0)
			var r_fy = m.city.get_floor_height(r_xz.x, r_xz.y, 0.25)
			m.char_pos = Vector3(r_xz.x, r_fy, r_xz.y)
			m.hero.position = m.char_pos
			m.facing_dir = Vector2(m.city.ramen_pos.x - r_xz.x, m.city.ramen_pos.z - r_xz.y).normalized()
			m.cam_look_pos = m.char_pos + Vector3(0.5, 1.0, -0.8)
		for _w in 12:
			await get_tree().process_frame
		if m.vfx and m.city:
			m.vfx.spawn_shockwave(m.city.ramen_pos, Color(1.0, 0.72, 0.24), 2.8, 0.50)
			m.vfx.spawn_damage_num(m.char_pos + Vector3(0.0, 0.9, 0.0), "+RAMEN BUFF!", Color(1.0, 0.84, 0.30), 1.05)
		if m.missions:
			var fb := "Ichiraku Ramen: Full HP/CK + Ramen Stamina (%ds)!"
			var msg = (m.pause_menu.tr_loc("TOAST_RAMEN_BUFF", fb) % int(m.RAMEN_BUFF_DURATION)) if m.pause_menu else (fb % int(m.RAMEN_BUFF_DURATION))
			m.missions.show_toast(msg, Color(1.0, 0.82, 0.34))
		for _w2 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint14_drone_minimap":
		m.cam_mode = 1
		m.drone_dist = 92.0
		m.cam_dist_smooth = m.drone_dist
		m.cam_yaw = 0.42; m.cam_yaw_smooth = 0.42; m.cam_pitch = 0.68
		m.lv = 3; m.exp_cur = 85; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 130.0; m.ck = 122.0; m.score = 2850; m.combo_hits = 8; m.parry_streak = 2; m.parry_streak_t = 3.4
		m.best_score = 3200; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 14; m.best_wave = 3
		m.ramen_buff_t = 14.5
		if m.city:
			var p_xz = m.city.find_clear_ground(Vector2(m.city.ramen_pos.x - 42.0, m.city.ramen_pos.z + 36.0), 0.0, 8.0)
			var p_fy = m.city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			m.char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			m.hero.position = m.char_pos
			m.drone_target = Vector3(m.city.ramen_pos.x - 16.0, 8.0, m.city.ramen_pos.z + 12.0)
			m.clamp_drone_view()
			var h_c = cos(m.cam_pitch) * m.drone_dist
			var v_c = sin(m.cam_pitch) * m.drone_dist
			m.cam.position = m.drone_target + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
			m.cam_look_pos = m.drone_target + Vector3(0.0, 1.0, 0.0)
		for _w in 18:
			await get_tree().process_frame
	elif pose_env == "sprint15_minimap_zoom_wp":
		m.cam_mode = 0
		m.cam_zoom = 0.85
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = 0.25; m.cam_yaw_smooth = 0.25; m.cam_pitch = 0.52
		m.lv = 3; m.exp_cur = 92; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 42.0; m.ck = 96.0; m.score = 2940; m.combo_hits = 6; m.ramen_cd = 0.0; m.ramen_buff_t = 0.0
		m.best_score = 3200; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 14; m.best_wave = 3
		if m.city:
			var p_xz = m.city.find_clear_ground(Vector2(m.city.ramen_pos.x - 96.0, m.city.ramen_pos.z - 54.0), 0.0, 12.0)
			var p_fy = m.city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			m.char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			m.hero.position = m.char_pos
			m.facing_dir = Vector2(0.45, -0.89).normalized()
			var wp_xz = m.city.find_clear_ground(Vector2(m.char_pos.x + 11.0, m.char_pos.z - 16.0), 0.0, 8.0)
			if m.missions:
				m.missions.set_minimap_zoom(420.0)
				m.missions.set_waypoint(Vector3(wp_xz.x, 0.3, wp_xz.y))
				m.missions.set_low_hp_aid(true)
				m.missions.show_toast("Minimap Radar: District (420m)", Color(0.36, 0.94, 1.0))
			var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
			var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
			m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
			m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		for _w in 18:
			await get_tree().process_frame
	elif pose_env == "sprint16_minimap_ping":
		m.cam_mode = 0
		m.cam_zoom = 1.0
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = -0.28; m.cam_yaw_smooth = -0.28; m.cam_pitch = 0.42
		m.lv = 3; m.exp_cur = 96; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 114.0; m.ck = 104.0; m.score = 3120; m.combo_hits = 7; m.parry_streak = 2; m.parry_streak_t = 3.2
		m.best_score = 3200; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 14; m.best_wave = 3
		if m.city:
			var p_xz = m.city.find_clear_ground(Vector2(m.city.ramen_pos.x - 96.0, m.city.ramen_pos.z - 54.0), 0.0, 12.0)
			var p_fy = m.city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			m.char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			m.hero.position = m.char_pos
			m.facing_dir = Vector2(0.55, -0.83).normalized()
			if m.missions and m.missions.minimap_widget:
				m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
				var mc_p = m.missions.minimap_widget as MissionSystem.MinimapCanvas
				mc_p.p_xz = m.missions.player_xz
				m.missions.set_minimap_zoom(210.0)
				m.missions._on_minimap_ping(mc_p.size * 0.5 + Vector2(6.5, -5.5))
			var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
			var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
			m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
			m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		for _w in 18:
			await get_tree().process_frame
	elif pose_env == "sprint17_waypoint_compass":
		m.cam_mode = 0
		m.cam_zoom = 1.0
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = -0.25; m.cam_yaw_smooth = -0.25; m.cam_pitch = 0.45
		m.lv = 3; m.exp_cur = 110; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 118.0; m.ck = 112.0; m.score = 3450; m.combo_hits = 8; m.parry_streak = 2; m.parry_streak_t = 3.4
		m.best_score = 3450; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 14; m.best_wave = 3
		if m.city:
			var p_xz = m.city.find_clear_ground(Vector2(m.city.ramen_pos.x - 96.0, m.city.ramen_pos.z - 54.0), 0.0, 12.0)
			var p_fy = m.city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			m.char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			m.hero.position = m.char_pos
			m.facing_dir = Vector2(0.55, -0.83).normalized()
			var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
			var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
			m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
			m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
			m.cam.look_at(m.cam_look_pos, Vector3.UP)
			if m.missions:
				m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
				m.missions.set_minimap_zoom(210.0)
				# Place waypoint behind & left of camera so offscreen compass arrow + XXm appears cleanly on screen edge
				var wp_off = Vector3(m.char_pos.x - 74.0, 0.3, m.char_pos.z + 52.0)
				m.missions.set_waypoint(wp_off)
				m.missions.update_compass(m.cam)
		for _w in 18:
			await get_tree().process_frame
	elif pose_env == "sprint18_lowhp_compass":
		m.cam_mode = 0
		m.cam_zoom = 1.0
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = -0.25; m.cam_yaw_smooth = -0.25; m.cam_pitch = 0.45
		m.lv = 3; m.exp_cur = 115; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 46.0; m.ck = 98.0; m.ramen_cd = 0.0; m.score = 3620; m.combo_hits = 8; m.parry_streak = 2; m.parry_streak_t = 3.4
		m.best_score = 3620; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 14; m.best_wave = 3
		if m.city:
			var p_xz = m.city.find_clear_ground(Vector2(m.city.ramen_pos.x - 96.0, m.city.ramen_pos.z - 54.0), 0.0, 12.0)
			var p_fy = m.city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			m.char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			m.hero.position = m.char_pos
			m.facing_dir = Vector2(0.55, -0.83).normalized()
			var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
			var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
			m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
			m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
			m.cam.look_at(m.cam_look_pos, Vector3.UP)
			if m.missions:
				m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
				m.missions.set_minimap_zoom(210.0)
				var wp_off = Vector3(m.char_pos.x - 80.0, 0.3, m.char_pos.z + 45.0)
				m.missions.set_waypoint(wp_off)
				m.missions.set_low_hp_aid(true)
				m.missions.update_compass(m.cam)
		for _w in 18:
			await get_tree().process_frame
	elif pose_env == "sprint19_objective_compass":
		m.cam_mode = 0
		m.cam_zoom = 1.0
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = -0.25; m.cam_yaw_smooth = -0.25; m.cam_pitch = 0.45
		m.lv = 3; m.exp_cur = 124; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 122.0; m.ck = 114.0; m.ramen_cd = 0.0; m.score = 3840; m.combo_hits = 9; m.parry_streak = 2; m.parry_streak_t = 3.4
		m.best_score = 3840; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 14; m.best_wave = 3
		m.compass_obj = true
		if m.city:
			var p_xz = m.city.find_clear_ground(Vector2(m.city.ramen_pos.x - 96.0, m.city.ramen_pos.z - 54.0), 0.0, 12.0)
			var p_fy = m.city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			m.char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			m.hero.position = m.char_pos
			if m.missions:
				m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
				m.missions.set_compass_obj(true)
				var obj_t = m.missions.get_nearest_objective()
				if not obj_t.is_empty():
					var op: Vector3 = obj_t["pos"]
					var to_obj = Vector2(op.x - m.char_pos.x, op.z - m.char_pos.z)
					if to_obj.length_squared() > 0.1:
						# Camera looks along (-sin(yaw), -cos(yaw)); atan2(to_obj.x, to_obj.y) looks AWAY from nearest objective
						var away_yaw := atan2(to_obj.x, to_obj.y) - 0.45
						m.cam_yaw = away_yaw; m.cam_yaw_smooth = away_yaw
						m.facing_dir = Vector2(-sin(away_yaw), -cos(away_yaw)).normalized()
			var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
			var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
			m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
			m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
			m.cam.look_at(m.cam_look_pos, Vector3.UP)
			if m.missions:
				m.missions.set_minimap_zoom(210.0)
				var back_dir = Vector2(sin(m.cam_yaw), cos(m.cam_yaw)).normalized()
				var left_dir := Vector2(-back_dir.y, back_dir.x)
				var wp_off = Vector3(m.char_pos.x + (back_dir.x * 64.0 + left_dir.x * 58.0), 0.3, m.char_pos.z + (back_dir.y * 64.0 + left_dir.y * 58.0))
				m.missions.set_waypoint(wp_off)
				m.missions.update_compass(m.cam)
		for _w in 18:
			await get_tree().process_frame
	elif pose_env == "sprint20_boss_nearest_bgm":
		m.cam_mode = 0
		m.cam_zoom = 0.88
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = 0.0; m.cam_yaw_smooth = 0.0; m.cam_pitch = 0.44
		m.lv = 3; m.exp_cur = 140; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 116.0; m.ck = 108.0; m.ramen_cd = 0.0; m.score = 4120; m.combo_hits = 10; m.parry_streak = 2; m.parry_streak_t = 3.2
		m.best_score = 4120; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 14; m.best_wave = 3
		m.compass_obj = true; m.bgm_enabled = true
		m._sync_settings_ui()
		if m.city:
			var p_xz = m.city.find_clear_ground(Vector2(m.city.ramen_pos.x - 90.0, m.city.ramen_pos.z - 48.0), 0.0, 12.0)
			var p_fy = m.city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			m.char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			m.hero.position = m.char_pos
			m.facing_dir = Vector2(0.0, -1.0)
		if m.missions:
			m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
			for s20 in m.missions.scrolls:
				s20["done"] = true
				if is_instance_valid(s20["node"]): s20["node"].visible = false
			for l20 in m.missions.landmark_goals:
				l20["done"] = true
				if is_instance_valid(l20["node"]): l20["node"].visible = false
			m.missions.scrolls_done = m.missions.scrolls.size()
			m.missions.landmarks_done = m.missions.landmark_goals.size()
			m.missions.set_compass_obj(true)
			m.missions.clear_waypoint()
		if m.enemies:
			var b_list20: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list20.is_empty():
				var boss20: Dictionary = b_list20[0]
				var b_xz20: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x - 10.0, m.char_pos.z + 22.0), 0.0, 8.0)
				var b_fy20: float = m.city.get_floor_height(b_xz20.x, b_xz20.y, m.char_pos.y)
				boss20["pos"] = Vector3(b_xz20.x, b_fy20, b_xz20.y)
				boss20["node"].position = boss20["pos"]
				boss20["hp"] = float(boss20["max_hp"]) * 0.72
				m.enemies._set_quad_bar(boss20["hp_bar"], 0.72)
		var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		if m.missions:
			m.missions._refresh_tracker()
			m.missions.update_compass(m.cam)
		for _w in 18:
			await get_tree().process_frame
	elif pose_env == "sprint21_boss_ring_duck":
		m.cam_mode = 0
		m.cam_zoom = 0.78
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = 0.14; m.cam_yaw_smooth = 0.14; m.cam_pitch = 0.44
		m.lv = 3; m.exp_cur = 152; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 114.0; m.ck = 102.0; m.ramen_cd = 0.0; m.score = 4480; m.combo_hits = 11; m.parry_streak = 2; m.parry_streak_t = 3.4
		m.best_score = 4480; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 14; m.best_wave = 3
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		if m.city:
			var p_xz = m.city.find_clear_ground(Vector2(m.city.ramen_pos.x - 90.0, m.city.ramen_pos.z - 48.0), 0.0, 12.0)
			var p_fy = m.city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			m.char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			m.hero.position = m.char_pos
			m.facing_dir = Vector2(-0.18, -0.98).normalized()
		if m.missions:
			m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
			m.missions.set_minimap_zoom(210.0)
			m.missions.clear_waypoint()
		var boss_cap21: Dictionary = {}
		if m.enemies:
			var b_list21: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list21.is_empty():
				boss_cap21 = b_list21[0]
				var b_xz21: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x - 4.0, m.char_pos.z - 16.0), 0.0, 8.0)
				var b_fy21: float = m.city.get_floor_height(b_xz21.x, b_xz21.y, m.char_pos.y)
				boss_cap21["pos"] = Vector3(b_xz21.x, b_fy21, b_xz21.y)
				boss_cap21["node"].position = boss_cap21["pos"]
				boss_cap21["facing"] = Vector2(m.char_pos.x - b_xz21.x, m.char_pos.z - b_xz21.y).normalized()
				boss_cap21["hp"] = float(boss_cap21["max_hp"]) * 0.60
			var mob_list21: Array = m.enemies.enemies.filter(func(x): return not x["is_boss"] and not x["dead"])
			var mob_offsets := [Vector2(48.0, -64.0), Vector2(-72.0, 38.0), Vector2(68.0, 48.0)]
			for mi in mini(mob_list21.size(), mob_offsets.size()):
				var me21: Dictionary = mob_list21[mi]
				var mxz = m.city.find_clear_ground(Vector2(m.char_pos.x, m.char_pos.z) + mob_offsets[mi], 0.0, 10.0)
				var mfy = m.city.get_floor_height(mxz.x, mxz.y, m.char_pos.y)
				me21["pos"] = Vector3(mxz.x, mfy, mxz.y)
				me21["node"].position = me21["pos"]
		var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w in 12:
			await get_tree().process_frame
		if m.enemies and not boss_cap21.is_empty():
			m.enemies._damage_enemy(boss_cap21, float(boss_cap21["max_hp"]) * 0.25, boss_cap21["facing"], 0.0, true, 25.0)
		for _w2 in 8:
			await get_tree().process_frame
	elif pose_env == "sprint22_boss_ping_legend":
		m.cam_mode = 0
		m.cam_zoom = 0.80
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = -0.24; m.cam_yaw_smooth = -0.24; m.cam_pitch = 0.44
		m.lv = 3; m.exp_cur = 158; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 118.0; m.ck = 104.0; m.ramen_cd = 0.0; m.score = 4680; m.combo_hits = 12; m.parry_streak = 2; m.parry_streak_t = 3.4
		m.best_score = 4680; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 14; m.best_wave = 3
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		if m.city:
			var p_xz = m.city.find_clear_ground(Vector2(m.city.ramen_pos.x - 90.0, m.city.ramen_pos.z - 48.0), 0.0, 12.0)
			var p_fy = m.city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			m.char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			m.hero.position = m.char_pos
			m.facing_dir = Vector2(0.45, -0.89).normalized()
		if m.missions:
			m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
			m.missions.set_minimap_zoom(210.0)
			m.missions.clear_waypoint()
		var boss_cap22: Dictionary = {}
		if m.enemies:
			var b_list22: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list22.is_empty():
				boss_cap22 = b_list22[0]
				var b_xz22: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x + 11.0, m.char_pos.z - 22.0), 0.0, 8.0)
				var b_fy22: float = m.city.get_floor_height(b_xz22.x, b_xz22.y, m.char_pos.y)
				boss_cap22["pos"] = Vector3(b_xz22.x, b_fy22, b_xz22.y)
				boss_cap22["node"].position = boss_cap22["pos"]
				boss_cap22["facing"] = Vector2(m.char_pos.x - b_xz22.x, m.char_pos.z - b_xz22.y).normalized()
				boss_cap22["hp"] = float(boss_cap22["max_hp"]) * 0.60
		var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w in 12:
			await get_tree().process_frame
		if m.enemies and not boss_cap22.is_empty():
			m.enemies._damage_enemy(boss_cap22, float(boss_cap22["max_hp"]) * 0.25, boss_cap22["facing"], 0.0, true, 25.0)
		var mc22 = m.missions.minimap_widget as MissionSystem.MinimapCanvas if (m.missions and m.missions.minimap_widget) else null
		for _w2 in 24:
			await get_tree().process_frame
			if mc22 and not mc22.radar_pings.is_empty() and float(mc22.radar_pings[0]["t"]) >= 0.42:
				break
	elif pose_env == "sprint23_vi_ripples":
		m.cam_mode = 0
		m.cam_zoom = 0.80
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = -0.24; m.cam_yaw_smooth = -0.24; m.cam_pitch = 0.44
		m.lv = 3; m.exp_cur = 158; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 118.0; m.ck = 104.0; m.ramen_cd = 0.0; m.score = 4680; m.combo_hits = 12; m.parry_streak = 2; m.parry_streak_t = 3.4
		m.best_score = 4680; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 14; m.best_wave = 3
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		if m.city:
			var p_xz = m.city.find_clear_ground(Vector2(m.city.ramen_pos.x - 90.0, m.city.ramen_pos.z - 48.0), 0.0, 12.0)
			var p_fy = m.city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			m.char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			m.hero.position = m.char_pos
			m.facing_dir = Vector2(0.25, -0.97).normalized()
		if m.missions:
			m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
			m.missions.set_minimap_zoom(210.0)
			m.missions.clear_waypoint()
		var boss_cap23: Dictionary = {}
		if m.enemies:
			var b_list23: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
			if not b_list23.is_empty():
				boss_cap23 = b_list23[0]
				var b_xz23: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x + 28.0, m.char_pos.z - 42.0), 0.0, 8.0)
				var b_fy23: float = m.city.get_floor_height(b_xz23.x, b_xz23.y, m.char_pos.y)
				boss_cap23["pos"] = Vector3(b_xz23.x, b_fy23, b_xz23.y)
				boss_cap23["node"].position = boss_cap23["pos"]
				boss_cap23["facing"] = Vector2(m.char_pos.x - b_xz23.x, m.char_pos.z - b_xz23.y).normalized()
		var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		m._ping_boss_spawns(true)
		if m.missions:
			var wp_xz23: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x - 16.0, m.char_pos.z - 22.0), 0.0, 8.0)
			var wp_fy23: float = m.city.get_floor_height(wp_xz23.x, wp_xz23.y, m.char_pos.y)
			m.missions.toggle_or_set_waypoint(Vector3(wp_xz23.x, wp_fy23, wp_xz23.y), false)
		var mc23 = m.missions.minimap_widget as MissionSystem.MinimapCanvas if (m.missions and m.missions.minimap_widget) else null
		for _w2 in 24:
			await get_tree().process_frame
			if mc23 and mc23.radar_pings.size() >= 2 and float(mc23.radar_pings[0]["t"]) >= 0.34:
				break
	elif pose_env == "sprint24_minimap_hover_ripple":
		if m.pause_menu and lang_env == "":
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_zoom = 0.82
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = -0.22; m.cam_yaw_smooth = -0.22; m.cam_pitch = 0.44
		m.lv = 3; m.exp_cur = 158; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 122.0; m.ck = 112.0; m.ramen_cd = 0.0; m.score = 5120; m.combo_hits = 14; m.parry_streak = 2; m.parry_streak_t = 3.2
		m.best_score = 5120; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 14; m.best_wave = 3
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		if m.city:
			var p_xz = m.city.find_clear_ground(Vector2(m.city.ramen_pos.x - 82.0, m.city.ramen_pos.z - 42.0), 0.0, 12.0)
			var p_fy = m.city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			m.char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			m.hero.position = m.char_pos
			m.facing_dir = Vector2(0.28, -0.96).normalized()
		if m.missions:
			m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
			m.missions.set_minimap_zoom(210.0)
			m.missions.clear_waypoint()
		var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		var mc24 = m.missions.minimap_widget as MissionSystem.MinimapCanvas if (m.missions and m.missions.minimap_widget) else null
		if mc24:
			mc24.clear_radar_pings()
			var defeat_pos = m.char_pos + Vector3(-42.0, 0.0, 32.0)
			if m.enemies:
				var b_list24: Array = m.enemies.enemies.filter(func(x): return x["is_boss"] and not x["dead"])
				if not b_list24.is_empty():
					var boss_cap24: Dictionary = b_list24[0]
					boss_cap24["hp"] = 1.0
					var b_xz24: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x - 42.0, m.char_pos.z + 32.0), 0.0, 8.0)
					var b_fy24: float = m.city.get_floor_height(b_xz24.x, b_xz24.y, m.char_pos.y)
					boss_cap24["pos"] = Vector3(b_xz24.x, b_fy24, b_xz24.y)
					boss_cap24["node"].position = boss_cap24["pos"]
					defeat_pos = boss_cap24["pos"]
					m.enemies._damage_enemy(boss_cap24, 50.0, Vector2(0, 1), 0.0, false, 0.0)
				else:
					m.missions.trigger_radar_ping(defeat_pos, Color(1.0, 0.85, 0.25), 1.4)
			else:
				m.missions.trigger_radar_ping(defeat_pos, Color(1.0, 0.85, 0.25), 1.4)
			var mm24 := InputEventMouseMotion.new()
			var hover_pt24 := Vector2(142.0, 52.0)
			var win_pt24: Vector2 = get_viewport().get_final_transform() * (mc24.get_global_rect().position + hover_pt24)
			mm24.position = win_pt24
			mm24.global_position = win_pt24
			get_viewport().push_input(mm24)
		for _w2 in 24:
			await get_tree().process_frame
			if mc24 and not mc24.radar_pings.is_empty() and float(mc24.radar_pings[0]["t"]) >= 0.36 and mc24.hover_active:
				break
	elif pose_env == "sprint25_minimap_snap":
		if m.pause_menu and lang_env == "":
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_zoom = 0.82
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = -0.22; m.cam_yaw_smooth = -0.22; m.cam_pitch = 0.44
		m.lv = 3; m.exp_cur = 158; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 122.0; m.ck = 112.0; m.ramen_cd = 0.0; m.score = 5340; m.combo_hits = 16; m.parry_streak = 2; m.parry_streak_t = 3.2
		m.best_score = 5340; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 16; m.best_wave = 3
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		if m.city:
			var p_xz = m.city.find_clear_ground(Vector2(m.city.ramen_pos.x - 86.0, m.city.ramen_pos.z + 52.0), 0.0, 12.0)
			var p_fy = m.city.get_floor_height(p_xz.x, p_xz.y, 0.25)
			m.char_pos = Vector3(p_xz.x, p_fy, p_xz.y)
			m.hero.position = m.char_pos
			m.facing_dir = Vector2(0.85, -0.52).normalized()
		if m.missions:
			m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
			m.missions.set_minimap_zoom(210.0)
			m.missions.clear_waypoint()
		var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		var mc25 = m.missions.minimap_widget as MissionSystem.MinimapCanvas if (m.missions and m.missions.minimap_widget) else null
		if mc25 and m.city:
			mc25.clear_radar_pings()
			var r_proj25 = mc25.world_to_minimap(Vector2(m.city.ramen_pos.x, m.city.ramen_pos.z))
			var r_pt25: Vector2 = r_proj25["pos"] if bool(r_proj25["inside"]) else r_proj25["clamped"]
			var mm25 := InputEventMouseMotion.new()
			var win_pt25: Vector2 = get_viewport().get_final_transform() * (mc25.get_global_rect().position + r_pt25 + Vector2(4.0, -3.5))
			mm25.position = win_pt25
			mm25.global_position = win_pt25
			get_viewport().push_input(mm25)
		for _w2 in 24:
			await get_tree().process_frame
			if mc25 and mc25.hover_active and bool(mc25.get_hover_info()["snap_active"]):
				break
	elif pose_env == "sprint26_roof_snap_hint":
		if m.pause_menu and lang_env == "":
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_zoom = 0.84
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = -0.35; m.cam_yaw_smooth = -0.35; m.cam_pitch = 0.42
		m.lv = 3; m.exp_cur = 158; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 124.0; m.ck = 116.0; m.ramen_cd = 0.0; m.score = 5820; m.combo_hits = 18; m.parry_streak = 2; m.parry_streak_t = 3.2
		m.best_score = 5820; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 18; m.best_wave = 3
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		var roof_scroll26 := Vector3.ZERO
		if m.missions:
			for sc26 in m.missions.scrolls:
				if not bool(sc26.get("done", false)) and (bool(sc26.get("rooftop", false)) or (sc26["pos"] as Vector3).y >= 3.5):
					roof_scroll26 = sc26["pos"]
					break
		if m.city:
			var base26 = Vector2(roof_scroll26.x - 52.0, roof_scroll26.z + 36.0) if roof_scroll26 != Vector3.ZERO else m.city.spawn_xz
			var p_xz26 = m.city.find_clear_ground(base26, 0.0, 14.0)
			var p_fy26 = m.city.get_floor_height(p_xz26.x, p_xz26.y, 0.25)
			m.char_pos = Vector3(p_xz26.x, p_fy26, p_xz26.y)
			m.hero.position = m.char_pos
			if roof_scroll26 != Vector3.ZERO:
				var to_s = Vector2(roof_scroll26.x - m.char_pos.x, roof_scroll26.z - m.char_pos.z)
				if to_s.length_squared() > 0.01:
					m.facing_dir = to_s.normalized()
					m.hero.rotation.y = atan2(-m.facing_dir.x, -m.facing_dir.y)
		if m.missions:
			m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
			m.missions.set_minimap_zoom(210.0)
			m.missions.clear_waypoint()
		var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		var mc26 = m.missions.minimap_widget as MissionSystem.MinimapCanvas if (m.missions and m.missions.minimap_widget) else null
		if mc26 and roof_scroll26 != Vector3.ZERO:
			mc26.clear_radar_pings()
			var s_proj26 := mc26.world_to_minimap(Vector2(roof_scroll26.x, roof_scroll26.z))
			var s_pt26: Vector2 = s_proj26["pos"] if bool(s_proj26["inside"]) else s_proj26["clamped"]
			var mm26 := InputEventMouseMotion.new()
			var win_pt26: Vector2 = get_viewport().get_final_transform() * (mc26.get_global_rect().position + s_pt26 + Vector2(5.0, -4.0))
			mm26.position = win_pt26
			mm26.global_position = win_pt26
			get_viewport().push_input(mm26)
		for _w2 in 24:
			await get_tree().process_frame
			if mc26 and mc26.hover_active and bool(mc26.get_hover_info()["snap_active"]) and bool(mc26.get_hover_info()["is_roof"]):
				break
	elif pose_env == "sprint27_card_hover_ping":
		if m.pause_menu and lang_env == "":
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_zoom = 0.84
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = -0.35; m.cam_yaw_smooth = -0.35; m.cam_pitch = 0.42
		m.lv = 3; m.exp_cur = 158; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 48.0; m.ck = 112.0; m.ramen_cd = 0.0; m.score = 6140; m.combo_hits = 14; m.parry_streak = 2; m.parry_streak_t = 3.0
		m.best_score = 6140; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 18; m.best_wave = 3
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		if m.city:
			var r27 = m.city.ramen_pos
			var base27 = Vector2(r27.x - 58.0, r27.z + 42.0) if r27 != Vector3.ZERO else m.city.spawn_xz
			var p_xz27 = m.city.find_clear_ground(base27, 0.0, 14.0)
			var p_fy27 = m.city.get_floor_height(p_xz27.x, p_xz27.y, 0.25)
			m.char_pos = Vector3(p_xz27.x, p_fy27, p_xz27.y)
			m.hero.position = m.char_pos
			if r27 != Vector3.ZERO:
				var to_r = Vector2(r27.x - m.char_pos.x, r27.z - m.char_pos.z)
				if to_r.length_squared() > 0.01:
					m.facing_dir = to_r.normalized()
					m.hero.rotation.y = atan2(-m.facing_dir.x, -m.facing_dir.y)
		if m.missions:
			m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
			m.missions.set_minimap_zoom(210.0)
			m.missions.clear_waypoint()
			m.missions.set_low_hp_aid(true)
			m.missions.ping_ichiraku_ramen()
		var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		if m.missions and is_instance_valid(m.missions.mission_card):
			var cr27: Rect2 = m.missions.mission_card.get_global_rect()
			var mm27 := InputEventMouseMotion.new()
			var win_pt27: Vector2 = get_viewport().get_final_transform() * (cr27.position + cr27.size * 0.5)
			mm27.position = win_pt27
			mm27.global_position = win_pt27
			get_viewport().push_input(mm27)
		for _w2 in 16:
			await get_tree().process_frame
			if m.missions and m.missions.card_hovered:
				break
	elif pose_env == "sprint28_elevation_drone_jump" or pose_env == "sprint29_tracker_alt_jump":
		if m.pause_menu and lang_env == "":
			m.pause_menu.set_language("en")
		m.lv = 3; m.exp_cur = 158; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 118.0; m.ck = 114.0; m.ramen_cd = 0.0; m.score = 6850; m.combo_hits = 12; m.parry_streak = 2; m.parry_streak_t = 3.0
		m.best_score = 6850; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 18; m.best_wave = 3
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		var roof_wp := Vector3(0.0, 12.0, 0.0)
		if m.missions:
			var best_roof_y := -1.0
			for sc in m.missions.scrolls:
				var sp: Vector3 = sc.get("pos", Vector3.ZERO)
				if sp.y > best_roof_y:
					best_roof_y = sp.y
					roof_wp = sp
			if best_roof_y < 3.5 and m.city:
				var p_xz28 = m.city.find_clear_ground(m.city.spawn_xz, 0.0, 16.0)
				roof_wp = Vector3(p_xz28.x + 64.0, 14.0, p_xz28.y - 48.0)
			if m.city:
				var p_xz28 = m.city.find_clear_ground(Vector2(roof_wp.x - 78.0, roof_wp.z + 52.0), 0.0, 14.0)
				var p_fy28 = m.city.get_floor_height(p_xz28.x, p_xz28.y, 0.25)
				m.char_pos = Vector3(p_xz28.x, p_fy28, p_xz28.y)
				m.hero.position = m.char_pos
			m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
			m.missions.player_y = m.char_pos.y
			m.missions.set_minimap_zoom(210.0)
			m.missions.set_waypoint(roof_wp)
			if pose_env == "sprint29_tracker_alt_jump":
				for sc29 in m.missions.scrolls:
					if sc29.get("pos", Vector3.ZERO).distance_to(roof_wp) > 1.0:
						sc29["done"] = true
				for lm29 in m.missions.landmark_goals:
					lm29["done"] = true
				m.missions.drone_jump_requested.emit()
				m.missions.set_card_hovered(true)
			else:
				m.jump_drone_to_waypoint()
		m.cam_yaw = -0.45; m.cam_yaw_smooth = -0.45; m.cam_pitch = 0.48; m.drone_dist = 46.0
		m.clamp_drone_view()
		var h_c = cos(m.cam_pitch) * m.drone_dist
		var v_c = sin(m.cam_pitch) * m.drone_dist
		m.cam.position = m.drone_target + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
		m.cam_look_pos = m.drone_target + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w in 12:
			await get_tree().process_frame
	elif pose_env == "sprint30_minimap_elev_clear":
		if m.pause_menu and lang_env == "":
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_zoom = 0.84
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = -0.35; m.cam_yaw_smooth = -0.35; m.cam_pitch = 0.42
		m.lv = 3; m.exp_cur = 158; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 118.0; m.ck = 114.0; m.ramen_cd = 0.0; m.score = 6850; m.combo_hits = 12; m.parry_streak = 2; m.parry_streak_t = 3.0
		m.best_score = 6850; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 18; m.best_wave = 3
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		var roof_wp30 := Vector3(0.0, 12.0, 0.0)
		if m.missions:
			var best_roof_y30 := -1.0
			for sc in m.missions.scrolls:
				var sp: Vector3 = sc.get("pos", Vector3.ZERO)
				if sp.y > best_roof_y30:
					best_roof_y30 = sp.y
					roof_wp30 = sp
			if best_roof_y30 < 3.5 and m.city:
				var p_xz30 = m.city.find_clear_ground(m.city.spawn_xz, 0.0, 16.0)
				roof_wp30 = Vector3(p_xz30.x + 64.0, 14.0, p_xz30.y - 48.0)
			if m.city:
				var p_xz30 = m.city.find_clear_ground(Vector2(roof_wp30.x - 78.0, roof_wp30.z + 52.0), 0.0, 14.0)
				var p_fy30 = m.city.get_floor_height(p_xz30.x, p_xz30.y, 0.25)
				m.char_pos = Vector3(p_xz30.x, p_fy30, p_xz30.y)
				m.hero.position = m.char_pos
			m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
			m.missions.player_y = m.char_pos.y
			m.missions.set_minimap_zoom(210.0)
			m.missions.set_waypoint(roof_wp30)
			m.missions.set_card_hovered(true)
		var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w in 12:
			await get_tree().process_frame
	elif pose_env == "sprint31_radar_obj_elev":
		if m.pause_menu and lang_env == "":
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_zoom = 0.84
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = -0.35; m.cam_yaw_smooth = -0.35; m.cam_pitch = 0.42
		m.lv = 3; m.exp_cur = 164; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 118.0; m.ck = 114.0; m.ramen_cd = 0.0; m.score = 7120; m.combo_hits = 14; m.parry_streak = 2; m.parry_streak_t = 3.0
		m.best_score = 7120; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 18; m.best_wave = 3
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		var roof_sc31 := Vector3(0.0, 12.0, 0.0)
		if m.missions:
			var best_sy31 := -1.0
			for sc in m.missions.scrolls:
				var sp: Vector3 = sc.get("pos", Vector3.ZERO)
				if not bool(sc.get("done", false)) and sp.y > best_sy31:
					best_sy31 = sp.y
					roof_sc31 = sp
			if best_sy31 < 3.5:
				roof_sc31 = Vector3(65.0, 14.0, -45.0)
				if not m.missions.scrolls.is_empty():
					m.missions.scrolls[0]["pos"] = roof_sc31
					m.missions.scrolls[0]["done"] = false
			if m.city:
				var p_xz31 = m.city.find_clear_ground(Vector2(roof_sc31.x - 75.0, roof_sc31.z + 55.0), 0.0, 14.0)
				var p_fy31 = m.city.get_floor_height(p_xz31.x, p_xz31.y, 0.25)
				m.char_pos = Vector3(p_xz31.x, p_fy31, p_xz31.y)
				m.hero.position = m.char_pos
			if m.enemies:
				for e in m.enemies.enemies:
					if bool(e.get("is_boss", false)) and not bool(e.get("dead", false)):
						var b_pos31 = Vector3(m.char_pos.x + 70.0, m.char_pos.y + 12.0, m.char_pos.z - 55.0)
						e["pos"] = b_pos31
						if is_instance_valid(e.get("root")):
							e["root"].position = b_pos31
						break
			m.missions.set_minimap_zoom(210.0)
			m.missions.set_waypoint(Vector3(m.char_pos.x - 65.0, m.char_pos.y + 14.0, m.char_pos.z - 50.0))
			m.missions.set_card_hovered(true)
			m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_minimap_markers() if m.enemies else [])
		var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w in 12:
			await get_tree().process_frame
	elif pose_env == "sprint32_minimap_mmb_lm":
		if m.pause_menu and lang_env == "":
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_zoom = 0.84
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = -0.35; m.cam_yaw_smooth = -0.35; m.cam_pitch = 0.42
		m.lv = 3; m.exp_cur = 166; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 122.0; m.ck = 116.0; m.ramen_cd = 0.0; m.score = 7450; m.combo_hits = 15; m.parry_streak = 2; m.parry_streak_t = 3.0
		m.best_score = 7450; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 18; m.best_wave = 3
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		var roof_lm32 := Vector3(55.0, 14.0, -45.0)
		if m.missions and not m.missions.landmark_goals.is_empty():
			var found_lm32 := false
			for lm32 in m.missions.landmark_goals:
				var lp32: Vector3 = lm32.get("pos", Vector3.ZERO)
				if not bool(lm32.get("done", false)) and lp32.y >= 3.5:
					roof_lm32 = lp32
					found_lm32 = true
					break
			if not found_lm32:
				m.missions.landmark_goals[0]["done"] = false
				var bpos32: Vector3 = m.missions.landmark_goals[0].get("pos", Vector3(55.0, 0.3, -45.0))
				roof_lm32 = Vector3(bpos32.x, 14.0, bpos32.z)
				m.missions.landmark_goals[0]["pos"] = roof_lm32
		if m.city:
			var p_xz32 = m.city.find_clear_ground(Vector2(roof_lm32.x - 52.0, roof_lm32.z + 36.0), 0.0, 14.0)
			var p_fy32 = m.city.get_floor_height(p_xz32.x, p_xz32.y, 0.25)
			m.char_pos = Vector3(p_xz32.x, p_fy32, p_xz32.y)
			m.hero.position = m.char_pos
		if m.missions:
			m.missions.set_minimap_zoom(210.0)
			m.missions.clear_waypoint()
			m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_minimap_markers() if m.enemies else [])
		var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		var mc32 = m.missions.minimap_widget as MissionSystem.MinimapCanvas if (m.missions and m.missions.minimap_widget) else null
		if mc32:
			mc32.clear_radar_pings()
			var lm_proj32 := mc32.world_to_minimap(Vector2(roof_lm32.x, roof_lm32.z))
			var lm_pt32: Vector2 = lm_proj32["pos"] if bool(lm_proj32["inside"]) else lm_proj32["clamped"]
			var mm32 := InputEventMouseMotion.new()
			var win_pt32: Vector2 = get_viewport().get_final_transform() * (mc32.get_global_rect().position + lm_pt32 + Vector2(5.0, -4.0))
			mm32.position = win_pt32
			mm32.global_position = win_pt32
			get_viewport().push_input(mm32)
		for _w2 in 16:
			await get_tree().process_frame
			if mc32 and mc32.hover_active:
				break
	elif pose_env == "sprint33_zoom_badge_lmb":
		if m.pause_menu and lang_env == "":
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_zoom = 0.84
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = -0.35; m.cam_yaw_smooth = -0.35; m.cam_pitch = 0.42
		m.lv = 3; m.exp_cur = 166; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 122.0; m.ck = 116.0; m.ramen_cd = 0.0; m.score = 7850; m.combo_hits = 16; m.parry_streak = 2; m.parry_streak_t = 3.0
		m.best_score = 7850; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 18; m.best_wave = 3
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		if m.city:
			var p_xz33 = m.city.find_clear_ground(Vector2(20.0, -20.0), 0.0, 14.0)
			var p_fy33 = m.city.get_floor_height(p_xz33.x, p_xz33.y, 0.25)
			m.char_pos = Vector3(p_xz33.x, p_fy33, p_xz33.y)
			m.hero.position = m.char_pos
		if m.missions:
			m.missions.set_minimap_zoom(420.0)
			m.missions.clear_waypoint()
			m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_minimap_markers() if m.enemies else [])
		var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		var mc33 = m.missions.minimap_widget as MissionSystem.MinimapCanvas if (m.missions and m.missions.minimap_widget) else null
		if mc33:
			mc33.clear_radar_pings()
			var badge_center33 = MissionSystem.MinimapCanvas.ZOOM_BADGE_RECT.get_center()
			var mm33 := InputEventMouseMotion.new()
			var win_pt33: Vector2 = get_viewport().get_final_transform() * (mc33.get_global_rect().position + badge_center33)
			mm33.position = win_pt33
			mm33.global_position = win_pt33
			get_viewport().push_input(mm33)
		for _w2 in 16:
			await get_tree().process_frame
			if mc33 and mc33.zoom_badge_hovered:
				break
	elif pose_env == "sprint34_minimap_wheel":
		if m.pause_menu and lang_env == "":
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_zoom = 0.84
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = -0.35; m.cam_yaw_smooth = -0.35; m.cam_pitch = 0.42
		m.lv = 3; m.exp_cur = 166; m.exp_next = 182; m.max_hp = 130.0; m.max_ck = 130.0
		m.hp = 122.0; m.ck = 116.0; m.ramen_cd = 0.0; m.score = 7850; m.combo_hits = 16; m.parry_streak = 2; m.parry_streak_t = 3.0
		m.best_score = 7850; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 18; m.best_wave = 3
		m.skill_cds["kunai"] = m.get_kunai_cooldown()
		if m.city:
			var p_xz34 = m.city.find_clear_ground(Vector2(20.0, -20.0), 0.0, 14.0)
			var p_fy34 = m.city.get_floor_height(p_xz34.x, p_xz34.y, 0.25)
			m.char_pos = Vector3(p_xz34.x, p_fy34, p_xz34.y)
			m.hero.position = m.char_pos
		if m.missions:
			m.missions.set_minimap_zoom(210.0, false)
			m.missions.clear_waypoint()
			m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_minimap_markers() if m.enemies else [])
		var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		var mc34 = m.missions.minimap_widget as MissionSystem.MinimapCanvas if (m.missions and m.missions.minimap_widget) else null
		if mc34:
			mc34.clear_radar_pings()
			var wheel_pt34: Vector2 = get_viewport().get_final_transform() * (mc34.get_global_rect().position + mc34.size * 0.5)
			var wb34 := InputEventMouseButton.new()
			wb34.button_index = MOUSE_BUTTON_WHEEL_DOWN
			wb34.pressed = true
			wb34.position = wheel_pt34
			wb34.global_position = wheel_pt34
			get_viewport().push_input(wb34)
			var badge_center34 = MissionSystem.MinimapCanvas.ZOOM_BADGE_RECT.get_center()
			var mm34 := InputEventMouseMotion.new()
			var win_pt34: Vector2 = get_viewport().get_final_transform() * (mc34.get_global_rect().position + badge_center34)
			mm34.position = win_pt34
			mm34.global_position = win_pt34
			get_viewport().push_input(mm34)
		for _w2 in 16:
			await get_tree().process_frame
			if mc34 and mc34.zoom_badge_hovered and is_equal_approx(m.missions.get_minimap_radius(), 420.0):
				break
	elif pose_env == "sprint35_legend_filter":
		m.cam_mode = 0
		m.cam_yaw = 0.0
		m.cam_yaw_smooth = 0.0
		m.cam_pitch = 0.42
		m.cam_dist_smooth = 18.0
		if m.city and m.hero:
			var target_xz := Vector2(20.0, -20.0)
			if m.missions and not m.missions.scrolls.is_empty():
				var sp: Vector3 = m.missions.scrolls[0]["pos"]
				target_xz = Vector2(sp.x - 45.0, sp.z + 45.0)
			var p_xz35 = m.city.find_clear_ground(target_xz, 0.0, 18.0)
			var p_fy35 = m.city.get_floor_height(p_xz35.x, p_xz35.y, 0.25)
			m.char_pos = Vector3(p_xz35.x, p_fy35, p_xz35.y)
			m.hero.position = m.char_pos
		if m.missions:
			m.missions.set_minimap_zoom(210.0, false)
			m.missions.clear_waypoint()
			m.missions.reset_radar_filter()
			m.missions.update_missions(0.016, m.char_pos, Vector2(0, -1), m.enemies.get_minimap_markers() if m.enemies else [])
		var h_c = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c, v_c, cos(m.cam_yaw) * h_c)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		if m.missions:
			m.missions.set_radar_filter("scroll", true)
			if m.missions.minimap_widget:
				(m.missions.minimap_widget as MissionSystem.MinimapCanvas).clear_radar_pings()
		for _w2 in 12:
			await get_tree().process_frame
	elif pose_env == "sprint36_filter_nearest":
		m.cam_mode = 0
		m.cam_pitch = 0.42
		m.cam_dist_smooth = 18.0
		if m.city and m.hero:
			var p_xz36 = m.city.find_clear_ground(Vector2(20.0, -20.0), 0.0, 18.0)
			var p_fy36 = m.city.get_floor_height(p_xz36.x, p_xz36.y, 0.25)
			m.char_pos = Vector3(p_xz36.x, p_fy36, p_xz36.y)
			m.hero.position = m.char_pos
		if m.missions:
			m.missions.set_minimap_zoom(420.0, false)
			m.missions.clear_waypoint()
			m.missions.set_compass_obj(true)
			m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
			m.missions.player_y = m.char_pos.y
			m.missions.set_radar_filter("boss", false)
			var obj36 = m.missions.get_nearest_objective()
			if not obj36.is_empty():
				var op36: Vector3 = obj36["pos"]
				var to_obj36 = Vector2(op36.x - m.char_pos.x, op36.z - m.char_pos.z)
				if to_obj36.length_squared() > 0.1:
					var away_yaw36 := atan2(to_obj36.x, to_obj36.y) - 0.55
					m.cam_yaw = away_yaw36
					m.cam_yaw_smooth = away_yaw36
					m.facing_dir = Vector2(-sin(away_yaw36), -cos(away_yaw36)).normalized()
			m.missions.update_missions(0.016, m.char_pos, m.facing_dir, m.enemies.get_minimap_markers() if m.enemies else [])
		var h_c36 = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c36 = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c36, v_c36, cos(m.cam_yaw) * h_c36)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		if m.missions:
			m.missions.set_radar_filter("all", false)
			m.missions.set_radar_filter("boss", true)
			if m.missions.minimap_widget:
				(m.missions.minimap_widget as MissionSystem.MinimapCanvas).clear_radar_pings()
		for _w2 in 12:
			await get_tree().process_frame
	elif pose_env == "sprint37_legend_auto_reset":
		if m.pause_menu:
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_pitch = 0.42
		m.cam_dist_smooth = 18.0
		if m.city and m.hero:
			var p_xz37 = m.city.find_clear_ground(Vector2(20.0, -20.0), 0.0, 18.0)
			var p_fy37 = m.city.get_floor_height(p_xz37.x, p_xz37.y, 0.25)
			m.char_pos = Vector3(p_xz37.x, p_fy37, p_xz37.y)
			m.hero.position = m.char_pos
		if m.missions:
			m.missions.set_minimap_zoom(420.0, false)
			m.missions.clear_waypoint()
			m.missions.set_compass_obj(true)
			m.missions.player_xz = Vector2(m.char_pos.x, m.char_pos.z)
			m.missions.player_y = m.char_pos.y
			m.missions.set_radar_filter("boss", false)
			var obj37 = m.missions.get_nearest_objective()
			if not obj37.is_empty():
				var op37: Vector3 = obj37["pos"]
				var to_obj37 = Vector2(op37.x - m.char_pos.x, op37.z - m.char_pos.z)
				if to_obj37.length_squared() > 0.1:
					var away_yaw37 := atan2(to_obj37.x, to_obj37.y) - 0.55
					m.cam_yaw = away_yaw37
					m.cam_yaw_smooth = away_yaw37
					m.facing_dir = Vector2(-sin(away_yaw37), -cos(away_yaw37)).normalized()
			m.missions.update_missions(0.016, m.char_pos, m.facing_dir, m.enemies.get_minimap_markers() if m.enemies else [])
		var h_c37 = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c37 = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c37, v_c37, cos(m.cam_yaw) * h_c37)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w in 8:
			await get_tree().process_frame
		if m.missions:
			m.missions.set_radar_filter("all", false)
			m.missions.set_radar_filter("boss", true)
			m.missions.set_legend_hovered(true)
			if m.missions.minimap_widget:
				(m.missions.minimap_widget as MissionSystem.MinimapCanvas).clear_radar_pings()
		for _w2 in 12:
			await get_tree().process_frame
	elif pose_env == "sprint38_combo_milestone":
		if m.pause_menu:
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_pitch = 0.36
		m.cam_zoom = 0.62
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.hp = 92.0; m.ck = 82.0; m.score = 1240; m.combo_hits = 9; m.combo_decay_t = 3.5; m.max_combo = 9
		m.best_score = 8120; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 18; m.best_wave = 3
		m.cam_yaw = -0.35
		m.cam_yaw_smooth = -0.35
		m.facing_dir = Vector2(sin(m.cam_yaw), cos(m.cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(m.cam_yaw), -cos(m.cam_yaw)).normalized()
		var h_c38 = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c38 = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c38, v_c38, cos(m.cam_yaw) * h_c38)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w in 12:
			await get_tree().process_frame
		if m.hero:
			m.hero.trigger_action("Attack3")
		m._on_hit_landed(m.char_pos + Vector3(m.facing_dir.x * 2.2, 0.9, m.facing_dir.y * 2.2), 28.0, true)
		for _w2 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint39_combo_decay_bar":
		if m.pause_menu:
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_pitch = 0.34
		m.cam_zoom = 0.62
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.hp = 112.0; m.ck = 96.0; m.score = 2480; m.combo_hits = 12; m.combo_decay_t = 0.90; m.max_combo = 12
		m.parry_streak = 2; m.parry_streak_t = 3.2; m.ramen_buff_t = 8.4
		m.best_score = 8120; m.best_rank = "S"; m.best_streak = 4; m.best_combo = 18; m.best_wave = 3
		m.cam_yaw = -0.35
		m.cam_yaw_smooth = -0.35
		m.facing_dir = Vector2(sin(m.cam_yaw), cos(m.cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(m.cam_yaw), -cos(m.cam_yaw)).normalized()
		var h_c39 = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c39 = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c39, v_c39, cos(m.cam_yaw) * h_c39)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.2, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		for _w in 12:
			await get_tree().process_frame
		m.combo_decay_t = 0.90
		for _w2 in 2:
			await get_tree().process_frame
	elif pose_env == "sprint43_photo_hud_toggle":
		if m.pause_menu:
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_pitch = 0.42
		m.cam_zoom = 0.54
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = 0.35
		m.cam_yaw_smooth = 0.35
		m.facing_dir = Vector2(sin(m.cam_yaw), cos(m.cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(m.cam_yaw), -cos(m.cam_yaw)).normalized()
		for _w in 12:
			await get_tree().process_frame
		m.toggle_hud()
		for _w2 in 8:
			await get_tree().process_frame
	elif pose_env == "sprint44_f12_screenshot":
		if m.pause_menu:
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_pitch = 0.42
		m.cam_zoom = 0.54
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = 0.35
		m.cam_yaw_smooth = 0.35
		m.facing_dir = Vector2(sin(m.cam_yaw), cos(m.cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(m.cam_yaw), -cos(m.cam_yaw)).normalized()
		for _w in 12:
			await get_tree().process_frame
		m.set_hud_visible(false)
		var tmp_shot = m.take_user_screenshot()
		var abs_tmp := ProjectSettings.globalize_path(tmp_shot)
		if FileAccess.file_exists(tmp_shot):
			DirAccess.remove_absolute(abs_tmp)
		for _w2 in 6:
			await get_tree().process_frame
	elif pose_env == "sprint45_photo_zoom_flash":
		if m.pause_menu:
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.set_hud_visible(false)
		m.cam_pitch = 0.30
		m.cam_zoom = m.PHOTO_ZOOM_MIN
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = 0.32
		m.cam_yaw_smooth = 0.32
		m.facing_dir = Vector2(sin(m.cam_yaw), cos(m.cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(m.cam_yaw), -cos(m.cam_yaw)).normalized()
		for _w in 12:
			await get_tree().process_frame
		var tmp_shot = m.take_user_screenshot()
		var abs_tmp := ProjectSettings.globalize_path(tmp_shot)
		if FileAccess.file_exists(tmp_shot):
			DirAccess.remove_absolute(abs_tmp)
		for _w2 in 2:
			await get_tree().process_frame
	elif pose_env == "sprint46_photo_freeze":
		if m.pause_menu:
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_pitch = 0.28
		m.cam_zoom = m.PHOTO_ZOOM_MIN
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = 0.36
		m.cam_yaw_smooth = 0.36
		m.facing_dir = Vector2(sin(m.cam_yaw), cos(m.cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(m.cam_yaw), -cos(m.cam_yaw)).normalized()
		var h_c46 = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c46 = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.near = 0.25
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c46, v_c46, cos(m.cam_yaw) * h_c46)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.05, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		if m.hero:
			m.hero.set_rasengan_visible(true)
			m.hero.trigger_action("Rasengan")
			m.hero.update_hero(0.05, m.facing_dir, 0.85, true)
		if m.vfx:
			m.vfx.spawn_shockwave(m.char_pos + Vector3(0.0, 0.8, 0.0), Color(0.28, 0.85, 1.0), 2.8, 0.85)
		for _w in 8:
			await get_tree().process_frame
		m.set_hud_visible(false)
		m.set_photo_frozen(true, true)
		for _w2 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint47_photo_roll":
		if m.pause_menu:
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_pitch = 0.26
		m.cam_zoom = m.PHOTO_ZOOM_MIN
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = 0.36
		m.cam_yaw_smooth = 0.36
		m.cam_roll_deg = 16.0
		m.facing_dir = Vector2(sin(m.cam_yaw), cos(m.cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(m.cam_yaw), -cos(m.cam_yaw)).normalized()
		var h_c47 = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c47 = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.near = 0.25
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c47, v_c47, cos(m.cam_yaw) * h_c47)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.05, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		m.cam.rotate_object_local(Vector3.FORWARD, deg_to_rad(m.cam_roll_deg))
		if m.hero:
			m.hero.set_rasengan_visible(true)
			m.hero.trigger_action("Rasengan")
			m.hero.update_hero(0.05, m.facing_dir, 0.85, true)
		if m.vfx:
			m.vfx.spawn_shockwave(m.char_pos + Vector3(0.0, 0.8, 0.0), Color(0.28, 0.85, 1.0), 2.8, 0.85)
		for _w in 8:
			await get_tree().process_frame
		m.set_hud_visible(false)
		m.set_photo_frozen(true, false)
		for _w2 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint48_photo_fov":
		if m.pause_menu:
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_pitch = 0.24
		m.cam_zoom = m.PHOTO_ZOOM_MIN
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = 0.34
		m.cam_yaw_smooth = 0.34
		m.cam_roll_deg = 0.0
		m.cam_fov_deg = 38.0
		m.cam.fov = m.cam_fov_deg
		m.facing_dir = Vector2(sin(m.cam_yaw), cos(m.cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(m.cam_yaw), -cos(m.cam_yaw)).normalized()
		var h_c48 = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c48 = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.near = 0.25
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c48, v_c48, cos(m.cam_yaw) * h_c48)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.05, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		if m.hero:
			m.hero.set_rasengan_visible(true)
			m.hero.trigger_action("Rasengan")
			m.hero.update_hero(0.05, m.facing_dir, 0.85, true)
		if m.vfx:
			m.vfx.spawn_shockwave(m.char_pos + Vector3(0.0, 0.8, 0.0), Color(0.28, 0.85, 1.0), 2.8, 0.85)
		for _w in 8:
			await get_tree().process_frame
		m.set_hud_visible(false)
		m.set_photo_frozen(true, false)
		for _w2 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint49_photo_grid":
		if m.pause_menu:
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_pitch = 0.24
		m.cam_zoom = m.PHOTO_ZOOM_MIN
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = 0.34
		m.cam_yaw_smooth = 0.34
		m.cam_roll_deg = 14.0
		m.cam_fov_deg = 38.0
		m.cam.fov = m.cam_fov_deg
		m.facing_dir = Vector2(sin(m.cam_yaw), cos(m.cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(m.cam_yaw), -cos(m.cam_yaw)).normalized()
		var h_c49 = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c49 = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.near = 0.25
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c49, v_c49, cos(m.cam_yaw) * h_c49)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.05, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		m.cam.rotate_object_local(Vector3.FORWARD, deg_to_rad(m.cam_roll_deg))
		if m.hero:
			m.hero.set_rasengan_visible(true)
			m.hero.trigger_action("Rasengan")
			m.hero.update_hero(0.05, m.facing_dir, 0.85, true)
		if m.vfx:
			m.vfx.spawn_shockwave(m.char_pos + Vector3(0.0, 0.8, 0.0), Color(0.28, 0.85, 1.0), 2.8, 0.85)
		for _w in 8:
			await get_tree().process_frame
		m.set_hud_visible(false)
		m.set_photo_frozen(true, false)
		m.set_photo_grid(true)
		for _w2 in 4:
			await get_tree().process_frame
	elif pose_env == "sprint50_photo_dof" or pose_env == "sprint51_photo_filter" or pose_env == "sprint52_photo_ev" or pose_env == "sprint53_photo_letterbox" or pose_env == "sprint54_photo_vignette" or pose_env == "sprint55_photo_preset" or pose_env == "sprint56_photo_angles" or pose_env == "sprint57_photo_pose" or pose_env == "sprint58_photo_hero_turn" or pose_env == "sprint59_photo_pan" or pose_env == "sprint60_photo_sun" or pose_env == "sprint61_photo_sun_elev" or pose_env == "sprint62_photo_mood" or pose_env == "sprint63_photo_sky":
		if m.pause_menu:
			m.pause_menu.set_language("en")
		m.cam_mode = 0
		m.cam_pitch = 0.24
		m.cam_zoom = m.PHOTO_ZOOM_MIN
		m.cam_dist_smooth = 24.0 * m.cam_zoom
		m.cam_yaw = 0.34
		m.cam_yaw_smooth = 0.34
		m.cam_roll_deg = 0.0
		m.cam_fov_deg = 38.0
		m.cam.fov = m.cam_fov_deg
		m.facing_dir = Vector2(sin(m.cam_yaw), cos(m.cam_yaw)).normalized() if pose_env == "sprint57_photo_pose" else Vector2(-sin(m.cam_yaw), -cos(m.cam_yaw)).normalized()
		var h_c50 = cos(m.cam_pitch) * m.cam_dist_smooth
		var v_c50 = sin(m.cam_pitch) * m.cam_dist_smooth
		m.cam.near = 0.25
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_c50, v_c50, cos(m.cam_yaw) * h_c50)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 1.05, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		if m.hero:
			m.hero.set_rasengan_visible(true)
			m.hero.trigger_action("Rasengan")
			m.hero.update_hero(0.05, m.facing_dir, 0.85, true)
		if m.vfx:
			m.vfx.spawn_shockwave(m.char_pos + Vector3(0.0, 0.8, 0.0), Color(0.28, 0.85, 1.0), 2.8, 0.85)
		for _w in 8:
			await get_tree().process_frame
		m.set_hud_visible(false)
		m.set_photo_frozen(true, false)
		m.set_photo_dof(true)
		if pose_env == "sprint51_photo_filter":
			m.set_photo_filter(3)
		elif pose_env == "sprint52_photo_ev":
			m.set_photo_filter(1)
			m.set_photo_ev(2)
		elif pose_env == "sprint53_photo_letterbox":
			m.set_photo_filter(1)
			m.set_photo_letterbox(1)
		elif pose_env == "sprint54_photo_vignette":
			m.set_photo_filter(2)
			m.set_photo_letterbox(1)
			m.set_photo_vignette(true)
		elif pose_env == "sprint55_photo_preset":
			m.set_photo_look(1, false)
		elif pose_env == "sprint56_photo_angles":
			m.set_photo_look(0, false)
			m.apply_photo_angle(1, true)
			m._update_camera(0.016)
		elif pose_env == "sprint57_photo_pose":
			m.set_photo_look(0, false)
			m.apply_photo_angle(1, false)
			m._update_camera(0.016)
			m.set_photo_pose(2, true)
		elif pose_env == "sprint58_photo_hero_turn":
			m.set_photo_look(1, false)
			m.apply_photo_angle(0, false)
			m._update_camera(0.016)
			m.set_photo_pose(1, true)
			if m.hero:
				var yaw_58 = wrapf(m.cam_yaw + PI - 0.55, -PI, PI)
				m.hero.rotation.y = yaw_58
				m.hero.current_yaw = yaw_58
				m.hero.prev_yaw = yaw_58
				m.facing_dir = Vector2(-sin(yaw_58), -cos(yaw_58))
		elif pose_env == "sprint59_photo_pan":
			m.set_photo_look(0, false)
			m.apply_photo_angle(0, false)
			m.set_photo_pose(1, true)
			if m.hero:
				var yaw_59 = wrapf(m.cam_yaw + PI - 0.45, -PI, PI)
				m.hero.rotation.y = yaw_59
				m.hero.current_yaw = yaw_59
				m.hero.prev_yaw = yaw_59
				m.facing_dir = Vector2(-sin(yaw_59), -cos(yaw_59))
			m.cam_pan_offset = Vector2(-0.85, 0.25)
			var pan_59 = Vector3(cos(m.cam_yaw), 0.0, -sin(m.cam_yaw)) * m.cam_pan_offset.x + Vector3(0.0, m.cam_pan_offset.y, 0.0)
			var h_59 = cos(m.cam_pitch) * m.cam_dist_smooth
			var v_59 = sin(m.cam_pitch) * m.cam_dist_smooth
			m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_59, v_59, cos(m.cam_yaw) * h_59) + pan_59
			m.cam_look_pos = m.char_pos + Vector3(0.0, 1.0, 0.0) + pan_59
			m.cam.look_at(m.cam_look_pos, Vector3.UP)
			m._update_camera(0.016)
		elif pose_env == "sprint60_photo_sun":
			m.set_photo_look(0, false)
			m.apply_photo_angle(0, false)
			m.set_photo_pose(1, true)
			if m.hero:
				var yaw_60 = wrapf(m.cam_yaw + PI - 0.35, -PI, PI)
				m.hero.rotation.y = yaw_60
				m.hero.current_yaw = yaw_60
				m.hero.prev_yaw = yaw_60
				m.facing_dir = Vector2(-sin(yaw_60), -cos(yaw_60))
			m.photo_sun_offset_deg = 125.0
			m._sync_photo_sun()
			m._update_camera(0.016)
		elif pose_env == "sprint61_photo_sun_elev":
			m.set_photo_look(0, false)
			m.apply_photo_angle(0, false)
			m.set_photo_pose(1, true)
			if m.hero:
				var yaw_61 = wrapf(m.cam_yaw + PI - 0.35, -PI, PI)
				m.hero.rotation.y = yaw_61
				m.hero.current_yaw = yaw_61
				m.hero.prev_yaw = yaw_61
				m.facing_dir = Vector2(-sin(yaw_61), -cos(yaw_61))
			m.photo_sun_offset_deg = 135.0
			m.photo_sun_pitch_deg = -14.0
			m._sync_photo_sun()
			m._update_camera(0.016)
		elif pose_env == "sprint62_photo_mood":
			m.set_photo_look(0, false)
			m.apply_photo_angle(0, false)
			m.set_photo_pose(1, true)
			if m.hero:
				var yaw_62 = wrapf(m.cam_yaw + PI - 0.35, -PI, PI)
				m.hero.rotation.y = yaw_62
				m.hero.current_yaw = yaw_62
				m.hero.prev_yaw = yaw_62
				m.facing_dir = Vector2(-sin(yaw_62), -cos(yaw_62))
			m.photo_sun_offset_deg = 135.0
			m.photo_sun_pitch_deg = -14.0
			m.set_photo_mood(1)
			m._update_camera(0.016)
		elif pose_env == "sprint63_photo_sky":
			m.set_photo_look(0, false)
			m.apply_photo_angle(2, false)
			m.set_photo_pose(1, true)
			m.cam_pitch = 0.08
			if m.hero:
				var yaw_63 = wrapf(m.cam_yaw + PI - 0.35, -PI, PI)
				m.hero.rotation.y = yaw_63
				m.hero.current_yaw = yaw_63
				m.hero.prev_yaw = yaw_63
				m.facing_dir = Vector2(-sin(yaw_63), -cos(yaw_63))
			m.photo_sun_offset_deg = 135.0
			m.photo_sun_pitch_deg = -14.0
			m.set_photo_mood(2)
			m._update_camera(0.016)
		m.set_photo_grid(true)
		for _w2 in 4:
			await get_tree().process_frame
	elif pose_env == "hero_detail_front" or pose_env == "hero_detail_back" or pose_env == "anim_check":
		m.set_hud_visible(false)
		m.cam_mode = 0
		m.cam_fov_deg = 32.0
		m.cam.fov = 32.0
		m.cam.near = 0.2
		var dist_hd := 3.65 if pose_env != "anim_check" else 3.95
		m.cam_yaw = 0.28
		m.cam_pitch = 0.08
		var hyaw := wrapf(m.cam_yaw + PI - 0.18, -PI, PI) if pose_env == "hero_detail_front" else (wrapf(m.cam_yaw - 0.22, -PI, PI) if pose_env == "hero_detail_back" else wrapf(m.cam_yaw + PI - 0.62, -PI, PI))
		if m.hero:
			var an := OS.get_environment("HERO_ANIM")
			var is_ras := an in ["Rasengan_Charge", "Rasengan_Dash"]
			m.hero.set_rasengan_visible(is_ras)
			if m.hero.rasengan_root:
				m.hero.rasengan_scale = 1.0 if is_ras else 0.0
				m.hero.rasengan_root.visible = is_ras
				m.hero.rasengan_root.scale = Vector3.ONE if is_ras else Vector3.ZERO
			m.hero.rotation.y = hyaw
			m.hero.current_yaw = hyaw
			m.hero.prev_yaw = hyaw
			m.facing_dir = Vector2(-sin(hyaw), -cos(hyaw))
			if pose_env == "anim_check" and an != "":
				for _w_init in 3:
					await get_tree().process_frame
				if an == "Run":
					m.hero.update_hero(0.016, m.facing_dir, 1.0, true)
					if m.hero.anim_tree:
						m.hero.anim_tree.set("parameters/locomotion/blend_position", 1.0)
						m.hero.anim_tree.advance(0.18)
				elif an == "Block":
					m.hero.update_hero(0.016, m.facing_dir, 0.0, true, 0.0, false, false, true)
					if m.hero.anim_tree:
						m.hero.anim_tree.advance(0.25)
				else:
					m.hero.update_hero(0.016, m.facing_dir, 0.0, true)
					var adv := float(OS.get_environment("HERO_ADV")) if OS.get_environment("HERO_ADV") != "" else 0.22
					if m.hero.anim_tree and m.hero.anim_player and m.hero.avail_anims.has(an):
						m.hero.anim_tree.active = false
						m.hero.anim_player.play(m.hero.avail_anims[an])
						m.hero.anim_player.seek(adv, true)
						m.hero.anim_player.pause()
				m.set_photo_frozen(true, false)
				if m.hero.cloth_mod:
					m.hero.cloth_mod._process_modification()
			else:
				m.hero.update_hero(0.016, m.facing_dir, 0.0, true)
		var h_hd := cos(m.cam_pitch) * dist_hd
		var v_hd := sin(m.cam_pitch) * dist_hd
		m.cam.position = m.char_pos + Vector3(sin(m.cam_yaw) * h_hd, 0.86 + v_hd, cos(m.cam_yaw) * h_hd)
		m.cam_look_pos = m.char_pos + Vector3(0.0, 0.86, 0.0)
		m.cam.look_at(m.cam_look_pos, Vector3.UP)
		if pose_env != "anim_check":
			for _w2 in 6:
				await get_tree().process_frame
			m.set_photo_frozen(true, false)
		for _w3 in 3:
			await get_tree().process_frame
	else:
		for i in 25:
			await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out)
	print("HERO_SAVED ", out, " ", img.get_size())
	var out2 := OS.get_environment("HERO_OUT2")
	if out2 != "":
		for j in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img2 := get_viewport().get_texture().get_image()
		img2.save_png(out2)
		print("HERO_SAVED ", out2, " ", img2.get_size())
	await quit_capture()

func quit_capture() -> void:
	m.set_process(false)
	if m.sfx:
		m.sfx.cleanup()
	if m.vfx:
		m.vfx.cleanup()
	if m.missions:
		m.missions.clear_waypoint()
		if m.missions.minimap_widget:
			(m.missions.minimap_widget as MissionSystem.MinimapCanvas).clear_radar_pings()
	m._clear_clones()
	m._clear_updraft_pads()
	for item in m.kunais:
		var kn: Variant = item.get("node")
		if is_instance_valid(kn):
			(kn as Node).queue_free()
	m.kunais.clear()
	if m.cam:
		m.cam.attributes = null
	m._sky_mat = null
	var tree := get_tree()
	tree.paused = false
	await tree.create_timer(0.25, true).timeout
	await tree.process_frame
	await tree.process_frame
	tree.quit()

