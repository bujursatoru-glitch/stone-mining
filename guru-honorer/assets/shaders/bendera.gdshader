shader_type spatial;
#define MUTU 2
render_mode ambient_light_disabled, cull_disabled;
#include "res://assets/shaders/cahaya.gdshaderinc"
uniform float angin = 1.0;
void vertex() { float k = UV.x; float w = sin(k * 7.0 - TIME * 4.2) * 0.13 + sin(k * 3.0 - TIME * 2.6 + UV.y) * 0.10; VERTEX.z += w * k * angin; VERTEX.y -= k * k * 0.16; NORMAL = normalize(vec3(-cos(k * 7.0 - TIME * 4.2) * 0.45 * k, 0.0, 1.0)); }
void fragment() { ALBEDO = UV.y < 0.5 ? vec3(0.62, 0.02, 0.025) : vec3(0.82); ROUGHNESS = 0.85; SPECULAR = 0.2; if (!FRONT_FACING) { NORMAL = -NORMAL; } vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); EMISSION = ALBEDO * (langit(nw) + surya(nw, 0.3) * float(SURYA)); KELUAR }
