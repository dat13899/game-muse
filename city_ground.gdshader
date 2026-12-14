shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

// F4Map clean ground shader:
// 0 = pale cream city ground, 1 = fresh sage-olive park lawn (with subtle mowing bands),
// 2 = pale sandstone historic courtyard, 3 = stadium football pitch, 4 = terracotta running track
uniform float mode_val = 0.0;

varying vec3 w_pos;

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
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 col = vec3(0.66, 0.63, 0.56);
	if (mode_val < 0.5) {
		// Clean F4Map pale warm cream ground (slightly warmer than white buildings so buildings pop)
		float n = vnoise(w_pos.xz * 0.04);
		col = mix(vec3(0.64, 0.61, 0.54), vec3(0.69, 0.66, 0.59), n);
	} else if (mode_val < 1.5) {
		// Fresh sage-olive park & Ba Dinh square lawn with gentle mowing stripes
		float n = vnoise(w_pos.xz * 0.09);
		float stripe = step(0.5, fract(w_pos.x * 0.12)) * 0.025;
		col = mix(vec3(0.24, 0.42, 0.12), vec3(0.32, 0.50, 0.16), n) + stripe;
	} else if (mode_val < 2.5) {
		// Clean pale warm sandstone courtyard inside Van Mieu
		float n = vnoise(w_pos.xz * 0.18);
		col = mix(vec3(0.66, 0.63, 0.56), vec3(0.72, 0.69, 0.62), n);
	} else if (mode_val < 3.5) {
		// Stadium football turf with subtle mowing stripes
		float stripe = step(0.5, fract(w_pos.z * 0.18));
		col = mix(vec3(0.18, 0.40, 0.10), vec3(0.24, 0.48, 0.14), stripe);
	} else {
		// Terracotta running track
		col = vec3(0.56, 0.22, 0.14);
	}
	ALBEDO = col;
	ROUGHNESS = 0.95;
}
