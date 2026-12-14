shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

// F4Map clean architectural massing shader:
// - Ordinary buildings render as crisp matte white/ivory architectural masses (no noisy waffle grids)
//   with subtle floor lines and soft ground-contact AO so shadows & landmarks pop cleanly
// - Historic landmarks (COLOR.a < 0.5) show stone plinth, wood pillars, and terracotta tile ribs
varying vec3 w_pos;
varying vec3 w_norm;
varying vec4 v_col;

void vertex() {
	v_col = COLOR;
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_norm = normalize((MODEL_NORMAL_MATRIX * NORMAL));
}

void fragment() {
	vec3 col = v_col.rgb;
	float is_wall = 1.0 - smoothstep(0.30, 0.55, abs(w_norm.y));
	float is_historic = 1.0 - step(0.5, v_col.a);

	if (is_wall > 0.5) {
		float u_coord = (abs(w_norm.x) > abs(w_norm.z)) ? w_pos.z : w_pos.x;
		float fy = fract(w_pos.y / 3.2);

		if (is_historic > 0.5) {
			if (w_pos.y < 0.60) {
				col = vec3(0.62, 0.60, 0.56);
			} else {
				float col_fx = fract(u_coord / 2.8);
				if (col_fx < 0.10 || col_fx > 0.90) {
					col = vec3(0.46, 0.18, 0.14);
				}
				float eave = smoothstep(0.86, 0.96, fy);
				col = mix(col, vec3(0.42, 0.16, 0.12), eave * 0.55);
			}
		} else {
			// Very subtle architectural floor seam + clean matte finish
			float floor_line = 1.0 - smoothstep(0.0, 0.07, fy);
			col *= mix(1.0, 0.93, floor_line);
		}
		// Soft ground-contact AO
		col *= mix(0.80, 1.01, smoothstep(0.0, 2.2, w_pos.y));
	} else {
		// Clean roof shading (subtle tile ribs only on sloped/colored roofs)
		if (is_historic > 0.5) {
			float tile = sin((w_pos.x * 0.7 + w_pos.z * 0.7) * 5.0) * 0.5 + 0.5;
			col *= mix(0.90, 1.06, tile);
		}
	}

	ALBEDO = col;
	ROUGHNESS = 0.92;
}

void light() {
	// Crisp F4Map architectural shading: bright sunlit ivory faces, clean cool shadow faces
	float ndl = max(0.0, dot(NORMAL, LIGHT));
	float wrap = ndl * 0.92 + 0.08;
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * wrap * 0.36;
}
