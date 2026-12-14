extends Control
## Extracted from mission_system.gd (WaypointCompassCanvas).

var markers: Array[Dictionary] = []
var active := false
var dist_m := 0

func _draw_compass_arrow(m: Dictionary, font: Font) -> void:
	var arrow_pos: Vector2 = m["pos"]
	var arrow_dir: Vector2 = m["dir"]
	if arrow_dir.length_squared() < 0.0001:
		return
	var f := arrow_dir.normalized()
	var p := Vector2(-f.y, f.x)
	var outer := PackedVector2Array([
		arrow_pos + f * 15.0,
		arrow_pos - f * 11.0 + p * 12.0,
		arrow_pos - f * 5.0,
		arrow_pos - f * 11.0 - p * 12.0,
	])
	draw_colored_polygon(outer, m["outer_col"])
	var inner := PackedVector2Array([
		arrow_pos + f * 12.5,
		arrow_pos - f * 8.5 + p * 9.5,
		arrow_pos - f * 3.5,
		arrow_pos - f * 8.5 - p * 9.5,
	])
	draw_colored_polygon(inner, m["fill_col"])
	if font:
		var txt: String = m["label"]
		var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var box_sz := Vector2(maxf(48.0, tw + 12.0), 17.0)
		var pill_c := arrow_pos - f * 26.0
		pill_c.x = clampf(pill_c.x, box_sz.x * 0.5 + 8.0, maxf(box_sz.x * 0.5 + 8.0, size.x - box_sz.x * 0.5 - 8.0))
		pill_c.y = clampf(pill_c.y, box_sz.y * 0.5 + 8.0, maxf(box_sz.y * 0.5 + 8.0, size.y - box_sz.y * 0.5 - 8.0))
		var rect := Rect2(pill_c - box_sz * 0.5, box_sz)
		draw_rect(rect, m["pill_bg"], true)
		draw_rect(rect, m["pill_border"], false, 1.0)
		draw_string(font, Vector2(rect.position.x + 2.0, rect.position.y + 13.0), txt, HORIZONTAL_ALIGNMENT_CENTER, box_sz.x - 4.0, 11, m["text_col"])

func _draw() -> void:
	if markers.is_empty():
		return
	var font := get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	for m in markers:
		_draw_compass_arrow(m, font)
