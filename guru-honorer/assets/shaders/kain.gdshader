shader_type spatial;
#define MUTU 2
#if MUTU == 0
render_mode ambient_light_disabled, cull_disabled, specular_disabled;
#else
render_mode ambient_light_disabled, cull_disabled;
#endif
#include "res://assets/shaders/cahaya.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float amb = 1.0;
void fragment() {
	ALBEDO = warna(texture(tex, UV)).rgb * COLOR.rgb;
#if MUTU >= 1
	NORMAL_MAP = texture(nrm, UV).rgb; NORMAL_MAP_DEPTH = 0.8;
#endif
	ROUGHNESS = 0.88; SPECULAR = 0.25;
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
#if SURYA == 1
	vec3 sy = ALBEDO * surya(nw, 0.0) * terbuka(amb);
#else
	vec3 sy = vec3(0.0);
#endif
	EMISSION = sy + ALBEDO * langit(nw) * amb * COLOR.r + langit(nw) * amb * rim * 0.05;
	KELUAR
}
