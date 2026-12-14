extends Control
## Extracted from mission_system.gd (LetterboxOverlay).

var mode: String = "off"

static func compute_bars(view_size: Vector2, p_mode: String) -> Array[Rect2]:
	var bars: Array[Rect2] = []
	if view_size.x <= 1.0 or view_size.y <= 1.0:
		return bars
	if p_mode == "2.39:1":
		var target_h := view_size.x / 2.39
		if target_h >= view_size.y - 1.0:
			return bars
		var bar_h := (view_size.y - target_h) * 0.5
		bars.append(Rect2(0.0, 0.0, view_size.x, bar_h))
		bars.append(Rect2(0.0, view_size.y - bar_h, view_size.x, bar_h))
	elif p_mode == "1:1":
		var target_w := minf(view_size.x, view_size.y)
		if target_w >= view_size.x - 1.0:
			return bars
		var bar_w := (view_size.x - target_w) * 0.5
		bars.append(Rect2(0.0, 0.0, bar_w, view_size.y))
		bars.append(Rect2(view_size.x - bar_w, 0.0, bar_w, view_size.y))
	return bars

func _draw() -> void:
	for r in compute_bars(size, mode):
		draw_rect(r, Color(0.02, 0.02, 0.03, 1.0), true)
