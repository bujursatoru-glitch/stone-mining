shader_type canvas_item;
render_mode unshaded;
// Menempelkan gambar siluet dengan tepi lembut. Jumlah cuplikan mengikuti mutu bayangan, supaya ponsel hemat tetap ringan.
uniform sampler2D siluet : source_color, filter_linear, repeat_disable;
uniform vec4 warna : source_color = vec4(0.05, 0.10, 0.17, 0.34);
uniform float sebar = 1.5;         // lebar tepi lembut, dalam titik gambar siluet
uniform bool halus = true;

void fragment() {
	vec2 t = sebar / vec2(textureSize(siluet, 0));
	float a = texture(siluet, UV).a;
	if (halus) {
		a = a * 0.20
			+ (texture(siluet, UV + vec2(t.x, 0.0)).a + texture(siluet, UV - vec2(t.x, 0.0)).a + texture(siluet, UV + vec2(0.0, t.y)).a + texture(siluet, UV - vec2(0.0, t.y)).a) * 0.12
			+ (texture(siluet, UV + t * 1.5).a + texture(siluet, UV - t * 1.5).a + texture(siluet, UV + vec2(t.x, -t.y) * 1.5).a + texture(siluet, UV + vec2(-t.x, t.y) * 1.5).a) * 0.08;
	} else {
		a = a * 0.4 + (texture(siluet, UV + t * 0.7).a + texture(siluet, UV - t * 0.7).a) * 0.3;
	}
	COLOR = vec4(warna.rgb, a * warna.a);
}
