shader_type canvas_item;
// Tanaman bergoyang: baris atas bergeser lebih jauh daripada kaki. Kaki berada di y = 0 lokal.
uniform float angin = 1.0;

void vertex() {
	vec2 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float t = max(0.0, -VERTEX.y);
	float s = sin(TIME * (0.9 + angin * 0.5) + w.x * 0.021 + w.y * 0.013) + 0.4 * sin(TIME * 2.3 + w.x * 0.05);
	VERTEX.x += s * angin * t * t * 0.00022;
}
