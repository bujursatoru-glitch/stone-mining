shader_type spatial;
render_mode ambient_light_disabled;
#include "cahaya.gdshaderinc"
uniform sampler2D nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec2 arus = vec2(0.0, 0.05);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 a = texture(nrm, wp.xz * 0.16 + arus * TIME).rg * 2.0 - 1.0; vec2 b = texture(nrm, wp.xz * vec2(0.055, 0.045) - arus.yx * TIME * 0.4 + 0.4).rg * 2.0 - 1.0;
	vec3 nw = normalize(vec3((a.x + b.x) * 0.26, 1.0, (a.y + b.y) * 0.26));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ALBEDO = vec3(0.110, 0.082, 0.040); ROUGHNESS = 0.12; SPECULAR = 0.5;
	vec3 rw = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
	float fr = 0.03 + 0.62 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = ALBEDO * langit(nw) * 1.4 + pantul(rw) * fr * vec3(0.86, 0.86, 0.76);
}
