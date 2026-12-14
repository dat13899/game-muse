extends RefCounted
## Shared Godot test helpers for Millbrook Hokage 3D.

static func assert_near(a: float, b: float, eps: float = 0.01, msg: String = "") -> void:
	assert(absf(a - b) <= eps, "%s (got %s, expected %s)" % [msg, str(a), str(b)])

static func check(tree: SceneTree, cond: bool, msg: String) -> bool:
	if not cond:
		push_error("ASSERT_FAIL: " + msg)
		tree.quit(1)
		return false
	return true

static func check_near(tree: SceneTree, a: float, b: float, eps: float = 0.01, msg: String = "") -> bool:
	return check(tree, absf(a - b) <= eps, "%s (got %s, expected %s)" % [msg, str(a), str(b)])
