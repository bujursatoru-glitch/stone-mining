shader_type canvas_item;
// Wujud ABYSS hampir hitam; garis cahaya merah setipis satu piksel membuatnya tetap terbaca di lantai gelap.
uniform vec4 rim : source_color = vec4(0.93, 0.16, 0.20, 1.0);
uniform float glow : hint_range(0.0, 1.0) = 0.8;

// Di fragment(), COLOR sudah berisi warna gambar; warna modulate saja diambil dari vertex() supaya gambar tidak dikali dua kali.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 p = TEXTURE_PIXEL_SIZE;
	float near = max(max(texture(TEXTURE, UV + vec2(p.x, 0.0)).a, texture(TEXTURE, UV - vec2(p.x, 0.0)).a),
			max(texture(TEXTURE, UV + vec2(0.0, p.y)).a, texture(TEXTURE, UV - vec2(0.0, p.y)).a));
	c.rgb = c.rgb * 1.1 + vec3(0.02, 0.01, 0.025) * step(0.5, c.a);
	float edge = step(0.5, near) * (1.0 - step(0.5, c.a));
	COLOR = mix(c, vec4(rim.rgb, glow), edge) * tint;
}
