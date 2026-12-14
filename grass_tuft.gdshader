shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_lambert_wrap, specular_disabled;

// Soft painted grass tuft: root in olive shade, tip pale warm,
// gentle wind sway, alpha-scissor with soft threshold.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform float sway = 0.035;
varying vec4 vcolor;

void vertex() {
	vcolor = COLOR;
	float h = 1.0 - UV.y;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ph = wp.x * 0.55 + wp.z * 0.8;
	VERTEX.x += sin(TIME * 1.4 + ph) * sway * h * h;
	VERTEX.z += cos(TIME * 1.1 + ph * 1.3) * sway * 0.6 * h * h;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	if (tex.a < 0.28) discard;
	float h = 1.0 - UV.y;
	vec3 root = vec3(0.72, 0.80, 0.52);
	vec3 tip = vec3(1.45, 1.38, 0.92);
	vec3 grad = mix(root, tip, pow(h, 1.35));
	ALBEDO = tex.rgb * vcolor.rgb * grad;
	ALPHA = tex.a;
	ROUGHNESS = 1.0;
}
