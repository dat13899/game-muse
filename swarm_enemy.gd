extends Node3D
## Lightweight swarm ninja: capsule body + head + headband, bobbing run. No skeleton.
var _t := 0.0
var _body: MeshInstance3D
var moving := false

func _ready() -> void:
	var shadow := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.55; disc.bottom_radius = 0.55; disc.height = 0.02; disc.radial_segments = 14
	var shmat := StandardMaterial3D.new()
	shmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shmat.albedo_color = Color(0.05, 0.05, 0.10, 0.38)
	shmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material = shmat
	shadow.mesh = disc
	shadow.position.y = 0.03
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.18, 0.30)
	mat.roughness = 0.85
	_body = MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.38; cap.height = 1.15; cap.radial_segments = 8; cap.rings = 4
	cap.material = mat
	_body.mesh = cap
	_body.position.y = 0.85
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_body)
	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.30; sph.height = 0.56; sph.radial_segments = 10; sph.rings = 6
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.96, 0.76, 0.58); skin.roughness = 0.8
	sph.material = skin
	head.mesh = sph
	head.position.y = 1.72
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(head)
	var band := MeshInstance3D.new()
	var box := CylinderMesh.new()
	box.top_radius = 0.31; box.bottom_radius = 0.31; box.height = 0.13; box.radial_segments = 12
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.20, 0.35, 0.85); bmat.roughness = 0.6
	box.material = bmat
	band.mesh = box
	band.position.y = 1.82
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(band)

func trigger_action(_anim: String) -> void:
	pass

func trigger_smoke_burst() -> void:
	if _body:
		_body.scale = Vector3(1.18, 0.88, 1.18)

func _process(delta: float) -> void:
	_t += delta * (9.0 if moving else 2.0)
	if _body:
		_body.position.y = 0.85 + absf(sin(_t)) * (0.09 if moving else 0.02)
		_body.scale = _body.scale.lerp(Vector3.ONE, 1.0 - exp(-10.0 * delta))
		_body.rotation.z = sin(_t) * (0.08 if moving else 0.02)
