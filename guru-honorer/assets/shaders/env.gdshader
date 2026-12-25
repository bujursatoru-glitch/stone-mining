shader_type spatial;
#define MUTU 2
#if MUTU == 0
render_mode ambient_light_disabled, specular_disabled;
#else
render_mode ambient_light_disabled;
#endif
#include "res://assets/shaders/cahaya.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D gi : filter_linear_mipmap, hint_default_white;
uniform sampler2D awan : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec4 base : source_color = vec4(1.0);
uniform float rough = 0.8;
uniform float metal = 0.0;
uniform float spec = 0.35;
uniform float nscale = 1.0;
uniform float gloss = 0.0;
uniform float gi_on = 0.0;
uniform float amb = 1.0;
uniform float lapuk = 0.0;   // seberapa kuat noda hujan, lumut, dan debu tanah pada permukaan ini
uniform float basah = 0.0;   // 1 = permukaan luar yang menggelap dan mengilap saat hujan (atap, lantai luar)
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec4 t = warna(texture(tex, UV));
	vec3 a = t.rgb * ke_linear(base.rgb) * pow(COLOR.rgb, vec3(1.45));
	float r = rough; float gl = gloss; float kilap = spec;
#if BAKE == 1
	float g = mix(1.0, texture(gi, UV2).r, gi_on);
#else
	float g = mix(1.0, 0.62, gi_on);
#endif
	float luar = smoothstep(0.40, 0.70, g * amb);   // ruang dalam tidak kena hujan
#if MUTU >= 2
	if (lapuk > 0.0 && luar > 0.01) {
		// air hujan meninggalkan garis turun, percikan tanah menempel di kaki dinding, lumut di sisi lembap
		vec2 q = abs(wn.y) > 0.6 ? wp.xz : vec2(dot(wp.xz, vec2(wn.z, -wn.x)), wp.y);
		float n = texture(awan, q * vec2(0.23, abs(wn.y) > 0.6 ? 0.23 : 0.035)).r; float n2 = texture(awan, q * 0.11 + 0.37).r;
		float garis = smoothstep(0.52, 0.80, n) * (abs(wn.y) > 0.6 ? 0.55 : 0.75);
		float kaki = (1.0 - smoothstep(0.0, 0.75, wp.y - 0.25 - n2 * 0.5)) * step(abs(wn.y), 0.6);
		a *= mix(vec3(1.0), vec3(0.66, 0.63, 0.55), clamp(garis * n2 * 1.5, 0.0, 1.0) * lapuk * luar);
		a = mix(a, a * vec3(0.74, 0.56, 0.40), kaki * 0.65 * lapuk * luar);
		a = mix(a, a * vec3(0.50, 0.60, 0.40), smoothstep(0.60, 0.85, n2) * smoothstep(0.35, 0.65, n) * 0.6 * lapuk * luar);
	}
#endif
	float bs = basah * luar * g_wet * smoothstep(0.35, 0.8, wn.y);
	a *= mix(1.0, 0.66, bs); r = mix(r, 0.16, bs); gl = mix(gl, 0.75, bs);
	ALBEDO = a;
#if MUTU >= 1
	NORMAL_MAP = texture(nrm, UV).rgb; NORMAL_MAP_DEPTH = nscale;
	ROUGHNESS = clamp(r + (t.g - 0.5) * 0.18, 0.05, 1.0); METALLIC = metal; SPECULAR = kilap;
#else
	ROUGHNESS = 1.0; METALLIC = 0.0;
#endif
#if MUTU >= 1
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
#else
	vec3 nw = wn;
#endif
	g = max(g, 0.24 * smoothstep(0.4, 1.0, -nw.y) * gi_on);   // pantulan cahaya dari lantai ke langit-langit
	float occ = g * amb;
	EMISSION = a * mix(langit(nw), (g_sky * 0.62 + g_gnd * 0.38) + g_gnd * max(-nw.y, 0.0) * 0.6, gi_on) * occ;
#if SURYA == 1
	EMISSION += a * surya(nw, 0.0) * mix(terbuka(amb), smoothstep(0.60, 0.82, g), gi_on);
#endif
#if PANTUL >= 1 && MUTU >= 1
	vec3 rw = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION += pantul(rw) * occ * gl * (0.05 + 0.75 * fr);
#endif
	KELUAR
}
