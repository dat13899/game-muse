extends Node
## Sprint 106-112: rooftop chase, random events, villagers, daily challenge.
const SwarmEnemy = preload("res://swarm_enemy.gd")
var m: Node
var chase_node: Node3D
var chase_pos := Vector3.ZERO
var chase_target := Vector3.ZERO
var chase_t := 0.0
var chase_cd := 25.0
var event_cd := 45.0
var villagers: Array = []
var daily_target := 30
var daily_kills := 0
var daily_done := false
var hokage_pts := 0

func _init(main_ref: Node) -> void:
	m = main_ref

func _ready() -> void:
	var d := Time.get_date_dict_from_system()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(d.year) * 10000 + int(d.month) * 100 + int(d.day)
	daily_target = [25, 40, 60][rng.randi_range(0, 2)]
	for i in 12:
		var node := SwarmEnemy.new()
		var xz: Vector2 = m.city.find_clear_ground(Vector2(m.char_pos.x, m.char_pos.z) + Vector2(randf_range(-70.0, 70.0), randf_range(-70.0, 70.0)), 6.0, 90.0)
		node.position = Vector3(xz.x, 0.25, xz.y)
		node.scale = Vector3(0.92, 0.92, 0.92)
		m.add_child(node)
		villagers.append({"node": node, "pos": node.position, "dir": Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized(), "rescued_cd": 0.0})

func toast(vi: String, en: String, col: Color) -> void:
	if m.missions:
		m.missions.show_toast(en if m.lang_code == "en" else vi, col)

func start_chase() -> void:
	if chase_node:
		return
	chase_node = SwarmEnemy.new()
	chase_node.scale = Vector3(1.1, 1.1, 1.1)
	var ang := randf() * TAU
	chase_pos = m.char_pos + Vector3(cos(ang) * 26.0, 0.0, sin(ang) * 26.0)
	chase_pos.y = m.city.get_floor_height(chase_pos.x, chase_pos.z, 8.0)
	chase_node.position = chase_pos
	m.add_child(chase_node)
	chase_t = 60.0
	_pick_chase_target()
	toast("TRUY ĐUỔI! Sát Thủ mang cuộn bí kíp đang chạy trên mái nhà!", "CHASE! A scroll thief is fleeing across the rooftops!", Color(1.0, 0.75, 0.25))

func _pick_chase_target() -> void:
	var ang := randf() * TAU
	var p := chase_pos + Vector3(cos(ang) * 55.0, 0.0, sin(ang) * 55.0)
	p.y = m.city.get_floor_height(p.x, p.z, 10.0)
	chase_target = p

func _end_chase(caught: bool) -> void:
	if chase_node:
		chase_node.queue_free()
		chase_node = null
	chase_cd = 70.0
	if caught:
		m.score += 500
		m._gain_exp(80, m.char_pos)
		m.ck = minf(m.max_ck, m.ck + 40.0)
		toast("BẮT ĐƯỢC! +500 điểm, thu hồi cuộn bí kíp!", "CAUGHT! +500 pts, scroll recovered!", Color(0.45, 1.0, 0.65))
	else:
		toast("Hắn thoát mất rồi...", "The thief escaped...", Color(1.0, 0.55, 0.40))

func random_event() -> void:
	var roll := randi() % 3
	if roll == 0 and m.city.ramen_pos != Vector3.ZERO:
		toast("SỰ KIỆN: Ichiraku bị tấn công! Bảo vệ quán mì!", "EVENT: Ichiraku under attack! Defend the ramen shop!", Color(1.0, 0.60, 0.30))
		for i in 8:
			var ang := TAU * float(i) / 8.0
			m.enemies._spawn_swarm(Vector2(m.city.ramen_pos.x + cos(ang) * 7.0, m.city.ramen_pos.z + sin(ang) * 7.0), 900 + i)
		m.enemies.total_enemies = m.enemies.enemies.size()
	elif roll == 1:
		toast("SỰ KIỆN: Phục kích! Địch vây quanh anh!", "EVENT: Ambush! Enemies surround you!", Color(1.0, 0.45, 0.35))
		for i in 10:
			var ang := TAU * float(i) / 10.0
			m.enemies._spawn_swarm(Vector2(m.char_pos.x + cos(ang) * 9.0, m.char_pos.z + sin(ang) * 9.0), 920 + i)
		m.enemies.total_enemies = m.enemies.enemies.size()
	else:
		toast("SỰ KIỆN: Mưa kunai! Né đi!", "EVENT: Kunai rain! Dodge!", Color(0.75, 0.85, 1.0))
		for i in 12:
			var p: Vector3 = m.char_pos + Vector3(randf_range(-9.0, 9.0), 7.0, randf_range(-9.0, 9.0))
			if m.vfx:
				m.vfx.spawn_burst(p, Color(0.85, 0.90, 1.0, 0.9), 3, 1.0, 0.5, 0.05, -14.0)
		if randf() < 0.5:
			m.enemies.player_hit.emit(8.0, Vector2(0.0, 1.0))

func on_enemy_defeated() -> void:
	daily_kills += 1
	if not daily_done and daily_kills >= daily_target:
		daily_done = true
		m.score += 1000
		toast("THỬ THÁCH HẰNG NGÀY HOÀN THÀNH! +1000 điểm", "DAILY CHALLENGE COMPLETE! +1000 pts", Color(1.0, 0.90, 0.35))

func update(dt: float) -> void:
	chase_cd -= dt
	event_cd -= dt
	if chase_cd <= 0.0 and not chase_node and m.enemies and m.enemies.wave_level >= 2:
		start_chase()
	if event_cd <= 0.0:
		event_cd = randf_range(55.0, 85.0)
		random_event()
	if chase_node:
		chase_t -= dt
		var to_t := chase_target - chase_pos
		to_t.y = 0.0
		if to_t.length() < 4.0:
			_pick_chase_target()
		else:
			chase_pos += to_t.normalized() * 7.4 * dt
		var fy: float = m.city.get_floor_height(chase_pos.x, chase_pos.z, chase_pos.y + 2.0)
		chase_pos.y = lerpf(chase_pos.y, fy, 1.0 - exp(-6.0 * dt))
		chase_node.position = chase_pos
		chase_node.moving = true
		chase_node.rotation.y = atan2(-to_t.x, -to_t.z)
		if chase_pos.distance_to(m.char_pos) < 2.4:
			_end_chase(true)
		elif chase_t <= 0.0:
			_end_chase(false)
	for v in villagers:
		var pos: Vector3 = v["pos"]
		var nearest := 999.0
		var flee := Vector2.ZERO
		for e in m.enemies.enemies:
			if e["dead"]:
				continue
			var d := Vector2(e["pos"].x - pos.x, e["pos"].z - pos.z)
			if d.length() < nearest:
				nearest = d.length()
				flee = -d.normalized() if d.length() > 0.1 else Vector2.RIGHT
		var speed := 1.1
		if nearest < 13.0:
			v["dir"] = flee
			speed = 4.6
		elif randf() < dt * 0.08:
			v["dir"] = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
		var dir: Vector2 = v["dir"]
		var np := pos + Vector3(dir.x, 0.0, dir.y) * speed * dt
		if not m.city.is_blocked(np.x, np.z, 0.5) and not m.city.is_in_water(np.x, np.z):
			pos = np
		pos.y = m.city.get_floor_height(pos.x, pos.z, pos.y)
		v["pos"] = pos
		v["node"].position = pos
		v["node"].moving = speed > 2.0
		v["node"].rotation.y = atan2(-dir.x, -dir.y)
		v["rescued_cd"] = maxf(0.0, float(v["rescued_cd"]) - dt)
		if nearest < 13.0 and pos.distance_to(m.char_pos) < 2.6 and float(v["rescued_cd"]) <= 0.0:
			v["rescued_cd"] = 30.0
			hokage_pts += 1
			m.score += 150
			toast("Cứu dân làng! +150 điểm Hokage (%d)" % hokage_pts, "Villager rescued! +150 Hokage pts (%d)" % hokage_pts, Color(0.55, 1.0, 0.75))
