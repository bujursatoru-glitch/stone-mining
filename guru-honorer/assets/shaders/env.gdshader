shader_type spatial;
render_mode ambient_light_disabled;
#include "cahaya.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D gi : filter_linear_mipmap, hint_default_white;
uniform vec4 base : source_color = vec4(1.0);
uniform float rough = 0.8;
uniform float metal = 0.0;
uniform float spec = 0.35;
uniform float nscale = 1.0;
uniform float gloss = 0.0;
uniform float gi_on = 0.0;
instance uniform float amb = 1.0;
instance uniform vec4 warna : source_color = vec4(1.0);
void fragment() {
	vec4 t = texture(tex, UV);
	vec3 a = t.rgb * base.rgb * warna.rgb * pow(COLOR.rgb, vec3(1.45));
	ALBEDO = a;
	NORMAL_MAP = texture(nrm, UV).rgb; NORMAL_MAP_DEPTH = nscale;
	ROUGHNESS = clamp(rough + (t.g - 0.5) * 0.12, 0.05, 1.0); METALLIC = metal; SPECULAR = spec;
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float g = mix(1.0, texture(gi, UV2).r, gi_on);
	float occ = g * amb;
	vec3 li = mix(langit(nw), (g_sky * 0.62 + g_gnd * 0.38), gi_on) * occ;
	vec3 rw = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION = a * li + pantul(rw) * occ * gloss * (0.05 + 0.75 * fr);
}
