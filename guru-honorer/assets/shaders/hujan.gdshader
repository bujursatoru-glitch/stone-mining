shader_type spatial;
#define MUTU 2
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://assets/shaders/cahaya.gdshaderinc"
uniform float kuat = 1.0; uniform float rmin = 0.0; uniform float jumlah = 1.0;
varying float fade;
void vertex() {
	vec3 c = CUSTOM0.xyz; vec3 cam = CAMERA_POSITION_WORLD; vec3 box = vec3(26.0, 13.0, 26.0);
	vec3 q = c * box; q.y -= TIME * (10.0 + CUSTOM0.w * 3.0); q.x += TIME * 1.2;
	vec3 w = mod(q - cam + box * 0.5, box) - box * 0.5; float rr = length(w.xz);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), w + vec3(0.001)));
	vec3 up = vec3(-0.10, 1.0, 0.0);
	vec3 wp = cam + w + side * VERTEX.x * 0.0065 * (1.0 + rr * 0.10) + up * VERTEX.y * 0.36;
	fade = smoothstep(rmin, rmin + 1.2, rr) * step(CUSTOM0.w, kuat * jumlah) * (1.0 - smoothstep(10.0, 13.0, rr));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
}
void fragment() { ALBEDO = g_hor * 0.9 + 0.06; ALPHA = fade * 0.26 * UV.y; KELUAR_POLOS }
