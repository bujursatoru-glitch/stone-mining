shader_type spatial;
#define MUTU 2
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;
#include "res://assets/shaders/cahaya.gdshaderinc"
uniform sampler2D awan : filter_linear_mipmap, repeat_enable;
uniform vec3 top; uniform vec3 hor; uniform vec3 sun_c; uniform vec3 sun_d = vec3(0.0, 1.0, 0.0);
uniform vec3 cl_a; uniform vec3 cl_b;
uniform float cover = 0.45; uniform float night = 0.0; uniform float energi = 1.0;
varying vec3 dir;
void vertex() { dir = VERTEX; }
float n(vec2 p) { return texture(awan, p).r; }
void fragment() {
	vec3 d = normalize(dir); float y = max(d.y, 0.0);
	vec3 c = mix(hor, top, pow(y, 0.5));
	float sd = max(dot(d, sun_d), 0.0);
	c += sun_c * (pow(sd, 6.0) * 0.10 + pow(sd, 60.0) * 0.30);
	float disc = smoothstep(0.99965, 0.99985, sd);
	if (night > 0.01) { vec2 g = floor(d.xz / (d.y + 0.35) * 170.0); float h = fract(sin(dot(g, vec2(12.98, 78.23))) * 43758.5); c += vec3(0.7, 0.8, 1.0) * step(0.9965, h) * night * smoothstep(0.03, 0.3, d.y) * fract(h * 1713.0) * 0.8; }
	vec2 p = d.xz / (d.y + 0.16) * 0.105 + vec2(TIME * 0.0009, TIME * 0.0004);
	float a = n(p) * 0.62 + n(p * 2.7 + 0.31) * 0.27 + n(p * 7.1) * 0.13;
	float k = smoothstep(1.0 - cover, 1.0 - cover + 0.34, a) * smoothstep(-0.01, 0.13, d.y);
#if MUTU >= 1
	float b = n(p + sun_d.xz * 0.012) * 0.62 + n(p * 2.7 + 0.31 + sun_d.xz * 0.02) * 0.27 + n(p * 7.1) * 0.13;
#else
	float b = a - 0.05;
#endif
	float lit = clamp(0.62 + (a - b) * 3.4 - (a - (1.0 - cover)) * 0.55, 0.0, 1.0);
	vec3 cc = mix(cl_b, cl_a, lit) + sun_c * pow(sd, 10.0) * 0.35 * (1.0 - k * 0.6);
	c = mix(c + sun_c * disc * 4.0, cc, k * 0.94);
	c = mix(c, hor, smoothstep(0.06, -0.04, d.y));
	ALBEDO = c * energi;
	KELUAR_POLOS
}
