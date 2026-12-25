shader_type spatial;
#define MUTU 2
render_mode ambient_light_disabled, shadows_disabled, cull_disabled;
#include "res://assets/shaders/cahaya.gdshaderinc"
uniform sampler2D awan : filter_linear_mipmap, repeat_enable;
void fragment() {
	float n = texture(awan, UV * 2.6).r; float n2 = texture(awan, UV * 0.55).r;
	ALBEDO = mix(vec3(0.030, 0.062, 0.026), vec3(0.105, 0.150, 0.052), smoothstep(0.25, 0.8, n)) * mix(0.75, 1.2, n2);
	ROUGHNESS = 1.0; SPECULAR = 0.0;
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz + vec3(n - 0.5, 0.0, n2 - 0.5) * 1.4);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	EMISSION = ALBEDO * langit(nw);
#if SURYA == 1
	EMISSION += ALBEDO * surya(nw, 0.0);
#endif
	KELUAR
}
