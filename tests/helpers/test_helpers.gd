extends RefCounted
## Shared Godot test helpers for Millbrook Hokage 3D.

static func assert_near(a: float, b: float, eps: float = 0.01, msg: String = "") -> void:
	assert(absf(a - b) <= eps, "%s (got %s, expected %s)" % [msg, str(a), str(b)])
