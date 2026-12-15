shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
varying vec2 uv2;
varying vec4 inst_col;
void vertex() {
	uv2 = UV;
	inst_col = COLOR;
}
void fragment() {
	vec4 tex = texture(albedo_tex, uv2);
	if (tex.a < 0.45) discard;
	vec3 col = tex.rgb;
	if (inst_col.r > 0.98 && inst_col.g < 0.7) {
		float lum = dot(col, vec3(0.35, 0.55, 0.10));
		col = mix(vec3(0.85, 0.42, 0.55), vec3(1.0, 0.80, 0.86), clamp(lum * 1.6, 0.0, 1.0));
		if (col.g < 0.45 && tex.g < tex.r) col = tex.rgb;
	} else {
		col *= inst_col.rgb;
	}
	ALBEDO = col;
	ALPHA = 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ROUGHNESS = 0.9;
}
