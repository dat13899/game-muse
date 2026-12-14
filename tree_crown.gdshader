shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap, specular_disabled;

// Fast natural forest-green 3D tree crown optimized for thousands of instances on iGPU
varying vec3 loc_pos;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),
			mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	loc_pos = VERTEX;
	NORMAL = normalize(MODEL_NORMAL_MATRIX * normalize(VERTEX - vec3(0.0, 0.55, 0.0)));
}

void fragment() {
	float t = clamp(vnoise(loc_pos.xz * 7.5 + loc_pos.y * 6.0), 0.0, 1.0);
	float up = clamp(loc_pos.y * 0.7 + 0.3, 0.0, 1.0);

	vec3 deep_green = vec3(0.07, 0.18, 0.06);
	vec3 mid_green = vec3(0.15, 0.32, 0.10);
	vec3 sunlit_tip = vec3(0.30, 0.48, 0.16);

	vec3 col = mix(deep_green, mid_green, t);
	col = mix(col, sunlit_tip, up * t * 0.75);
	ALBEDO = col;
	ROUGHNESS = 0.88;
}
