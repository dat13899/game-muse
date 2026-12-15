shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap, specular_disabled;

// Fast natural forest-green 3D tree crown optimized for thousands of instances on iGPU
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap;
varying vec3 loc_pos;
varying vec4 inst_col;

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
	vec3 origin = vec3(MODEL_MATRIX[3][0], MODEL_MATRIX[3][1], MODEL_MATRIX[3][2]);
	float sway = sin(TIME * 1.6 + origin.x * 0.35 + origin.z * 0.27) * 0.035 * clamp(VERTEX.y, 0.0, 1.2);
	VERTEX.x += sway;
	VERTEX.z += sway * 0.6;
	inst_col = COLOR;
	NORMAL = normalize(MODEL_NORMAL_MATRIX * normalize(VERTEX - vec3(0.0, 0.55, 0.0)));
}

void fragment() {
	float t = clamp(vnoise(loc_pos.xz * 7.5 + loc_pos.y * 6.0), 0.0, 1.0);
	float up = clamp(loc_pos.y * 0.7 + 0.3, 0.0, 1.0);

	vec3 deep_green = vec3(0.05, 0.22, 0.07);
	vec3 mid_green = vec3(0.11, 0.38, 0.12);
	vec3 sunlit_tip = vec3(0.34, 0.58, 0.18);

	vec3 col = mix(deep_green, mid_green, t);
	col = mix(col, sunlit_tip, up * t * 0.8);
	float leaf = vnoise(loc_pos.xz * 22.0 + loc_pos.y * 18.0);
	vec3 leaf_col = texture(leaf_tex, loc_pos.xz * 0.55 + loc_pos.yy * 0.35 + vec2(0.5)).rgb;
	col = mix(col, leaf_col * 1.15, 0.55);
	col *= 0.82 + leaf * 0.38;
	if (inst_col.r > 0.98 && inst_col.g < 0.7) {
		col = mix(vec3(0.92, 0.52, 0.62), vec3(1.0, 0.78, 0.84), t * up + leaf * 0.25);
	} else {
		col *= inst_col.rgb;
	}
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	col += vec3(0.35, 0.55, 0.18) * fres * 0.35;
	ALBEDO = col;
	ROUGHNESS = 0.88;
}
