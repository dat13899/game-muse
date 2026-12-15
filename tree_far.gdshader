shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
varying vec2 uv2;
varying vec4 inst_col;
void vertex() {
	uv2 = UV;
	inst_col = COLOR;
}
void fragment() {
	vec2 p = uv2 - vec2(0.5, 0.58);
	float blob = length(p * vec2(1.15, 1.35));
	float trunk = step(abs(uv2.x - 0.5), 0.035) * step(uv2.y, 0.42);
	if (blob > 0.40 && trunk < 0.5) discard;
	vec3 green = mix(vec3(0.07, 0.30, 0.09), vec3(0.30, 0.55, 0.17), clamp(uv2.y, 0.0, 1.0));
	if (inst_col.r > 0.98 && inst_col.g < 0.7) {
		green = mix(vec3(0.92, 0.52, 0.62), vec3(1.0, 0.78, 0.84), uv2.y);
	} else {
		green *= inst_col.rgb;
	}
	ALBEDO = mix(green, vec3(0.32, 0.22, 0.14), trunk);
	ALPHA = 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.9;
}
