shader_type canvas_item;
uniform sampler2D derau : repeat_enable, filter_linear;
uniform float kuat = 0.0;
uniform vec2 geser = vec2(0.0);
uniform vec2 ukuran = vec2(640.0, 360.0);

void fragment() {
	vec2 p = (UV * ukuran + geser) / 620.0;
	float a = texture(derau, p + vec2(TIME * 0.010, TIME * 0.003)).r;
	float b = texture(derau, p * 1.9 - vec2(TIME * 0.014, 0.0)).r;
	float k = smoothstep(0.25, 0.95, a * 0.62 + b * 0.48);
	COLOR = vec4(0.90, 0.94, 0.95, k * 0.72 * kuat);
}
