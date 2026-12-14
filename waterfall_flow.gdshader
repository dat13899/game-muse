shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_lambert_wrap, specular_schlick_ggx;

// Flowing waterfall sheet: two scrolling streak layers + fine foam
// grain near the foot, soft alpha at side edges, blue-grey white.
uniform sampler2D fall_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float speed = 0.55;
uniform float opacity = 0.96;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * speed;
	vec4 a = texture(fall_tex, vec2(uv.x, uv.y + t));
	vec4 b = texture(fall_tex, vec2(uv.x * 1.7 + 0.37, uv.y * 1.35 + t * 1.45));
	vec3 col = mix(a.rgb, b.rgb, 0.38);
	col = clamp((col - 0.72) * 1.55 + 0.78, 0.0, 1.05) * vec3(0.94, 1.0, 1.06);
	// fine churn grain growing toward the foot (uv.y -> 0 at bottom)
	float foot = smoothstep(0.45, 0.0, uv.y);
	float grain = vnoise(vec2(uv.x * 90.0, uv.y * 60.0 + TIME * 2.2));
	float grain2 = vnoise(vec2(uv.x * 220.0, uv.y * 150.0 + TIME * 3.4));
	float foam = smoothstep(0.52, 0.85, grain * 0.65 + grain2 * 0.45) * foot;
	col = mix(col, vec3(0.985, 0.995, 1.0), foam * 0.55);
	// soft side edges + gentle top fade
	float edge = smoothstep(0.0, 0.10, uv.x) * smoothstep(1.0, 0.90, uv.x);
	float topfade = mix(0.75, 1.0, smoothstep(1.0, 0.82, uv.y));
	ALBEDO = col;
	ALPHA = opacity * edge * topfade * max(a.a, 0.85);
	ROUGHNESS = 0.32;
	SPECULAR = 0.35;
	EMISSION = col * 0.10;
}
