extends Control

const LetterboxOverlay = preload("res://letterbox_overlay.gd")
## Extracted from mission_system.gd (PhotoOverlay).

var lens_text: String = ""
var letterbox_mode: String = "off"

func _draw() -> void:
	var s := size
	if s.x <= 1.0 or s.y <= 1.0:
		return
	var line_col := Color(1.0, 1.0, 1.0, 0.24)
	for i in [1, 2]:
		var x := s.x * float(i) / 3.0
		var y := s.y * float(i) / 3.0
		draw_line(Vector2(x, 0.0), Vector2(x, s.y), line_col, 1.0)
		draw_line(Vector2(0.0, y), Vector2(s.x, y), line_col, 1.0)
	if lens_text == "":
		return
	var font := ThemeDB.fallback_font
	if font == null:
		return
	var fsize := 14
	var ts := font.get_string_size(lens_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
	var rx := 18.0
	var pill_h := 26.0
	var ry := s.y - 18.0 - pill_h
	var bars: Array[Rect2] = LetterboxOverlay.compute_bars(s, letterbox_mode)
	if letterbox_mode == "2.39:1" and bars.size() == 2:
		ry = maxf(18.0, s.y - bars[1].size.y - 14.0 - pill_h)
	elif letterbox_mode == "1:1" and bars.size() == 2:
		rx = bars[0].size.x + 18.0
	var rect := Rect2(rx, ry, ts.x + 24.0, pill_h)
	draw_rect(rect, Color(0.05, 0.07, 0.11, 0.72), true)
	draw_rect(rect, Color(0.75, 0.90, 1.0, 0.36), false, 1.0)
	draw_string(font, Vector2(rx + 12.0, ry + 18.0), lens_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.95, 0.98, 1.0, 0.96))
