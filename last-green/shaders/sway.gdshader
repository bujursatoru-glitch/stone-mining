shader_type canvas_item;
// Dedaunan bergoyang: geser per piksel utuh, makin tinggi makin jauh, pangkal diam.
uniform float strength = 1.0;
varying vec4 tint;
varying float tall;
varying float phase;

void vertex() {
	tint = COLOR;
	tall = -VERTEX.y;
	vec2 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	phase = at.x * 0.045 + at.y * 0.02;
}

void fragment() {
	float k = smoothstep(6.0, 60.0, tall) * 1.3 + smoothstep(3.0, 14.0, tall) * 0.6;
	float w = sin(TIME * 1.25 + phase) + 0.5 * sin(TIME * 2.9 + phase * 2.3 + tall * 0.06);
	vec2 uv = UV + vec2(round(w * k * strength) * TEXTURE_PIXEL_SIZE.x, 0.0);
	// Jangan mengambil piksel milik gambar tetangga di atlas.
	// Gambar yang dicerminkan memberi lebar negatif (tepi kirinya tetap), jadi pakai nilai mutlaknya.
	float inside = step(REGION_RECT.x, uv.x) * step(uv.x, REGION_RECT.x + abs(REGION_RECT.z));
	COLOR = texture(TEXTURE, uv) * tint;
	COLOR.a *= inside;
}
