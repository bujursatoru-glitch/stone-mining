shader_type canvas_item;
render_mode unshaded;
// Tanah lukis. Alpha pada gambar bukan tembus pandang melainkan kode permukaan:
// 255 tanah kering, 201..250 cekungan yang bisa tergenang, 100..190 air dari dalam ke dangkal.
uniform sampler2D derau : repeat_enable, filter_nearest;
uniform float basah = 0.0;       // 0 kering, 1 baru saja hujan deras
uniform float hujan = 0.0;       // rintik yang sedang jatuh
uniform float siang = 1.0;
varying vec2 dunia;

float acak(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	dunia = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// Cincin rintik hujan: satu cincin per sel, waktu mulainya acak.
float rintik(vec2 p, float kuat) {
	vec2 sel = floor(p / 18.0);
	float r = acak(sel);
	float t = fract(TIME * 1.5 + r * 7.0);
	if (acak(sel + floor(TIME * 1.5 + r * 7.0)) > kuat) return 0.0;
	vec2 d = (p - (sel + 0.5 + (vec2(r, fract(r * 9.7)) - 0.5) * 0.5) * 18.0) * vec2(1.0, 1.7);
	return step(abs(length(d) - t * 7.0), 0.6) * (1.0 - t);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float a = floor(c.a * 255.0 + 0.5);
	vec2 p = floor(dunia);
	float jam = floor(TIME * 9.0) / 9.0;
	if (a < 195.0) {
		// sungai Kalimantan: keruh kehijauan, makin dalam makin gelap
		float d = clamp((190.0 - a) / 90.0, 0.0, 1.0);
		float n1 = texture(derau, (p + vec2(3.0 * sin(jam * 0.4), -jam * 13.0)) / vec2(192.0, 128.0)).r;
		float n2 = texture(derau, (p * vec2(1.0, 2.1) + vec2(-jam * 4.0, -jam * 7.0)) / vec2(110.0, 128.0)).r;
		float k = d + (n1 - 0.5) * 0.34;
		vec3 w = mix(c.rgb * 0.82, vec3(0.42, 0.50, 0.33), smoothstep(0.02, 0.20, d));
		w = mix(w, vec3(0.30, 0.44, 0.34), step(0.30, k));
		w = mix(w, vec3(0.235, 0.375, 0.325), step(0.52, k));
		w = mix(w, vec3(0.185, 0.315, 0.305), step(0.76, k));
		float kilau = step(0.655, n2) * step(0.50, n1) * smoothstep(0.08, 0.3, d);
		w += kilau * vec3(0.10, 0.13, 0.10) * (0.35 + 0.65 * siang);
		w += step(0.735, n2) * step(0.56, n1) * smoothstep(0.1, 0.3, d) * vec3(0.17, 0.18, 0.13) * siang;
		// riak di tepi
		float tepi = fract(d * 5.0 - jam * 0.32 + (n1 - 0.5) * 0.9);
		w += step(0.80, tepi) * (1.0 - smoothstep(0.10, 0.24, d)) * step(0.02, d) * vec3(0.17, 0.17, 0.12);
		w += rintik(p, hujan) * vec3(0.24, 0.26, 0.24);
		COLOR = vec4(w, 1.0);
	} else {
		float gelap = basah * 0.17;
		vec3 g = c.rgb * (1.0 - gelap);
		g = mix(g, g * vec3(0.94, 0.98, 1.05), basah);
		if (a < 252.0) {
			float isi = (a - 200.0) / 50.0;             // makin besar makin cepat tergenang
			float batas = 1.0 - basah * 0.98;
			if (isi > batas) {
				float dalam = clamp((isi - batas) * 3.0, 0.0, 1.0);
				float n = texture(derau, (p * vec2(1.0, 1.6) + vec2(jam * 3.0, 0.0)) / 128.0).r;
				vec3 langit = mix(vec3(0.30, 0.34, 0.38), vec3(0.62, 0.72, 0.76), siang);
				g = mix(c.rgb * 0.60, langit, 0.30 + 0.28 * dalam);
				g += step(0.62, n) * 0.07 * siang;
				g += rintik(p, hujan) * 0.26;
			} else if (isi > batas - 0.10) {
				g *= 0.86;
			}
		}
		COLOR = vec4(g, 1.0);
	}
}
