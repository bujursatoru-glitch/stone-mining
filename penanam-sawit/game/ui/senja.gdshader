shader_type canvas_item;
render_mode unshaded;
// Pemandangan matahari terbenam di tepi sungai, digambar dengan titik besar supaya sama kasarnya dengan dunia.
uniform float t : hint_range(0.0, 1.0) = 0.0;       // 0 matahari masih tinggi, 1 sudah tenggelam
uniform vec2 kotak = vec2(320.0, 180.0);            // banyaknya titik pada layar
uniform float detik = 0.0;
uniform sampler2D derau : repeat_enable, filter_linear;

vec3 langit(float y, vec2 p) {
	vec3 atas = mix(vec3(0.42, 0.60, 0.78), mix(vec3(0.36, 0.30, 0.58), vec3(0.13, 0.13, 0.33), smoothstep(0.55, 1.0, t)), smoothstep(0.05, 0.7, t));
	vec3 tengah = mix(vec3(0.98, 0.80, 0.52), mix(vec3(0.93, 0.48, 0.42), vec3(0.46, 0.27, 0.50), smoothstep(0.6, 1.0, t)), smoothstep(0.1, 0.75, t));
	vec3 bawah = mix(vec3(1.0, 0.93, 0.70), mix(vec3(1.0, 0.62, 0.28), vec3(0.86, 0.38, 0.40), smoothstep(0.6, 1.0, t)), smoothstep(0.0, 0.6, t));
	float papan = mod(p.x + p.y, 2.0) * 0.5 - 0.25;           // susunan catur membuat peralihan warna tampak dilukis
	float g = clamp(floor(y * 14.0 + papan + 0.5) / 14.0, 0.0, 1.0);
	return g < 0.55 ? mix(atas, tengah, g / 0.55) : mix(tengah, bawah, (g - 0.55) / 0.45);
}

float bukit(float x, float a, float b, float s) {
	return sin(x * a + s) * 0.5 + sin(x * b + s * 2.3) * 0.3 + sin(x * (a + b) * 1.7 + s) * 0.12;
}

void fragment() {
	vec2 p = floor(UV * kotak);
	vec2 q = p / kotak;
	float rasio = kotak.x / kotak.y;
	float ufuk = 0.60;
	vec2 sm = vec2(0.64, mix(0.26, 0.675, smoothstep(0.0, 0.92, t)));
	bool air = q.y > ufuk;
	float ym = air ? ufuk - (q.y - ufuk) * 0.92 : q.y;
	float goyang = 0.0;
	if (air) {
		float n = texture(derau, vec2(q.x * 0.7, q.y * 5.0 - detik * 0.05)).r - 0.5;
		goyang = n * 0.05 * (0.4 + (q.y - ufuk) * 4.0);
	}
	vec2 s = vec2(q.x + goyang, ym);
	vec3 c = langit(s.y / ufuk, p);
	// matahari dan pendarnya
	vec2 d = (s - sm) * vec2(rasio, 1.0);
	float r = length(d);
	vec3 api = mix(vec3(1.0, 0.97, 0.78), vec3(1.0, 0.42, 0.25), smoothstep(0.1, 0.85, t));
	c += api * 0.42 * exp(-r * 5.0) * (1.0 - smoothstep(0.88, 1.0, t) * 0.7);
	// awan berlapis, terang dari bawah
	float w = texture(derau, vec2(s.x * 0.8 + detik * 0.004, s.y * 3.2)).r;
	float w2 = texture(derau, vec2(s.x * 1.7 - detik * 0.006, s.y * 6.0 + 0.4)).r;
	float awan = step(0.60, w * 0.7 + w2 * 0.3) * smoothstep(0.02, 0.16, s.y) * (1.0 - smoothstep(0.44, 0.58, s.y));
	c = mix(c, mix(vec3(1.0, 0.86, 0.70), mix(vec3(0.98, 0.50, 0.44), vec3(0.42, 0.26, 0.46), smoothstep(0.6, 1.0, t)), smoothstep(0.1, 0.6, t)), awan * 0.62);
	if (r < 0.078) c = mix(api, vec3(1.0, 0.96, 0.80), 0.62 - 0.35 * t);
	// dua lapis bukit
	float h1 = ufuk - 0.075 - bukit(s.x, 6.0, 13.0, 1.4) * 0.035;
	float h2 = ufuk - 0.030 - bukit(s.x, 11.0, 23.0, 4.1) * 0.022;
	vec3 jauh = mix(vec3(0.50, 0.56, 0.62), vec3(0.34, 0.22, 0.40), smoothstep(0.1, 0.9, t));
	vec3 dekat = mix(vec3(0.24, 0.34, 0.33), vec3(0.17, 0.12, 0.25), smoothstep(0.1, 0.9, t));
	if (s.y > h1) c = jauh;
	if (s.y > h2) c = dekat;
	if (air) {
		c = mix(c, vec3(0.16, 0.20, 0.30), 0.20 + 0.25 * t);
		float kolom = exp(-abs(q.x + goyang - sm.x) * 9.0) * (1.0 - smoothstep(0.90, 1.0, t));
		float kilau = step(0.56, texture(derau, vec2(q.x * 1.6 + detik * 0.01, q.y * 11.0 - detik * 0.07)).r);
		c += api * kilau * kolom * 0.55;
		if (q.y < ufuk + 0.008) c = mix(c, api, 0.35);
	}
	COLOR = vec4(c, 1.0);
}
