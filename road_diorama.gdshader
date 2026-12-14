shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

// F4Map clean medium-light grey streets with crisp thin white curb edges & dashed lanes.
varying vec3 w_pos;
varying vec4 v_col;

void vertex() {
	v_col = COLOR;
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Force world-up normal in view space so overlapping/reversed segments never shade dark
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 col = v_col.rgb;
	if (v_col.a < 0.5) {
		// Pedestrian / courtyard footpath stone (linear)
		col = vec3(0.62, 0.59, 0.53);
	} else {
		// Clean F4Map medium-light cool grey road (linear ~0.27 -> sRGB ~0.55)
		col = vec3(0.27, 0.29, 0.32);
		float edge_white = 1.0 - smoothstep(0.02, 0.08, min(UV.x, 1.0 - UV.x));
		col = mix(col, vec3(0.76, 0.76, 0.74), edge_white * 0.72);
		if (v_col.r > 0.30) {
			float center_line = 1.0 - smoothstep(0.015, 0.032, abs(UV.x - 0.5));
			float dash = step(0.45, fract(UV.y * 0.12));
			col = mix(col, vec3(0.84, 0.84, 0.82), center_line * dash * 0.90);
		}
	}
	ALBEDO = col;
	ROUGHNESS = 0.90;
}
