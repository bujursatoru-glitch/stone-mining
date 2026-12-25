shader_type spatial;
#define MUTU 2
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform float kuat = 0.42;
uniform float kotak = 0.0; // 0 bulat untuk tokoh, 1 persegi lembut untuk perabot
void fragment() {
	vec2 q = abs(UV - 0.5) * 2.0;
	float r = mix(length(q), 1.0 - (1.0 - smoothstep(0.45, 1.0, q.x)) * (1.0 - smoothstep(0.45, 1.0, q.y)), kotak);
	ALBEDO = vec3(0.0); ALPHA = kuat * pow(clamp(1.0 - r, 0.0, 1.0), 1.6);
}
