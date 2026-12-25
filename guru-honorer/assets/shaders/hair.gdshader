shader_type spatial;
#define MUTU 2
// Rambut: kartu helai, kilau anisotropik dua lobus (Kajiya-Kay) searah helai.
#if MUTU == 0
render_mode ambient_light_disabled, cull_disabled, depth_draw_opaque, specular_disabled;
#else
render_mode ambient_light_disabled, cull_disabled, depth_draw_opaque;
#endif
#include "res://assets/shaders/cahaya.gdshaderinc"
uniform float amb = 1.0;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 color : source_color = vec3(0.10, 0.08, 0.075);
varying vec3 tan_v;
void fragment() {
	vec4 t = warna(texture(tex, UV));
	ALBEDO = ke_linear(color) * (0.30 + 1.05 * t.r) * COLOR.r;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.38;
	tan_v = BINORMAL;
	ROUGHNESS = 0.6;
	SPECULAR = 0.25;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	EMISSION = (ALBEDO + vec3(0.012) * t.r) * langit(nw) * amb * COLOR.r;
#if SURYA == 1
	EMISSION += ALBEDO * surya(nw, 0.3) * terbuka(amb);
#endif
	KELUAR
}
#if MUTU >= 1
void light() {
	float ndl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += clamp(ndl * 0.7 + 0.3, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
#if MUTU >= 2
	vec3 h = normalize(VIEW + LIGHT);
	vec3 t = normalize(tan_v + vec3(0.0001));
	float s1 = dot(normalize(t + NORMAL * 0.12), h);
	float s2 = dot(normalize(t - NORMAL * 0.18), h);
	float k = pow(max(1.0 - s1 * s1, 0.0), 60.0) * 0.045 + pow(max(1.0 - s2 * s2, 0.0), 18.0) * 0.022;
	SPECULAR_LIGHT += k * smoothstep(-0.2, 0.6, ndl) * ATTENUATION * LIGHT_COLOR / PI;
#endif
}
#endif
