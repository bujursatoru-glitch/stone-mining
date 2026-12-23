shader_type canvas_item;
render_mode unshaded;
// Siluet pekat. Pekat bertemu pekat tetap pekat, jadi bayangan yang bertumpuk tidak menggelap dua kali.
void fragment() {
	COLOR = vec4(0.0, 0.0, 0.0, step(0.5, texture(TEXTURE, UV).a));
}
