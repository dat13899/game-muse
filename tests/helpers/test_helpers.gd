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

static func quit_clean(tree: SceneTree, root_node: Node, code: int = 0) -> void:
	if is_instance_valid(root_node):
		if root_node.get("sfx") != null:
			root_node.sfx.cleanup()
		root_node.queue_free()
		await tree.create_timer(0.25).timeout
		await tree.process_frame
		await tree.process_frame
	tree.quit(code)
