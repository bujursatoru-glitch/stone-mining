shader_type spatial;
#define MUTU 2
#if MUTU == 0
render_mode ambient_light_disabled, cull_disabled, depth_draw_opaque, specular_disabled;
#else
render_mode ambient_light_disabled, cull_disabled, depth_draw_opaque;
#endif
#include "res://assets/shaders/cahaya.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float sway = 1.0;
uniform float far_fade = 0.0;
uniform float amb = 1.0;
uniform float rona_titik = 0.0; // 1 = rona per pohon sudah tersimpan di warna titik (mesh gabungan)
varying float hue;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = clamp(VERTEX.y * 0.16, 0.0, 1.0) * sway;
	vec2 o = vec2(sin(TIME * 1.1 + w.x * 0.35 + w.z * 0.2) + 0.4 * sin(TIME * 3.1 + w.y * 1.7 + w.x), cos(TIME * 0.9 + w.z * 0.4)) * 0.075 * k;
	VERTEX += transpose(mat3(MODEL_MATRIX)) * vec3(o.x, 0.0, o.y) / max(length(MODEL_MATRIX[0].xyz), 0.01); // rotasi + skala seragam
	hue = fract(dot(floor(MODEL_MATRIX[3].xz * 3.0), vec2(0.618034, 0.754878)));
}
void fragment() {
	vec4 t = warna(texture(tex, UV));
	ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALBEDO = t.rgb * COLOR.rgb * mix(mix(vec3(0.86, 0.95, 0.80), vec3(1.12, 1.05, 0.92), hue), vec3(1.12), rona_titik);
	ROUGHNESS = 0.62; SPECULAR = 0.22;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	EMISSION = ALBEDO * mix(langit(nw), langit(vec3(0.0, 0.6, 0.0)), 0.5) * amb;
#if SURYA == 1
	EMISSION += ALBEDO * surya(nw, 0.4) * terbuka(amb);
#endif
	KELUAR
}
#if MUTU >= 1
void light() {
	float n = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += (clamp(n * 0.6 + 0.4, 0.0, 1.0) + clamp(-n, 0.0, 1.0) * vec3(0.30, 0.42, 0.10)) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += pow(clamp(dot(NORMAL, h), 0.0, 1.0), 24.0) * 0.10 * clamp(n, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
}
#endif
