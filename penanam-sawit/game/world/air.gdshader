shader_type canvas_item;
// Kilau air: garis pantul bergerak pelan pada pixel yang memang biru.
varying vec2 dunia;

void vertex() {
	dunia = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 p = floor(dunia);
	float biru = step(c.r + 0.10, c.b);
	float a = sin(p.y * 0.42 + TIME * 1.1 + sin(p.x * 0.045 + TIME * 0.5) * 2.2);
	float b = sin(p.x * 0.11 - TIME * 0.7 + p.y * 0.06);
	float k = step(0.93, a * 0.62 + b * 0.42);
	c.rgb += biru * k * vec3(0.12, 0.17, 0.16);
	c.rgb += biru * 0.018 * sin(TIME * 0.8 + p.x * 0.02 + p.y * 0.03);
	COLOR = c;
}
