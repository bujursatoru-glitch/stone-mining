shader_type canvas_item;
// Tukar lima warna kain menjadi lima warna lain. Bagian gambar yang lain tidak berubah.

uniform vec4 asal[5];
uniform vec4 jadi[5];

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	for (int i = 0; i < 5; i++) {
		if (distance(c.rgb, asal[i].rgb) < 0.014) {
			c.rgb = jadi[i].rgb;
			break;
		}
	}
	COLOR = vec4(c.rgb, c.a);
}
