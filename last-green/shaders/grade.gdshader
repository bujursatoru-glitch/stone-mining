shader_type canvas_item;
// Warna dunia v3: hijau dan biru meredup ke abu-abu keunguan, sedangkan merah dan cahaya hangat tetap menyala.
// Satu pembacaan tekstur per piksel, tanpa cabang, supaya ringan di ponsel sederhana.

uniform float gloom : hint_range(0.0, 1.0) = 0.6;  // bertambah seiring cerita
uniform float beast : hint_range(0.0, 1.0) = 0.0;  // 1 saat Sam dalam wujud ABYSS

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float l = dot(c, vec3(0.30, 0.55, 0.15));
	float warm = clamp((c.r - max(c.g * 0.92, c.b)) * 3.2, 0.0, 1.0);
	vec3 ash = vec3(l) * vec3(1.02, 0.96, 1.08);
	vec3 o = mix(c, ash, (0.30 + 0.32 * gloom + 0.22 * beast) * (1.0 - warm * 0.85));
	// Bayangan lebih pekat dan sedikit ungu; bagian terang tidak berubah supaya bahaya tetap terbaca.
	float dark = 1.0 - smoothstep(0.0, 0.55, l);
	o *= 1.0 - dark * (0.14 + 0.18 * gloom) * (1.0 - warm * 0.6);
	o += vec3(0.020, 0.004, 0.026) * dark * gloom;
	o.r += warm * 0.05 + beast * 0.05 * l;
	vec2 q = UV - 0.5;
	o *= 1.0 - dot(q, q) * (0.30 + 0.35 * gloom + 0.25 * beast);
	COLOR = vec4(o, 1.0);
}
