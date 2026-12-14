shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;

// Fast F4Map lake/water shader without depth_tex copy overhead
uniform vec3 shallow_col : source_color = vec3(0.46, 0.82, 0.90);
uniform vec3 deep_col : source_color = vec3(0.28, 0.68, 0.82);

varying vec3 w_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec2 uv1 = w_pos.xz * 0.25 + vec2(0.0, TIME * 0.12);
	float ripple = vnoise(uv1 * 2.0);
	vec3 col = mix(deep_col, shallow_col, 0.32 + ripple * 0.28);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	col = mix(col, vec3(0.52, 0.68, 0.76), fresnel * 0.25);
	ALBEDO = col;
	ROUGHNESS = 0.22;
	SPECULAR = 0.45;
}
