shader_type canvas_item;
// Tukar lima warna kain menjadi lima warna lain. Bagian gambar yang lain tidak berubah.
// Di atasnya bercak tanah: mulai dari celana, lalu naik ke baju dan lengan.

uniform vec4 asal[5];
uniform vec4 jadi[5];
uniform float noda : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tanah : source_color = vec3(0.42, 0.24, 0.13);
varying vec2 badan;                                  // titik gambar dihitung dari kaki

void vertex() {
	badan = VERTEX;
}

float acak(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	for (int i = 0; i < 5; i++) {
		if (distance(c.rgb, asal[i].rgb) < 0.014) {
			c.rgb = jadi[i].rgb;
			break;
		}
	}
	if (noda > 0.0 && c.a > 0.5 && badan.y > -40.0) {
		vec2 p = floor(badan);
		float bawah = clamp(1.0 + badan.y / 40.0, 0.0, 1.0);          // 1 di kaki, 0 di leher
		float n = acak(floor(p / 3.0)) * 0.6 + acak(floor(p / 2.0) + 7.0) * 0.4;
		float ambang = 1.0 - noda * (0.24 + 0.44 * bawah);
		float terang = dot(c.rgb, vec3(0.3, 0.6, 0.1));
		if (n > ambang) c.rgb = mix(c.rgb, tanah * (0.45 + terang * 1.1), 0.72);
		else c.rgb = mix(c.rgb, tanah * (0.5 + terang), noda * 0.16);
	}
	COLOR = vec4(c.rgb, c.a);
}
