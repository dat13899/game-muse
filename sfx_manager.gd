extends Node
## Zero-dependency procedural WAV SFX synthesizer + polyphonic AudioStreamPlayer pool.

const SAMPLE_RATE := 22050
const BGM_BASE_DB := -18.0
const BGM_MENU_DUCK_DB := -7.0
const BGM_EVENT_DUCK_DB := -4.0

var sounds: Dictionary = {}
var players: Array[AudioStreamPlayer] = []
var bgm_player: AudioStreamPlayer
var voice_idx := 0
var muted := false
var bgm_enabled: bool = true
var audio_vol: float = 0.85
var step_cd := 0.0
var menu_ducked := false
var bgm_duck_t := 0.0
var bgm_duck_db := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus_name in ["SFX", "BGM"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.get_bus_count() - 1, bus_name)
	for _i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = -7.0
		p.bus = "SFX"
		add_child(p)
		players.append(p)
	bgm_player = AudioStreamPlayer.new()
	bgm_player.volume_db = BGM_BASE_DB
	bgm_player.bus = "BGM"
	add_child(bgm_player)
	_build_all_sounds()
	_build_bgm_loop()
	_apply_master_bus()
	if not muted and bgm_enabled:
		bgm_player.play()

func compute_bgm_target_db() -> float:
	var offset := (BGM_MENU_DUCK_DB if menu_ducked else 0.0) + (bgm_duck_db if bgm_duck_t > 0.0 else 0.0)
	return BGM_BASE_DB + clampf(offset, -18.0, 0.0)

func set_menu_ducked(on: bool) -> void:
	menu_ducked = on
	if is_instance_valid(bgm_player):
		var target := compute_bgm_target_db()
		if target < bgm_player.volume_db:
			bgm_player.volume_db = target

func trigger_bgm_duck(sec: float = 1.4, db: float = BGM_EVENT_DUCK_DB) -> void:
	if sec <= 0.0:
		return
	bgm_duck_db = minf(bgm_duck_db, db) if bgm_duck_t > 0.0 else db
	bgm_duck_t = maxf(bgm_duck_t, sec)
	if is_instance_valid(bgm_player):
		var target := compute_bgm_target_db()
		if target < bgm_player.volume_db:
			bgm_player.volume_db = target

func _process(delta: float) -> void:
	if step_cd > 0.0:
		step_cd -= delta
	if bgm_duck_t > 0.0:
		bgm_duck_t = maxf(0.0, bgm_duck_t - delta)
		if bgm_duck_t <= 0.0:
			bgm_duck_db = 0.0
	if is_instance_valid(bgm_player) and bgm_enabled and not muted:
		var target := compute_bgm_target_db()
		var rate := 36.0 if target < bgm_player.volume_db else 14.0
		bgm_player.volume_db = move_toward(bgm_player.volume_db, target, rate * delta)

func _exit_tree() -> void:
	cleanup()

func cleanup() -> void:
	for p in players:
		if is_instance_valid(p):
			p.stream_paused = false
			p.stop()
			p.stream = null
			p.queue_free()
	players.clear()
	if is_instance_valid(bgm_player):
		bgm_player.stream_paused = false
		bgm_player.stop()
		bgm_player.stream = null
		bgm_player.queue_free()
	bgm_player = null
	menu_ducked = false
	bgm_duck_t = 0.0
	bgm_duck_db = 0.0
	sounds.clear()

func _apply_master_bus() -> void:
	if AudioServer.get_bus_count() > 0:
		AudioServer.set_bus_volume_db(0, linear_to_db(maxf(audio_vol, 0.0001)))
		AudioServer.set_bus_mute(0, muted or audio_vol <= 0.01)

func toggle_mute() -> bool:
	set_muted(not muted)
	return muted

func set_muted(val: bool) -> void:
	muted = val
	if is_instance_valid(bgm_player):
		bgm_player.stream_paused = muted or not bgm_enabled
		if not muted and bgm_enabled:
			bgm_player.volume_db = compute_bgm_target_db()
			if not bgm_player.playing and bgm_player.stream != null:
				bgm_player.play()
	_apply_master_bus()

func set_bgm_enabled(on: bool) -> void:
	bgm_enabled = on
	if not is_instance_valid(bgm_player):
		return
	if not bgm_enabled:
		bgm_player.stream_paused = true
		bgm_player.stop()
	else:
		bgm_player.stream_paused = muted
		if not muted:
			bgm_player.volume_db = compute_bgm_target_db()
			if bgm_player.stream != null and not bgm_player.playing:
				bgm_player.play()

func set_volume(val: float) -> void:
	audio_vol = clampf(val, 0.0, 1.0)
	_apply_master_bus()

func play(sname: String, pitch_jitter: float = 0.06, vol_db: float = -7.0, base_pitch: float = 1.0) -> void:
	if muted or audio_vol <= 0.01 or not sounds.has(sname):
		return
	var p: AudioStreamPlayer = players[voice_idx]
	voice_idx = (voice_idx + 1) % players.size()
	p.stream = sounds[sname]
	p.volume_db = vol_db
	var mult := randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	p.pitch_scale = clampf(base_pitch * mult, 0.5, 2.5)
	p.play()

func play_parry_streak(streak: int) -> void:
	var s := maxi(1, streak)
	var pitch := clampf(1.0 + float(mini(s - 1, 6)) * 0.12, 1.0, 1.72)
	play("pickup", 0.02, -5.0, pitch)
	if s >= 2:
		play("kunai", 0.02, -8.5, clampf(pitch * 1.15, 1.0, 2.0))

func play_step(on_water: bool, interval: float = 0.28) -> void:
	if step_cd > 0.0:
		return
	step_cd = interval
	play("step_water" if on_water else "step_earth", 0.10, -13.0)

func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var n := samples.size()
	var buf := PackedByteArray()
	buf.resize(n * 2)
	for i in n:
		var v := clampi(int(roundf(samples[i] * 32767.0)), -32768, 32767)
		buf[i * 2] = v & 0xFF
		buf[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = buf
	return wav

func _gen(dur_s: float, fn: Callable) -> AudioStreamWAV:
	var n := int(dur_s * SAMPLE_RATE)
	var arr := PackedFloat32Array()
	arr.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = n * 131 + 7
	var lp := 0.0
	for i in n:
		var t := float(i) / float(SAMPLE_RATE)
		var u := float(i) / float(maxi(1, n - 1))
		var noise := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, noise, 0.22)
		arr[i] = clampf(fn.call(t, u, noise, lp), -0.98, 0.98)
	return _make_wav(arr)

func _build_all_sounds() -> void:
	sounds["step_earth"] = _gen(0.075, func(t: float, u: float, _n: float, lp: float) -> float:
		var env: float = (1.0 - u) * (1.0 - u)
		return (sin(TAU * 95.0 * (1.0 - 0.5 * u) * t) * 0.45 + lp * 0.55) * env * 0.65)
	sounds["step_water"] = _gen(0.14, func(t: float, u: float, n: float, _lp: float) -> float:
		var env: float = sin(u * PI) * (1.0 - u)
		return (n * 0.55 + sin(TAU * (380.0 + 420.0 * u) * t) * 0.30) * env * 0.55)
	sounds["jump"] = _gen(0.13, func(t: float, u: float, _n: float, _lp: float) -> float:
		var f: float = lerpf(210.0, 540.0, u)
		return sin(TAU * f * t) * sin(u * PI) * 0.48)
	sounds["dash"] = _gen(0.19, func(_t: float, u: float, n: float, lp: float) -> float:
		var env: float = sin(u * PI) * (1.0 - 0.4 * u)
		return (n * 0.50 + lp * 0.60) * env * 0.62)
	sounds["attack"] = _gen(0.11, func(t: float, u: float, n: float, _lp: float) -> float:
		var f: float = lerpf(620.0, 190.0, u)
		return (sin(TAU * f * t) * 0.42 + n * 0.38) * (1.0 - u) * 0.55)
	sounds["hit"] = _gen(0.13, func(t: float, u: float, n: float, lp: float) -> float:
		var env: float = exp(-u * 6.5)
		return (sin(TAU * lerpf(160.0, 52.0, u) * t) * 0.72 + n * 0.35 + lp * 0.30) * env * 0.85)
	sounds["rasengan_charge"] = _gen(0.42, func(t: float, u: float, _n: float, lp: float) -> float:
		var f: float = lerpf(180.0, 460.0, u)
		var env: float = sin(u * PI)
		return (sin(TAU * f * t) * 0.45 + sin(TAU * f * 1.5 * t) * 0.25 + lp * 0.22) * env * 0.52)
	sounds["rasengan_burst"] = _gen(0.36, func(t: float, u: float, n: float, lp: float) -> float:
		var env: float = exp(-u * 3.8)
		return (sin(TAU * lerpf(280.0, 68.0, u) * t) * 0.65 + n * 0.35 + lp * 0.45) * env * 0.85)
	sounds["kunai"] = _gen(0.12, func(t: float, u: float, n: float, _lp: float) -> float:
		var env: float = exp(-u * 7.0)
		return (sin(TAU * 1450.0 * t) * 0.48 + sin(TAU * 2180.0 * t) * 0.25 + n * 0.25) * env * 0.50)
	sounds["poof"] = _gen(0.24, func(t: float, u: float, n: float, lp: float) -> float:
		var env: float = exp(-u * 4.5) * sin(minf(1.0, u * 6.0) * PI * 0.5)
		return (lp * 0.65 + n * 0.30 + sin(TAU * 110.0 * t) * 0.25) * env * 0.75)
	sounds["pickup"] = _gen(0.32, func(t: float, u: float, _n: float, _lp: float) -> float:
		var f: float = 659.25 if u < 0.33 else (830.61 if u < 0.66 else 987.77)
		return (sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t)) * (1.0 - 0.75 * u) * 0.42)
	sounds["mission_done"] = _gen(0.55, func(t: float, u: float, _n: float, _lp: float) -> float:
		var f: float = 523.25 if u < 0.24 else (659.25 if u < 0.48 else (783.99 if u < 0.72 else 1046.5))
		return (sin(TAU * f * t) + 0.28 * sin(TAU * f * 2.0 * t)) * (1.0 - 0.65 * u) * 0.48)
	sounds["phase2_roar"] = _gen(0.72, func(t: float, u: float, n: float, lp: float) -> float:
		var roar_f: float = lerpf(145.0, 50.0, u)
		var sweep: float = (sin(TAU * roar_f * t) * 0.52 + sin(TAU * roar_f * 1.5 * t) * 0.25 + lp * 0.42 + n * 0.14) * exp(-u * 2.6) * sin(minf(1.0, u * 10.0) * PI * 0.5)
		var gong_env: float = exp(-u * 2.9) * sin(minf(1.0, u * 24.0) * PI * 0.5)
		var gong: float = (sin(TAU * 196.0 * t) * 0.45 + sin(TAU * 294.0 * t) * 0.30 + sin(TAU * 412.0 * t) * 0.22 + sin(TAU * 587.0 * t) * 0.15) * gong_env
		return (sweep * 0.65 + gong * 0.55) * 0.85)

func _build_bgm_loop() -> void:
	# 8-second seamless D-minor pentatonic ninja lo-fi ambient loop
	var dur := 8.0
	var n := int(dur * SAMPLE_RATE)
	var arr := PackedFloat32Array()
	arr.resize(n)
	var notes := [293.66, 349.23, 392.00, 440.00, 523.25, 440.00, 392.00, 349.23,
				  293.66, 349.23, 440.00, 523.25, 587.33, 523.25, 440.00, 392.00]
	var bass := [146.83, 146.83, 130.81, 130.81, 116.54, 116.54, 130.81, 146.83]
	for i in n:
		var t := float(i) / float(SAMPLE_RATE)
		var step_i := int(t * 2.0) % notes.size()
		var local_t := fmod(t, 0.5)
		var env := exp(-local_t * 5.2) * sin(minf(1.0, local_t * 32.0) * PI * 0.5)
		var fn: float = notes[step_i]
		var pluck := (sin(TAU * fn * t) + 0.32 * sin(TAU * fn * 2.0 * t)) * env * 0.35
		var b_idx := int(t) % bass.size()
		var fb: float = bass[b_idx]
		var b_t := fmod(t, 1.0)
		var pad := sin(TAU * fb * t) * sin(b_t * PI) * 0.22
		arr[i] = clampf(pluck + pad, -0.95, 0.95)
	var wav := _make_wav(arr)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	bgm_player.stream = wav
