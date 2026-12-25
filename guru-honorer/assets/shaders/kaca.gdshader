shader_type spatial;
#define MUTU 2
render_mode ambient_light_disabled, blend_mix, depth_draw_never, shadows_disabled;
#include "res://assets/shaders/cahaya.gdshaderinc"
void fragment() {
	ALBEDO = vec3(0.03, 0.05, 0.05); ROUGHNESS = 0.1; SPECULAR = 0.5;
	vec3 rw = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = pantul(rw) * (0.10 + 0.6 * fr);
	ALPHA = 0.20 + 0.5 * fr;
	KELUAR
}
