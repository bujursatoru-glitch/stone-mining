shader_type spatial;
#define MUTU 2
render_mode ambient_light_disabled;
#include "res://assets/shaders/cahaya.gdshaderinc"
uniform sampler2D nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec2 arus = vec2(0.0, 0.05);
uniform sampler2D cermin : source_color, filter_linear, repeat_disable, hint_default_black;
uniform float cermin_on = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 a = texture(nrm, wp.xz * 0.16 + arus * TIME).rg * 2.0 - 1.0;
#if MUTU >= 1
	vec2 b = texture(nrm, wp.xz * vec2(0.055, 0.045) - arus.yx * TIME * 0.4 + 0.4).rg * 2.0 - 1.0;
#else
	vec2 b = a;
#endif
	vec3 nw = normalize(vec3((a.x + b.x) * 0.26, 1.0, (a.y + b.y) * 0.26));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ALBEDO = vec3(0.110, 0.082, 0.040); ROUGHNESS = 0.12; SPECULAR = 0.5;
	vec3 rw = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
	float fr = 0.03 + 0.62 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 pt = pantul(rw);
#if PANTUL >= 2
	vec2 cu = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + nw.xz * vec2(0.05, 0.10);
	pt = mix(pt, warna(texture(cermin, clamp(cu, vec2(0.002), vec2(0.998)))).rgb, cermin_on * 0.92);
#endif
	EMISSION = ALBEDO * langit(nw) * 1.4 + ALBEDO * surya(nw, 0.0) * float(SURYA) + pt * fr * vec3(0.86, 0.86, 0.76);
	KELUAR
}
