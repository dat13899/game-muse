shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Anime / Stylized Cel-Shader with live cloth flutter + GPU arm-capsule collision push-out
uniform vec3 base_color : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 shadow_tint : source_color = vec3(0.70, 0.58, 0.66);
uniform float rim_strength = 0.45;
uniform float hair_spec = 0.0;
uniform float cloth_wind = 0.0;
uniform float arm_push_r = 0.0;
uniform vec3 u_sh_l = vec3(0.165, 1.31, 0.0);
uniform vec3 u_el_l = vec3(0.205, 1.08, 0.0);
uniform vec3 u_wr_l = vec3(0.225, 0.85, 0.03);
uniform vec3 u_sh_r = vec3(-0.165, 1.31, 0.0);
uniform vec3 u_el_r = vec3(-0.205, 1.08, 0.0);
uniform vec3 u_wr_r = vec3(-0.225, 0.85, 0.03);
uniform vec3 u_chest_c = vec3(0.0, 1.20, 0.0);
uniform bool is_unlit_face = false;
uniform bool use_tex = false;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;

vec3 push_arm_cap(vec3 p, vec3 a, vec3 b, float r, float w) {
	vec3 ab = b - a;
	float l2 = dot(ab, ab);
	float t = (l2 > 1e-5) ? clamp(dot(p - a, ab) / l2, 0.0, 1.0) : 0.0;
	vec3 c = a + ab * t;
	vec3 d = p - c;
	float dist = length(d);
	if (dist < r) {
		// Smooth C0-continuous outward clamp (zero jump at dist==r, no inverted triangles)
		vec3 out_body = normalize(vec3(p.x - u_chest_c.x, (p.y - u_chest_c.y) * 0.25, p.z - u_chest_c.z) + vec3(0.0, 0.0, -0.001));
		float proj = dot(d, out_body);
		float edge_s = smoothstep(r, 0.68 * r, dist);
		vec3 safe_d = d + out_body * (max(0.0, 0.55 * r - proj) * edge_s);
		float sl = length(safe_d);
		vec3 dir = (sl > 1e-4) ? (safe_d / sl) : out_body;
		return mix(p, c + dir * r, w);
	}
	return p;
}

void vertex() {
	if (cloth_wind > 0.001) {
		float hem = smoothstep(0.20, 1.0, UV.y);
		float spd = mix(2.6, 11.5, clamp(cloth_wind, 0.0, 1.0));
		float w1 = sin(TIME * spd - UV.y * 8.5 + UV.x * 12.56);
		float w2 = cos(TIME * (spd * 1.45) - UV.y * 13.0 - UV.x * 18.84) * 0.45;
		float amp = mix(0.007, 0.024, clamp(cloth_wind, 0.0, 1.0)) * hem * hem;
		vec3 rad = normalize(vec3(VERTEX.x, 0.0, VERTEX.z + 0.02) + vec3(0.0, 0.0, -0.001));
		VERTEX += rad * ((w1 + w2) * amp);
		VERTEX.y += (w1 * 0.30 + 0.20) * amp;
	}
	if (arm_push_r > 0.001) {
		float mask = smoothstep(0.18, 0.26, UV.y);
		if (mask > 0.001) {
			vec3 p = VERTEX;
			p = push_arm_cap(p, u_sh_l, u_el_l, arm_push_r, mask);
			p = push_arm_cap(p, u_el_l, u_wr_l, arm_push_r * 0.96, mask);
			p = push_arm_cap(p, u_sh_r, u_el_r, arm_push_r, mask);
			p = push_arm_cap(p, u_el_r, u_wr_r, arm_push_r * 0.96, mask);
			VERTEX = p;
		}
	}
}

void fragment() {
	vec4 tex = use_tex ? texture(albedo_tex, UV) : vec4(1.0);
	if (tex.a < 0.35) {
		discard;
	}
	vec3 alb = tex.rgb * base_color;
	float lum = dot(alb, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(vec3(lum), alb, 1.18);
	ROUGHNESS = 0.85;
	SPECULAR = 0.12;
}

void light() {
	if (is_unlit_face) {
		float ndl = dot(NORMAL, LIGHT);
		float soft = mix(0.84, 1.04, smoothstep(-0.35, 0.35, ndl));
		DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * soft * 0.33;
	} else {
		float ndl = dot(NORMAL, LIGHT);
		float cel = smoothstep(-0.08, 0.06, ndl) * 0.72 + smoothstep(0.35, 0.55, ndl) * 0.38;
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2) * smoothstep(-0.15, 0.45, ndl);
		vec3 tone = mix(shadow_tint, vec3(1.04), cel);
		float sh = mix(0.45, 1.0, ATTENUATION);
		vec3 lit = ALBEDO * LIGHT_COLOR * mix(shadow_tint, tone, sh) * 0.36;
		if (hair_spec > 0.01) {
			vec3 half_v = normalize(LIGHT + VIEW);
			float aniso = pow(max(0.0, 1.0 - abs(dot(NORMAL, half_v) - 0.15)), 16.0);
			lit += vec3(1.0, 0.98, 0.94) * aniso * hair_spec * cel * 0.22;
		}
		DIFFUSE_LIGHT += lit + ALBEDO * rim * rim_strength * LIGHT_COLOR * sh;
	}
}
