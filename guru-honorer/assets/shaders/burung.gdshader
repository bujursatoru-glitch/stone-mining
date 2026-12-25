shader_type spatial;
#define MUTU 2
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://assets/shaders/cahaya.gdshaderinc"
void vertex() { float f = TIME * 7.0 + INSTANCE_CUSTOM.x + float(INSTANCE_ID) * 1.7; float g = smoothstep(-0.3, 0.6, sin(TIME * 0.6 + float(INSTANCE_ID))); VERTEX.y += UV.x * UV.x * sin(f) * 0.28 * g + UV.x * 0.06; }
void fragment() { ALBEDO = vec3(0.045, 0.045, 0.05); KELUAR_POLOS }
