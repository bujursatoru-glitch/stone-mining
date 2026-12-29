shader_type canvas_item;
// Mata robot digambar dengan ramp sian; shader ini mewarnainya menurut keadaan: sian patroli, kuning curiga, merah mengejar.
uniform vec4 eye : source_color = vec4(0.21, 0.77, 0.79, 1.0);
uniform float swap : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float off : hint_range(0.0, 1.0) = 0.0;

// Garis cahaya untuk makhluk yang nyaris hitam; tidak dihitung bila alfanya nol.
uniform vec4 rim : source_color = vec4(0.0);

const vec3 R0 = vec3(28.0, 127.0, 143.0) / 255.0;
const vec3 R1 = vec3(54.0, 197.0, 201.0) / 255.0;
const vec3 R2 = vec3(134.0, 245.0, 228.0) / 255.0;
const vec3 R3 = vec3(220.0, 255.0, 246.0) / 255.0;

// Di fragment(), COLOR sudah berisi warna gambar; warna modulate saja diambil dari vertex() supaya gambar tidak dikali dua kali.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float k = -1.0;
	if (distance(c.rgb, R0) < 0.02) { k = 0.45; }
	else if (distance(c.rgb, R1) < 0.02) { k = 1.0; }
	else if (distance(c.rgb, R2) < 0.02) { k = 1.5; }
	else if (distance(c.rgb, R3) < 0.02) { k = 2.0; }
	if (k > 0.0) {
		vec3 e = k <= 1.0 ? eye.rgb * k : mix(eye.rgb, vec3(1.0, 0.97, 0.9), k - 1.0);
		c.rgb = mix(c.rgb, e, swap);
		c.rgb = mix(c.rgb, vec3(0.12, 0.13, 0.19), off);
	}
	c.rgb = mix(c.rgb, vec3(1.0, 0.98, 0.92), flash);
	if (rim.a > 0.0 && c.a < 0.5) {
		vec2 p = TEXTURE_PIXEL_SIZE;
		float near = max(max(texture(TEXTURE, UV + vec2(p.x, 0.0)).a, texture(TEXTURE, UV - vec2(p.x, 0.0)).a),
				max(texture(TEXTURE, UV + vec2(0.0, p.y)).a, texture(TEXTURE, UV - vec2(0.0, p.y)).a));
		c = mix(c, rim, step(0.5, near));
	}
	COLOR = c * tint;
}
