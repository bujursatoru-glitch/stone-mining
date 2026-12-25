shader_type spatial;
#define MUTU 2
#if MUTU == 0
render_mode ambient_light_disabled, specular_disabled;
#else
render_mode ambient_light_disabled;
#endif
#include "res://assets/shaders/cahaya.gdshaderinc"
uniform sampler2D splat : filter_linear, repeat_disable;
uniform sampler2D t_g : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_l : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n_l : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D n_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D awan : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 s = texture(splat, UV);
	vec2 p = wp.xz;
	float m1 = texture(awan, p * 0.021).r;
#if MUTU >= 1
	float m2 = texture(awan, p * 0.13).r;
	vec3 g = warna(texture(t_g, p * 0.42)).rgb; vec3 g2 = warna(texture(t_g, p.yx * 0.071 + 0.3)).rgb; g = mix(g, g2, 0.45);
#else
	float m2 = 0.5;
	vec3 g = warna(texture(t_g, p * 0.30)).rgb;
#endif
	g = mix(vec3(dot(g, vec3(0.4, 0.45, 0.15))), g, 0.84) * mix(vec3(0.72, 0.80, 0.66), vec3(1.22, 1.12, 0.92), m1);
	vec3 l = warna(texture(t_l, p * 0.33)).rgb * mix(0.74, 1.08, m1); l = mix(vec3(dot(l, vec3(0.4, 0.45, 0.15))), l, 0.74);
	vec3 a = warna(texture(t_a, p * 0.30)).rgb * mix(0.86, 1.10, m2);
#if MUTU >= 1
	vec3 c = warna(texture(t_c, p * 0.33)).rgb * mix(0.88, 1.06, m1);
#else
	vec3 c = a * 1.45;
#endif
	float jag = (m2 - 0.5) * 0.55 + (g.g - 0.25) * 0.7;
	float wl = smoothstep(0.36, 0.60, s.g + jag * 0.55);
	float wa = smoothstep(0.44, 0.56, s.r + (m2 - 0.5) * 0.22);
	float wc = smoothstep(0.46, 0.54, s.b);
	vec3 col = mix(mix(mix(g, l, wl), a, wa), c, wc);
	if (wc > 0.01) { // garis lapangan voli/upacara
		vec2 q = abs(p - vec2(0.0, -12.0)); vec2 e = fwidth(p) * 0.75; vec2 w = max(vec2(0.035), e * 0.6); // garis tetap terbaca dari jauh
		vec3 vx = 1.0 - smoothstep(vec3(w.x), vec3(w.x + e.x), abs(q.xxx - vec3(9.0, 0.0, 3.0)));
		float ln = max(max(vx.x, vx.y), vx.z) * step(q.y, 4.5);
		ln = max(ln, (1.0 - smoothstep(w.y, w.y + e.y, abs(q.y - 4.5))) * step(q.x, 9.0));
		col = mix(col, vec3(0.80, 0.80, 0.74), ln * wc * smoothstep(0.3, 0.6, m2 + 0.25) * 0.85 * clamp(0.05 / w.x, 0.45, 1.0));
	}
#if MUTU >= 1
	vec3 nl = texture(n_l, p * 0.33).rgb * 2.0 - 1.0; vec3 na = texture(n_a, p * 0.30).rgb * 2.0 - 1.0;
	vec2 nn = mix(nl.xy * mix(0.5, 1.0, wl), na.xy * 0.8, max(wa, wc));
#else
	vec2 nn = vec2(0.0);
#endif
	float low = smoothstep(0.46, 0.28, m1 + (m2 - 0.5) * 0.42);
	float pud = clamp(g_wet * 1.5 - 0.35, 0.0, 1.0) * low * max(max(wl, wa), wc * 0.6);
	pud = smoothstep(0.12, 0.85, pud);
	vec3 nw0 = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 riak = vec2(0.0);
#if MUTU >= 2
	if (pud > 0.02) riak = (vec2(texture(awan, p * 1.9 + TIME * 0.11).r, texture(awan, p.yx * 1.7 - TIME * 0.13).r) - 0.5) * 0.10 * pud;
#endif
	vec3 nw = normalize(nw0 + vec3(nn.x, 0.0, nn.y) * 0.75 * (1.0 - pud) + vec3(riak.x, 0.0, riak.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	col *= mix(1.0, 0.62, g_wet) * mix(1.0, 0.55, pud);   // tanah basah menggelap, dasar genangan lebih gelap lagi
	ALBEDO = col;
	ROUGHNESS = mix(mix(0.95, 0.5, g_wet * max(wa, wc)), 0.06, pud); SPECULAR = mix(0.22, 0.5, pud);
	EMISSION = col * langit(nw) * s.a;
#if SURYA == 1
	EMISSION += col * surya(nw, 0.0) * smoothstep(0.35, 0.8, s.a);
#endif
#if PANTUL >= 1
	vec3 rw = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION += pantul(rw) * (pud * (0.06 + 0.52 * fr) + g_wet * max(wa, wc) * 0.14 * fr) * s.a;
#endif
	KELUAR
}
