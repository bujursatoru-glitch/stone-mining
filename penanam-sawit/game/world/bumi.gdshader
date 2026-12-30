shader_type canvas_item;
render_mode unshaded;
// Tanah lukis. Alpha pada gambar bukan tembus pandang melainkan kode permukaan:
// 255 tanah kering, 201..250 cekungan yang bisa tergenang, 100..190 air dari dalam ke dangkal.
uniform sampler2D derau : repeat_enable, filter_nearest;
uniform float basah = 0.0;       // 0 kering, 1 baru saja hujan deras
uniform float hujan = 0.0;       // rintik yang sedang jatuh
uniform float siang = 1.0;
uniform float gersang = 0.35;    // 0 rumput segar musim hujan, 1 rumput menguning musim kemarau
uniform float sungai = 0.5;      // muka air: 0 surut, 1 meluap
uniform vec3 pantul = vec3(0.56, 0.64, 0.66);   // warna langit yang dipantulkan air
uniform float senja = 0.0;       // 0..1 saat matahari terbit atau terbenam
uniform bool rinci = true;       // false di mutu hemat: riak, kilau, dan bercak rumput dilewati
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
		float d = (190.0 - a) / 90.0 + (sungai - 0.5) * 0.20;
		float surut = step(d, 0.0);                   // dasar sungai yang tersingkap saat kemarau
		d = clamp(d, 0.0, 1.0);
		float n1 = texture(derau, (p + vec2(3.0 * sin(jam * 0.4), -jam * 13.0)) / vec2(192.0, 128.0)).r;
		float n2 = rinci ? texture(derau, (p * vec2(1.0, 2.1) + vec2(-jam * 4.0, -jam * 7.0)) / vec2(110.0, 128.0)).r : n1 - 0.05;
		float k = d + (n1 - 0.5) * 0.34;
		vec3 w = mix(c.rgb * 0.82, vec3(0.42, 0.50, 0.33), smoothstep(0.02, 0.20, d));
		w = mix(w, vec3(0.30, 0.44, 0.34), step(0.30, k));
		w = mix(w, vec3(0.235, 0.375, 0.325), step(0.52, k));
		w = mix(w, vec3(0.185, 0.315, 0.305), step(0.76, k));
		float kilau = step(0.655, n2) * step(0.50, n1) * smoothstep(0.08, 0.3, d);
		w = mix(w, w * vec3(1.30, 0.96, 0.78) + pantul * 0.07, senja * smoothstep(0.05, 0.4, d));
		w += kilau * mix(vec3(0.10, 0.13, 0.10) * (0.35 + 0.65 * siang), pantul * 0.42, senja);
		w += step(0.735, n2) * step(0.56, n1) * smoothstep(0.1, 0.3, d) * mix(vec3(0.17, 0.18, 0.13) * siang, pantul * 0.34, senja);
		// riak di tepi
		float tepi = fract(d * 5.0 - jam * 0.32 + (n1 - 0.5) * 0.9);
		w += step(0.80, tepi) * (1.0 - smoothstep(0.10, 0.24, d)) * step(0.02, d) * vec3(0.17, 0.17, 0.12);
		w = mix(w, w * vec3(1.42, 1.06, 0.72) + vec3(0.03, 0.015, 0.0), smoothstep(0.55, 0.95, sungai) * 0.75);
		w = mix(w, c.rgb * vec3(0.92, 0.86, 0.76), surut);
		if (rinci) w += rintik(p, hujan) * vec3(0.24, 0.26, 0.24);
		COLOR = vec4(w, 1.0);
	} else {
		float gelap = basah * 0.17;
		vec3 g = c.rgb;
		float hijau = clamp((g.g - max(g.r, g.b)) * 8.0, 0.0, 1.0);
		float bercak = rinci ? texture(derau, p / 420.0).r : 0.5;    // menguning lebih dulu di sebagian tempat
		float kuning = smoothstep(0.35, 1.0, gersang + (bercak - 0.5) * 0.5);
		g = mix(g, vec3(g.g * 1.16, g.g * 0.98, g.b * 0.82), hijau * kuning * 0.85);
		g = mix(g, g * vec3(0.90, 1.03, 0.93), hijau * (1.0 - smoothstep(0.0, 0.35, gersang)));
		g *= 1.0 - gelap;
		g = mix(g, g * vec3(0.94, 0.98, 1.05), basah);
		if (rinci && basah > 0.25 && hijau < 0.2) {        // jalan yang masih basah memantulkan langit tipis-tipis
			float licin = texture(derau, (p * vec2(0.8, 3.0) + vec2(jam * 1.5, 0.0)) / 140.0).r;
			g = mix(g, mix(vec3(0.16, 0.19, 0.25), pantul, siang) * 0.9, step(0.60, licin) * basah * 0.13);
		}
		if (a < 252.0) {
			float isi = (a - 200.0) / 50.0;             // makin besar makin cepat tergenang
			float batas = 1.0 - basah * 0.98;
			if (isi > batas) {
				// air keruh: warna tanah yang menggelap di tepi, pantulan langit hanya berupa bilah tipis di tengah
				float lebih = isi - batas;
				float dalam = clamp(lebih * 3.2, 0.0, 1.0);
				float n = texture(derau, (p * vec2(0.9, 3.4) + vec2(jam * 4.0, 0.0)) / 128.0).r;
				float n2 = texture(derau, (p * vec2(1.0, 1.7) - vec2(jam * 2.0, 0.0)) / 150.0).r;
				vec3 langit = mix(vec3(0.16, 0.19, 0.25), pantul, max(siang, senja));
				vec3 keruh = mix(c.rgb * 0.62, vec3(0.30, 0.30, 0.26) * mix(0.55, 1.0, siang), 0.35 + 0.35 * dalam);
				g = mix(keruh, langit, 0.16 * dalam);
				g = mix(g, langit, step(0.585, n) * smoothstep(0.10, 0.45, dalam) * 0.42);
				g = mix(g, langit * 1.12, step(0.66, n) * step(0.5, n2) * smoothstep(0.2, 0.5, dalam) * 0.45);
				g *= 1.0 - 0.20 * (1.0 - step(0.035, lebih));
				if (rinci) g += rintik(p, hujan) * 0.22;
			} else if (isi > batas - 0.10) {
				g *= 0.88;
			}
		}
		COLOR = vec4(g, 1.0);
	}
}
