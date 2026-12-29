shader_type canvas_item;
// ABYSS MIRROR: wujud Sam yang warnanya terbalik, putih tulang dengan mata biru dingin.
uniform vec4 eye : source_color = vec4(0.35, 0.75, 1.0, 1.0);
uniform float swap : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float off : hint_range(0.0, 1.0) = 0.0;

// Di fragment(), COLOR sudah berisi warna gambar; warna modulate saja diambil dari vertex() supaya gambar tidak dikali dua kali.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.3, 0.55, 0.15));
	float red = clamp((c.r - max(c.g, c.b)) * 3.2, 0.0, 1.0);
	vec3 bone = mix(vec3(0.86, 0.84, 0.88), vec3(0.20, 0.19, 0.27), smoothstep(0.02, 0.72, l));
	vec3 cold = mix(vec3(0.10, 0.22, 0.42), vec3(0.55, 0.88, 1.0), clamp(c.r * 1.25, 0.0, 1.0));
	c.rgb = mix(bone, cold, red);
	c.rgb = mix(c.rgb, vec3(0.24, 0.24, 0.3), off * 0.7);
	c.rgb = mix(c.rgb, vec3(1.0, 0.98, 0.95), flash);
	COLOR = c * tint;
}
