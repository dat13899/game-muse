shader_type canvas_item;

// Lightweight edge vignette without copying hint_screen_texture every frame
void fragment() {
	float vig = smoothstep(1.42, 0.58, distance(UV, vec2(0.5, 0.48)) * 1.45);
	float alpha = (1.0 - vig) * 0.14;
	COLOR = vec4(0.06, 0.07, 0.10, alpha);
}
