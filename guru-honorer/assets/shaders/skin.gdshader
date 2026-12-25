shader_type spatial;
#define MUTU 2
#if MUTU == 0
render_mode ambient_light_disabled, specular_disabled;
#else
render_mode ambient_light_disabled;
#endif
#include "res://assets/shaders/cahaya.gdshaderinc"
uniform float amb = 1.0;
// Kulit: difus "wrap" kemerahan (hamburan bawah kulit murah) + spekular GGX. Aman untuk renderer mobile.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap;
uniform vec3 tone = vec3(1.0);
uniform float detail = 1.0;
void fragment() {
	ALBEDO = warna(texture(tex, UV)).rgb * tone;
	ALBEDO = mix(vec3(dot(ALBEDO, vec3(0.35, 0.5, 0.15))), ALBEDO, 0.80) * 1.06;
	float ao = COLOR.r;
	ALBEDO *= mix(vec3(0.80, 0.68, 0.63), vec3(1.0), smoothstep(0.25, 0.95, ao));
#if MUTU >= 2
	NORMAL_MAP = texture(nrm, UV * 5.0).rgb;
	NORMAL_MAP_DEPTH = 0.35 * detail;
#endif
	ROUGHNESS = 0.56;
	SPECULAR = 0.42;
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
#if SURYA == 1
	vec3 sy = ALBEDO * surya(nw, 0.2) * terbuka(amb);
#else
	vec3 sy = vec3(0.0);
#endif
	EMISSION = sy + ALBEDO * langit(nw) * amb * mix(0.55, 1.0, ao) + langit(nw) * amb * fr * 0.10;
	KELUAR
}
#if MUTU >= 1
void light() {
	float ndl = dot(NORMAL, LIGHT);
	vec3 w = vec3(0.26, 0.15, 0.10);
	vec3 d = clamp((vec3(ndl) + w) / (1.0 + w), 0.0, 1.0);
	DIFFUSE_LIGHT += d * d * (1.0 + w) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(VIEW + LIGHT);
	float ndh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float a = ROUGHNESS * ROUGHNESS;
	float a2 = a * a;
	float q = ndh * ndh * (a2 - 1.0) + 1.0;
	float f = 0.028 + 0.97 * pow(1.0 - clamp(dot(LIGHT, h), 0.0, 1.0), 5.0);
	SPECULAR_LIGHT += a2 / (PI * q * q) * f * 0.5 * clamp(ndl, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI * 1.6;
}
#endif
