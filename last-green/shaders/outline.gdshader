shader_type canvas_item;
// Garis terang di sekeliling benda yang bisa dipakai.
uniform vec4 line : source_color = vec4(1.0, 0.93, 0.66, 1.0);

// Lihat robot.gdshader: COLOR di fragment() sudah berisi warna gambar.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.a < 0.5) {
		vec2 p = TEXTURE_PIXEL_SIZE;
		float n = max(max(texture(TEXTURE, UV + vec2(p.x, 0.0)).a, texture(TEXTURE, UV - vec2(p.x, 0.0)).a), max(texture(TEXTURE, UV + vec2(0.0, p.y)).a, texture(TEXTURE, UV - vec2(0.0, p.y)).a));
		if (n > 0.9) { c = line * (0.75 + 0.25 * sin(TIME * 6.0)); c.a = 1.0; }
	} else {
		c.rgb *= 1.08;
	}
	COLOR = c * tint;
}
