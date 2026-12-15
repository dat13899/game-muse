extends Node3D
class_name HeroController
## Universal GLB + Skeleton3D + AnimationTree Hero Controller:
## - Loads user's custom res://models/hero.glb (VRoid/Blender/Mixamo) or fallback res://models/hero_rigged.glb
## - Auto-wires Godot AnimationTree (BlendSpace1D Idle->Walk->Run + OneShot Jump & Dash)
## - Injects anime cel-shader (preserving GLB textures) + camera-adaptive outline
## - Adds turn banking, squash & stretch, and footstep dust GPUParticles3D

var model_pivot: Node3D
var anim_player: AnimationPlayer
var anim_tree: AnimationTree
var skeleton: Skeleton3D
var dust_fx: GPUParticles3D
var water_fx: GPUParticles3D
var smoke_fx: GPUParticles3D
var rasengan_root: Node3D
var rasengan_core: MeshInstance3D
var rasengan_shell: MeshInstance3D
var rasengan_light: OmniLight3D
var rasengan_scale := 0.0
var rasengan_active := false
var photo_pose_id: String = "live"

var idle_timer := 0.0
var cur_mode := "loco"
var avail_anims: Dictionary = {}

var blend_speed := 0.0
var squash_y := 1.0
var squash_vel := 0.0
var was_grounded := true
var current_yaw := PI - 0.35
var prev_yaw := PI - 0.35
var bank_z := 0.0

var toon_shader: Shader
var outline_mat: ShaderMaterial
var cloak_mats: Array[ShaderMaterial] = []
var cloth_mod: CloakClothModifier

class CloakClothModifier extends SkeletonModifier3D:
	var time_acc := 0.0
	var wind_val := 0.15
	var turn_swing := 0.0
	var vert_lift := 0.0
	var bone_ids: Dictionary = {}
	var cloak_mats: Array[ShaderMaterial] = []

	func bind_bones(skel: Skeleton3D) -> void:
		for bname in ["chest", "cloak_back", "cloak_back_low", "cloak_l", "cloak_l_low", "cloak_r", "cloak_r_low", "band_tail_l", "band_tail_r", "arm_l", "forearm_l", "hand_l", "arm_r", "forearm_r", "hand_r"]:
			var idx := skel.find_bone(bname)
			if idx >= 0:
				bone_ids[bname] = idx

	func _process_modification() -> void:
		var skel := get_skeleton()
		if skel == null or bone_ids.is_empty():
			return
		var t := time_acc
		var w := wind_val
		var freq := lerpf(3.2, 11.5, clampf(w, 0.0, 1.0))
		var amp := lerpf(0.05, 0.22, clampf(w, 0.0, 1.0))

		# Read live arm directions in chest space so cloak panels actively avoid arm clipping!
		var arm_l_dir := Vector3(0, -1, 0)
		var arm_r_dir := Vector3(0, -1, 0)
		if bone_ids.has("arm_l"):
			arm_l_dir = Basis(skel.get_bone_pose_rotation(bone_ids["arm_l"])) * Vector3(0, -1, 0)
		if bone_ids.has("arm_r"):
			arm_r_dir = Basis(skel.get_bone_pose_rotation(bone_ids["arm_r"])) * Vector3(0, -1, 0)

		var arms_back := maxf(0.0, maxf(-arm_l_dir.z, -arm_r_dir.z))
		var arm_l_fwd := maxf(0.0, arm_l_dir.z)
		var arm_r_fwd := maxf(0.0, arm_r_dir.z)
		var arm_l_out := maxf(0.0, arm_l_dir.x)
		var arm_r_out := maxf(0.0, -arm_r_dir.x)

		# Back cape: lifts cleanly OVER swept-back arms + S-wave ripple + turn swing
		if bone_ids.has("cloak_back"):
			var bi: int = bone_ids["cloak_back"]
			var rx := 0.05 * w + vert_lift * 0.32 + arms_back * 0.34 + sin(t * freq) * amp * 0.65
			var rz := turn_swing * 0.45 + cos(t * freq * 0.7) * amp * 0.26
			skel.set_bone_pose_rotation(bi, skel.get_bone_pose_rotation(bi) * Quaternion.from_euler(Vector3(rx, 0.0, rz)))
		if bone_ids.has("cloak_back_low"):
			var bi: int = bone_ids["cloak_back_low"]
			var rx := -0.04 * w + vert_lift * 0.22 + arms_back * 0.12 + sin(t * freq - 1.75) * amp * 1.15
			var rz := turn_swing * 0.72 + cos(t * freq * 0.7 - 1.2) * amp * 0.40
			skel.set_bone_pose_rotation(bi, skel.get_bone_pose_rotation(bi) * Quaternion.from_euler(Vector3(rx, 0.0, rz)))

		# Side/Front cloth flex: sweeps cleanly back & aside when arms reach forward or out!
		if bone_ids.has("cloak_l"):
			var bi: int = bone_ids["cloak_l"]
			var rx := arms_back * 0.28 + arm_l_fwd * 0.36 + 0.04 * w + vert_lift * 0.18 + sin(t * freq + 0.5) * amp * 0.35
			var rz := (arm_l_fwd * 0.34 + arm_l_out * 0.42 + 0.03 * w) + turn_swing * 0.25
			skel.set_bone_pose_rotation(bi, skel.get_bone_pose_rotation(bi) * Quaternion.from_euler(Vector3(rx, 0.0, rz)))
		if bone_ids.has("cloak_l_low"):
			var bi: int = bone_ids["cloak_l_low"]
			var rx := arms_back * 0.16 + arm_l_fwd * 0.16 + sin(t * freq - 1.4) * amp * 0.65 - 0.03 * w
			var rz := arm_l_fwd * 0.18 + arm_l_out * 0.22 + turn_swing * 0.35
			skel.set_bone_pose_rotation(bi, skel.get_bone_pose_rotation(bi) * Quaternion.from_euler(Vector3(rx, 0.0, rz)))

		if bone_ids.has("cloak_r"):
			var bi: int = bone_ids["cloak_r"]
			var rx := arms_back * 0.28 + arm_r_fwd * 0.36 + 0.04 * w + vert_lift * 0.18 + sin(t * freq + 1.8) * amp * 0.35
			var rz := -(arm_r_fwd * 0.34 + arm_r_out * 0.42 + 0.03 * w) + turn_swing * 0.25
			skel.set_bone_pose_rotation(bi, skel.get_bone_pose_rotation(bi) * Quaternion.from_euler(Vector3(rx, 0.0, rz)))
		if bone_ids.has("cloak_r_low"):
			var bi: int = bone_ids["cloak_r_low"]
			var rx := arms_back * 0.16 + arm_r_fwd * 0.16 + sin(t * freq - 1.4 + 1.1) * amp * 0.65 - 0.03 * w
			var rz := -(arm_r_fwd * 0.18 + arm_r_out * 0.22) + turn_swing * 0.35
			skel.set_bone_pose_rotation(bi, skel.get_bone_pose_rotation(bi) * Quaternion.from_euler(Vector3(rx, 0.0, rz)))

		# Headband tails: whip rapidly in the wind
		for pair_b in [["band_tail_l", 0.0], ["band_tail_r", 1.1]]:
			var bn: String = pair_b[0]
			var ph: float = pair_b[1]
			if bone_ids.has(bn):
				var bi: int = bone_ids[bn]
				var rx := 0.14 * w + sin(t * freq * 1.3 + ph) * amp * 1.15
				var rz := turn_swing * 0.65 + cos(t * freq * 1.1 + ph) * amp * 0.55
				skel.set_bone_pose_rotation(bi, skel.get_bone_pose_rotation(bi) * Quaternion.from_euler(Vector3(rx, 0.0, rz)))

		# Feed live skinned arm capsule coordinates to GPU cloth push-out shader
		if not cloak_mats.is_empty() and bone_ids.has("arm_l") and bone_ids.has("hand_l") and bone_ids.has("arm_r") and bone_ids.has("hand_r"):
			var chest_c := skel.get_bone_global_pose(bone_ids["chest"]).origin if bone_ids.has("chest") else Vector3(0.0, 1.20, 0.0)
			var sh_l := skel.get_bone_global_pose(bone_ids["arm_l"]).origin
			var el_l := skel.get_bone_global_pose(bone_ids["forearm_l"]).origin
			var wr_l_raw := skel.get_bone_global_pose(bone_ids["hand_l"]).origin
			var wr_l := wr_l_raw + (wr_l_raw - el_l).normalized() * 0.04
			var sh_r := skel.get_bone_global_pose(bone_ids["arm_r"]).origin
			var el_r := skel.get_bone_global_pose(bone_ids["forearm_r"]).origin
			var wr_r_raw := skel.get_bone_global_pose(bone_ids["hand_r"]).origin
			var wr_r := wr_r_raw + (wr_r_raw - el_r).normalized() * 0.04
			for cm in cloak_mats:
				cm.set_shader_parameter("u_chest_c", chest_c)
				cm.set_shader_parameter("u_sh_l", sh_l)
				cm.set_shader_parameter("u_el_l", el_l)
				cm.set_shader_parameter("u_wr_l", wr_l)
				cm.set_shader_parameter("u_sh_r", sh_r)
				cm.set_shader_parameter("u_el_r", el_r)
				cm.set_shader_parameter("u_wr_r", wr_r)

func _init() -> void:
	toon_shader = load("res://toon_chibi.gdshader")
	outline_mat = ShaderMaterial.new()
	outline_mat.shader = load("res://chibi_outline.gdshader")
	outline_mat.set_shader_parameter("outline_width", 0.018)
	outline_mat.set_shader_parameter("outline_color", Color(0.14, 0.11, 0.16))

func _ready() -> void:
	model_pivot = Node3D.new()
	add_child(model_pivot)
	_load_glb_character()
	_build_accessories()
	_build_dust_particles()
	rotation.y = current_yaw

var _tails: Array = []
func _build_accessories() -> void:
	# Sprint 118: back scroll, kunai pouch, fluttering headband tails
	var scroll := MeshInstance3D.new()
	var sc := CylinderMesh.new(); sc.top_radius = 0.09; sc.bottom_radius = 0.09; sc.height = 0.72; sc.radial_segments = 12
	var smat := StandardMaterial3D.new(); smat.albedo_color = Color(0.96, 0.90, 0.76); smat.roughness = 0.8
	sc.material = smat
	scroll.mesh = sc
	scroll.position = Vector3(0.0, 1.12, 0.24)
	scroll.rotation.z = PI * 0.5
	scroll.rotation.y = 0.25
	model_pivot.add_child(scroll)
	for sx in [-0.30, 0.30]:
		var cap := MeshInstance3D.new()
		var cc := CylinderMesh.new(); cc.top_radius = 0.105; cc.bottom_radius = 0.105; cc.height = 0.07; cc.radial_segments = 12
		var cmat := StandardMaterial3D.new(); cmat.albedo_color = Color(0.82, 0.20, 0.16)
		cc.material = cmat
		cap.mesh = cc
		cap.position = Vector3(sx, 1.12 + sx * 0.25, 0.24)
		cap.rotation.z = PI * 0.5
		model_pivot.add_child(cap)
	var pouch := MeshInstance3D.new()
	var pb := BoxMesh.new(); pb.size = Vector3(0.20, 0.24, 0.10)
	var pmat := StandardMaterial3D.new(); pmat.albedo_color = Color(0.25, 0.30, 0.55); pmat.roughness = 0.85
	pb.material = pmat
	pouch.mesh = pb
	pouch.position = Vector3(0.24, 0.78, 0.16)
	pouch.rotation.y = -0.4
	model_pivot.add_child(pouch)
	for tx in [-0.07, 0.07]:
		var tail := MeshInstance3D.new()
		var tb := BoxMesh.new(); tb.size = Vector3(0.09, 0.42, 0.02)
		var tmat := StandardMaterial3D.new(); tmat.albedo_color = Color(0.16, 0.28, 0.72); tmat.roughness = 0.8
		tb.material = tmat
		tail.mesh = tb
		tail.position = Vector3(tx, 1.38, 0.20)
		model_pivot.add_child(tail)
		_tails.append(tail)

func _load_glb_character() -> void:
	var path := "res://models/hero.glb"

	var scene_root: Node = null
	var gpath := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(gpath):
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(gpath, state) == OK:
			scene_root = doc.generate_scene(state)
	if scene_root == null and ResourceLoader.exists(path):
		var packed := load(path) as PackedScene
		if packed:
			scene_root = packed.instantiate()

	if scene_root == null:
		push_error("HeroController failed to load GLB: " + path)
		return

	model_pivot.add_child(scene_root)
	# glTF characters face +Z; Godot local forward is -Z -> rotate Y by PI
	if scene_root is Node3D:
		(scene_root as Node3D).rotation.y = PI

	anim_player = _find_node_type(scene_root, "AnimationPlayer") as AnimationPlayer
	skeleton = _find_node_type(scene_root, "Skeleton3D") as Skeleton3D
	_upgrade_cel_materials(scene_root)
	_auto_normalize_scale(scene_root)
	_setup_animation_tree(scene_root)
	if skeleton:
		cloth_mod = CloakClothModifier.new()
		skeleton.add_child(cloth_mod)
		cloth_mod.bind_bones(skeleton)
		cloth_mod.cloak_mats = cloak_mats
		_build_rasengan_attach(skeleton)

func _find_node_type(root: Node, type_name: String) -> Node:
	if root.get_class() == type_name:
		return root
	for ch in root.get_children():
		var hit := _find_node_type(ch, type_name)
		if hit:
			return hit
	return null

func _upgrade_cel_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var mesh := mi.mesh
		if mesh:
			for s in mesh.get_surface_count():
				var orig := mi.get_active_material(s)
				if orig == null:
					orig = mesh.surface_get_material(s)
				var tex: Texture2D = null
				var col := Color(1, 1, 1, 1)
				var mat_name := ""
				if orig is BaseMaterial3D:
					var bm := orig as BaseMaterial3D
					tex = bm.albedo_texture
					col = bm.albedo_color
					mat_name = bm.resource_name.to_lower()
				elif orig:
					mat_name = orig.resource_name.to_lower()

				var smat := ShaderMaterial.new()
				smat.shader = toon_shader
				smat.set_shader_parameter("base_color", col)
				smat.set_shader_parameter("use_tex", tex != null)
				if tex:
					smat.set_shader_parameter("albedo_tex", tex)

				if "face" in mat_name or "eye" in mat_name or "skin" in mat_name:
					smat.set_shader_parameter("is_unlit_face", true)
					smat.set_shader_parameter("shadow_tint", Color(0.84, 0.66, 0.64))
					smat.set_shader_parameter("rim_strength", 0.14)
				elif "hair" in mat_name:
					smat.set_shader_parameter("hair_spec", 0.85)
					smat.set_shader_parameter("shadow_tint", Color(0.68, 0.56, 0.42) if col.r > 0.7 and col.b < 0.5 else Color(0.58, 0.62, 0.78))
					smat.set_shader_parameter("rim_strength", 0.30)
				elif "cloak" in mat_name or "cape" in mat_name or "scarf" in mat_name:
					if col.r > 0.72 and col.g > 0.72:
						smat.set_shader_parameter("shadow_tint", Color(0.68, 0.71, 0.77))
					else:
						smat.set_shader_parameter("shadow_tint", Color(0.42, 0.14, 0.24))
					smat.set_shader_parameter("rim_strength", 0.24)
					smat.set_shader_parameter("cloth_wind", 0.18)
					smat.set_shader_parameter("arm_push_r", 0.078)
					cloak_mats.append(smat)
					var cloak_out := outline_mat.duplicate() as ShaderMaterial
					cloak_out.set_shader_parameter("cloth_wind", 0.18)
					cloak_out.set_shader_parameter("arm_push_r", 0.078)
					cloak_mats.append(cloak_out)
					smat.next_pass = cloak_out
					mi.set_surface_override_material(s, smat)
					continue
				elif "lining" in mat_name:
					smat.set_shader_parameter("shadow_tint", Color(0.32, 0.34, 0.38))
					smat.set_shader_parameter("rim_strength", 0.18)
					smat.set_shader_parameter("cloth_wind", 0.18)
					smat.set_shader_parameter("arm_push_r", 0.058)
					cloak_mats.append(smat)
					mi.set_surface_override_material(s, smat)
					continue
				elif "gold" in mat_name or "sword" in mat_name or "metal" in mat_name or "plate" in mat_name:
					smat.set_shader_parameter("shadow_tint", Color(0.52, 0.56, 0.68))
					smat.set_shader_parameter("rim_strength", 0.50)
				else:
					smat.set_shader_parameter("shadow_tint", Color(0.52, 0.54, 0.62))
					smat.set_shader_parameter("rim_strength", 0.22)

				smat.next_pass = outline_mat
				mi.set_surface_override_material(s, smat)

	for ch in node.get_children():
		_upgrade_cel_materials(ch)

func _auto_normalize_scale(scene_root: Node) -> void:
	if not (scene_root is Node3D):
		return
	var mi := _find_node_type(scene_root, "MeshInstance3D") as MeshInstance3D
	if mi and mi.mesh:
		var aabb := mi.mesh.get_aabb()
		if aabb.size.y > 0.2:
			var target_h := 1.56 if aabb.size.y > 1.48 else 1.38
			var sc := clampf(target_h / aabb.size.y, 0.35, 2.5)
			(scene_root as Node3D).scale = Vector3(sc, sc, sc)

func _match_anim(names: PackedStringArray, keywords: Array, fallback: String) -> String:
	for kw in keywords:
		for n in names:
			if kw in n.to_lower():
				return n
	return fallback

func _setup_animation_tree(scene_root: Node) -> void:
	if anim_player == null:
		return
	var names := anim_player.get_animation_list()
	if names.is_empty():
		return

	var first := names[0]
	var a_idle := _match_anim(names, ["idle", "stand", "breath"], first)
	var a_walk := _match_anim(names, ["walk"], a_idle)
	var a_run  := _match_anim(names, ["run", "sprint", "jog"], a_walk)

	var loop_specs := {
		"loco_idle": a_idle,
		"loco_walk": a_walk,
		"loco_run":  a_run,
		"water":     _match_anim(names, ["waterrun"], a_run),
		"fall":      _match_anim(names, ["fall"], a_run),
		"climb":     _match_anim(names, ["climb"], a_run),
		"block":     _match_anim(names, ["block"], a_idle),
		"idle_cross": _match_anim(names, ["idle_crossarms"], a_idle),
		"idle_look":  _match_anim(names, ["idle_lookaround"], a_idle),
	}
	for k in loop_specs:
		var anim := anim_player.get_animation(loop_specs[k])
		if anim:
			anim.loop_mode = Animation.LOOP_LINEAR

	var action_list := [
		["Jump",            ["jump", "air"]],
		["DoubleJump",      ["doublejump"]],
		["Land",            ["land"]],
		["Dash",            ["dash", "dodge", "roll"]],
		["Slide",           ["slide"]],
		["Stop",            ["stop"]],
		["Turn180",         ["turn180"]],
		["Attack_1",        ["attack_1"]],
		["Attack_2",        ["attack_2"]],
		["Attack_3",        ["attack_3"]],
		["Rasengan_Charge", ["rasengan_charge"]],
		["Rasengan_Dash",   ["rasengan_dash"]],
		["Throw",           ["throw"]],
		["KageBunshin",     ["kagebunshin"]],
		["Pose_Hokage",     ["pose_hokage"]],
		["Wave",            ["wave"]],
		["Hit_Stagger",     ["hit_stagger"]],
		["Knockdown",       ["knockdown"]],
		["GetUp",           ["getup"]],
	]

	var tree_root := AnimationNodeBlendTree.new()

	# 1. Synced Locomotion BlendSpace1D (Idle -> Walk -> Run)
	var bs := AnimationNodeBlendSpace1D.new()
	bs.min_space = 0.0
	bs.max_space = 1.0
	bs.sync = true
	for pair in [[0.0, a_idle], [0.52, a_walk], [1.0, a_run]]:
		var na := AnimationNodeAnimation.new()
		na.animation = pair[1]
		bs.add_blend_point(na, float(pair[0]))
	tree_root.add_node("locomotion", bs, Vector2(-320, 0))

	# 2. Continuous / Looping Modes Transition
	var mode_keys := ["loco", "water", "fall", "climb", "block", "idle_cross", "idle_look"]
	var mode_tr := AnimationNodeTransition.new()
	mode_tr.xfade_time = 0.12
	mode_tr.input_count = mode_keys.size()
	for i in mode_keys.size():
		mode_tr.set_input_name(i, mode_keys[i])
	tree_root.add_node("mode_pick", mode_tr, Vector2(-80, 0))
	tree_root.connect_node("mode_pick", 0, "locomotion")
	for i in range(1, mode_keys.size()):
		var mk: String = mode_keys[i]
		var na := AnimationNodeAnimation.new()
		na.animation = loop_specs[mk]
		var nodename := "mode_" + mk
		tree_root.add_node(nodename, na, Vector2(-320, 80 * i))
		tree_root.connect_node("mode_pick", i, nodename)

	# 3. All 19 Discrete Actions Transition -> OneShot
	var act_tr := AnimationNodeTransition.new()
	act_tr.xfade_time = 0.0
	act_tr.input_count = action_list.size()
	for i in action_list.size():
		var aname: String = action_list[i][0]
		var matched := _match_anim(names, action_list[i][1], a_run)
		avail_anims[aname] = matched
		if matched != a_idle and matched != a_walk and matched != a_run:
			var anim := anim_player.get_animation(matched)
			if anim:
				anim.loop_mode = Animation.LOOP_LINEAR if aname == "Rasengan_Charge" else Animation.LOOP_NONE
		act_tr.set_input_name(i, aname)
	tree_root.add_node("action_pick", act_tr, Vector2(-80, 260))
	for i in action_list.size():
		var aname: String = action_list[i][0]
		var na := AnimationNodeAnimation.new()
		na.animation = avail_anims[aname]
		var nodename := "act_" + aname
		tree_root.add_node(nodename, na, Vector2(-320, 620 + 40 * i))
		tree_root.connect_node("action_pick", i, nodename)

	var os_act := AnimationNodeOneShot.new()
	os_act.fadein_time = 0.06
	os_act.fadeout_time = 0.14
	tree_root.add_node("action_shot", os_act, Vector2(180, 60))
	tree_root.connect_node("action_shot", 0, "mode_pick")
	tree_root.connect_node("action_shot", 1, "action_pick")
	tree_root.connect_node("output", 0, "action_shot")

	anim_tree = AnimationTree.new()
	anim_tree.tree_root = tree_root
	scene_root.add_child(anim_tree)
	anim_tree.anim_player = anim_tree.get_path_to(anim_player)
	anim_tree.active = true
	anim_tree.set("parameters/mode_pick/transition_request", "loco")

func _build_rasengan_attach(skel: Skeleton3D) -> void:
	var bidx := skel.find_bone("hand_r")
	if bidx < 0:
		bidx = skel.find_bone("forearm_r")
	if bidx < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_name = skel.get_bone_name(bidx)
	skel.add_child(att)

	rasengan_root = Node3D.new()
	rasengan_root.position = Vector3(0.0, -0.02, 0.08)
	rasengan_root.visible = false
	att.add_child(rasengan_root)

	var s_in := SphereMesh.new()
	s_in.radius = 0.11; s_in.height = 0.22; s_in.radial_segments = 14; s_in.rings = 8
	var mat_in := StandardMaterial3D.new()
	mat_in.albedo_color = Color(0.85, 0.96, 1.0)
	mat_in.emission_enabled = true; mat_in.emission = Color(0.45, 0.86, 1.0); mat_in.emission_energy_multiplier = 3.2
	mat_in.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s_in.material = mat_in
	rasengan_core = MeshInstance3D.new(); rasengan_core.mesh = s_in; rasengan_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rasengan_root.add_child(rasengan_core)

	var s_out := SphereMesh.new()
	s_out.radius = 0.17; s_out.height = 0.34; s_out.radial_segments = 14; s_out.rings = 8
	var mat_out := StandardMaterial3D.new()
	mat_out.albedo_color = Color(0.25, 0.72, 1.0, 0.42)
	mat_out.emission_enabled = true; mat_out.emission = Color(0.20, 0.68, 1.0); mat_out.emission_energy_multiplier = 1.8
	mat_out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s_out.material = mat_out
	rasengan_shell = MeshInstance3D.new(); rasengan_shell.mesh = s_out; rasengan_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rasengan_root.add_child(rasengan_shell)

	rasengan_light = OmniLight3D.new()
	rasengan_light.light_color = Color(0.32, 0.78, 1.0)
	rasengan_light.light_energy = 1.1
	rasengan_light.omni_range = 2.2
	rasengan_root.add_child(rasengan_light)

func _build_dust_particles() -> void:
	dust_fx = GPUParticles3D.new()
	dust_fx.amount = 14; dust_fx.lifetime = 0.42; dust_fx.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.35, 1.0); pm.spread = 28.0
	pm.initial_velocity_min = 0.8; pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0.0, 0.4, 0.0); pm.scale_min = 0.5; pm.scale_max = 1.0
	pm.color = Color(0.92, 0.90, 0.84, 0.38)
	dust_fx.process_material = pm
	var sm := SphereMesh.new(); sm.radius = 0.055; sm.height = 0.09; sm.radial_segments = 6; sm.rings = 3
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.92, 0.90, 0.84, 0.38)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mat; dust_fx.draw_pass_1 = sm
	dust_fx.position = Vector3(0.0, 0.06, 0.38); dust_fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust_fx)

	# Blue water-chakra splash ripples when running across lakes
	water_fx = GPUParticles3D.new()
	water_fx.amount = 18; water_fx.lifetime = 0.45; water_fx.emitting = false
	var wpm := ParticleProcessMaterial.new()
	wpm.direction = Vector3(0.0, 0.6, 0.6); wpm.spread = 48.0
	wpm.initial_velocity_min = 1.2; wpm.initial_velocity_max = 2.6
	wpm.gravity = Vector3(0.0, -4.5, 0.0); wpm.scale_min = 0.5; wpm.scale_max = 1.1
	wpm.color = Color(0.42, 0.86, 1.0, 0.72)
	water_fx.process_material = wpm
	var wsm := SphereMesh.new(); wsm.radius = 0.045; wsm.height = 0.08; wsm.radial_segments = 6; wsm.rings = 3
	var wmat := StandardMaterial3D.new(); wmat.albedo_color = Color(0.55, 0.90, 1.0, 0.75)
	wmat.emission_enabled = true; wmat.emission = Color(0.30, 0.78, 1.0); wmat.emission_energy_multiplier = 1.4
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wsm.material = wmat; water_fx.draw_pass_1 = wsm
	water_fx.position = Vector3(0.0, 0.05, 0.12); water_fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_fx)

	# Ninja smoke puff burst (Kage Bunshin & Shunshin Dash)
	smoke_fx = GPUParticles3D.new()
	smoke_fx.amount = 20; smoke_fx.lifetime = 0.60; smoke_fx.one_shot = true; smoke_fx.explosiveness = 0.92; smoke_fx.emitting = false
	var spm := ParticleProcessMaterial.new()
	spm.direction = Vector3(0.0, 0.5, 0.0); spm.spread = 180.0
	spm.initial_velocity_min = 1.4; spm.initial_velocity_max = 3.2
	spm.gravity = Vector3(0.0, 1.0, 0.0); spm.scale_min = 1.4; spm.scale_max = 2.8
	spm.color = Color(0.96, 0.96, 0.98, 0.75)
	smoke_fx.process_material = spm
	var ssm := SphereMesh.new(); ssm.radius = 0.14; ssm.height = 0.24; ssm.radial_segments = 8; ssm.rings = 4
	var smat := StandardMaterial3D.new(); smat.albedo_color = Color(0.95, 0.96, 0.98, 0.72)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ssm.material = smat; smoke_fx.draw_pass_1 = ssm
	smoke_fx.position = Vector3(0.0, 0.65, 0.0); smoke_fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smoke_fx)

func set_mode(mode_name: String) -> void:
	if mode_name == cur_mode:
		return
	cur_mode = mode_name
	if anim_tree:
		anim_tree.set("parameters/mode_pick/transition_request", mode_name)

func trigger_action(anim_name: String) -> void:
	if anim_tree and avail_anims.has(anim_name):
		anim_tree.set("parameters/action_pick/transition_request", anim_name)
		anim_tree.set("parameters/action_shot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func abort_action() -> void:
	if anim_tree:
		anim_tree.set("parameters/action_shot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)

func set_rasengan_visible(active: bool) -> void:
	rasengan_active = active

func set_photo_pose(pose_id: String) -> void:
	photo_pose_id = pose_id
	if not anim_tree:
		return
	var anim_map := {"rasengan": "Rasengan_Charge", "wave": "Wave", "taijutsu": "Attack_2"}
	if pose_id == "live" or not anim_map.has(pose_id):
		photo_pose_id = "live"
		abort_action()
		set_rasengan_visible(false)
		rasengan_scale = 0.0
		if rasengan_root:
			rasengan_root.visible = false
		if anim_tree.process_mode == Node.PROCESS_MODE_DISABLED:
			anim_tree.advance(0.15)
		return
	var is_ras := pose_id == "rasengan"
	set_rasengan_visible(is_ras)
	if rasengan_root:
		rasengan_scale = 1.0 if is_ras else 0.0
		rasengan_root.visible = is_ras
		rasengan_root.scale = Vector3.ONE if is_ras else Vector3.ZERO
	trigger_action(anim_map[pose_id])
	anim_tree.advance(0.15)

func trigger_smoke_burst() -> void:
	if smoke_fx:
		smoke_fx.restart()
		smoke_fx.emitting = true

func trigger_jump() -> void:
	squash_y = 1.18
	trigger_action("Jump")

func trigger_dash() -> void:
	squash_y = 0.82
	trigger_smoke_burst()
	trigger_action("Dash")

func update_hero(dt: float, facing: Vector2, speed_norm: float, is_grounded: bool, vert_vel: float = 0.0, on_water: bool = false, is_climbing: bool = false, is_blocking: bool = false) -> void:
	if facing.length_squared() > 0.001:
		var wanted := atan2(-facing.x, -facing.y)
		current_yaw = lerp_angle(current_yaw, wanted, 1.0 - exp(-14.0 * dt))
	var yaw_delta := wrapf(current_yaw - prev_yaw, -PI, PI) / maxf(0.001, dt)
	prev_yaw = current_yaw
	rotation.y = current_yaw
	for ti in _tails.size():
		_tails[ti].rotation.x = 0.35 + sin(Time.get_ticks_msec() * 0.006 + float(ti) * 1.7) * 0.18 + speed_norm * 0.55

	# Banking / lean into turns
	var target_bank := clampf(-yaw_delta * 0.045 * clampf(speed_norm, 0.0, 1.0), -0.22, 0.22)
	bank_z = lerpf(bank_z, target_bank, 1.0 - exp(-12.0 * dt))

	# Landing squash & spring recovery (volume-preserving)
	if not was_grounded and is_grounded:
		squash_y = 0.78
	was_grounded = is_grounded
	var sq_force := (1.0 - squash_y) * 95.0 - squash_vel * 14.0
	squash_vel += sq_force * dt
	squash_y = clampf(squash_y + squash_vel * dt, 0.72, 1.26)
	var inv_xz := 1.0 / sqrt(maxf(0.5, squash_y))

	if model_pivot:
		model_pivot.rotation.z = bank_z
		model_pivot.scale = Vector3(inv_xz, squash_y, inv_xz)

	# Drive AnimationTree BlendSpace1D & continuous state transitions
	blend_speed = lerpf(blend_speed, clampf(speed_norm, 0.0, 1.0), 1.0 - exp(-12.0 * dt))
	if anim_tree:
		anim_tree.set("parameters/locomotion/blend_position", blend_speed)

	# Auto-select continuous mode (Block > Climb > Fall > WaterRun > Idle variants > Locomotion)
	if is_blocking:
		idle_timer = 0.0
		set_mode("block")
	elif is_climbing:
		idle_timer = 0.0
		set_mode("climb")
	elif not is_grounded and vert_vel < -1.2:
		idle_timer = 0.0
		set_mode("fall")
	elif on_water and speed_norm > 0.15:
		idle_timer = 0.0
		set_mode("water")
	elif is_grounded and speed_norm < 0.05:
		idle_timer += dt
		if idle_timer > 11.0:
			idle_timer = 0.0
		if idle_timer > 7.5:
			set_mode("idle_look")
		elif idle_timer > 3.8:
			set_mode("idle_cross")
		else:
			set_mode("loco")
	else:
		idle_timer = 0.0
		set_mode("loco")

	# Animate glowing spinning Rasengan chakra orb when charging or dashing
	if rasengan_root:
		var target_rs := 1.0 if rasengan_active else 0.0
		rasengan_scale = lerpf(rasengan_scale, target_rs, 1.0 - exp(-16.0 * dt))
		rasengan_root.visible = rasengan_scale > 0.03
		if rasengan_root.visible:
			rasengan_root.scale = Vector3(rasengan_scale, rasengan_scale, rasengan_scale)
			rasengan_core.rotate_y(dt * 18.0)
			rasengan_shell.rotate_x(dt * 14.0)
			rasengan_shell.rotate_z(-dt * 11.0)

	# Real-time Hokage cloak & headband cloth physics (wind + turn swing + jump/fall updraft)
	var air_w := clampf(absf(vert_vel) * 0.09, 0.0, 0.6) if not is_grounded else 0.0
	var cloth_w := clampf(0.16 + blend_speed * 0.88 + air_w + (0.45 if is_climbing else 0.0), 0.14, 1.35)
	for cm in cloak_mats:
		cm.set_shader_parameter("cloth_wind", cloth_w)
	if cloth_mod:
		cloth_mod.time_acc += dt
		cloth_mod.wind_val = lerpf(cloth_mod.wind_val, cloth_w, 1.0 - exp(-10.0 * dt))
		cloth_mod.turn_swing = lerpf(cloth_mod.turn_swing, clampf(-yaw_delta * 0.075, -0.45, 0.45), 1.0 - exp(-9.0 * dt))
		var target_lift := clampf(-vert_vel * 0.065, -0.35, 0.48) if not is_grounded else 0.0
		cloth_mod.vert_lift = lerpf(cloth_mod.vert_lift, target_lift, 1.0 - exp(-10.0 * dt))

	if dust_fx:
		dust_fx.emitting = is_grounded and (not on_water) and blend_speed > 0.65
	if water_fx:
		water_fx.emitting = is_grounded and on_water and speed_norm > 0.15

func set_frozen(frozen: bool) -> void:
	if anim_tree:
		anim_tree.process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT
	if cloth_mod:
		cloth_mod.active = not frozen
	if dust_fx:
		dust_fx.speed_scale = 0.0 if frozen else 1.0
	if water_fx:
		water_fx.speed_scale = 0.0 if frozen else 1.0
