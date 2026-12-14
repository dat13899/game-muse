shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;

void fragment() {
	vec2 uv = UV;
	float band = smoothstep(0.18, 0.52, abs(uv.y - 0.50));
	float r = band * 0.0042;
	vec3 col = texture(screen_tex, uv).rgb * 0.28;
	col += texture(screen_tex, uv + vec2(r, 0.0)).rgb * 0.12;
	col += texture(screen_tex, uv - vec2(r, 0.0)).rgb * 0.12;
	col += texture(screen_tex, uv + vec2(0.0, r * 1.6)).rgb * 0.12;
	col += texture(screen_tex, uv - vec2(0.0, r * 1.6)).rgb * 0.12;
	col += texture(screen_tex, uv + vec2(r, r * 1.6)).rgb * 0.06;
	col += texture(screen_tex, uv - vec2(r, r * 1.6)).rgb * 0.06;
	col += texture(screen_tex, uv + vec2(-r, r * 1.6)).rgb * 0.06;
	col += texture(screen_tex, uv + vec2(r, -r * 1.6)).rgb * 0.06;
	// warm grade + gentle vignette
	col *= vec3(1.045, 1.01, 0.94);
	float vig = smoothstep(1.25, 0.45, distance(uv, vec2(0.5, 0.48)) * 1.55);
	col *= mix(0.82, 1.0, vig);
	COLOR = vec4(col, 1.0);
}
