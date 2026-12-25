// Cahaya langit bersama. GI per bangunan di-bake sebagai visibilitas langit, lalu dikalikan warna langit saat ini.
#ifndef PANTUL
#define PANTUL 1
#endif
#ifndef BAKE
#define BAKE 1
#endif
#ifndef SURYA
#define SURYA 0 // 1 = tanpa peta bayangan: matahari dihitung di sini, dihalangi hasil bake
#endif
global uniform vec3 g_sun_d;
global uniform vec3 g_sun_c;
global uniform vec3 g_sky;
global uniform vec3 g_gnd;
global uniform vec3 g_hor;
global uniform float g_wet;
vec3 langit(vec3 n) { return mix(g_gnd, g_sky, clamp(n.y * 0.5 + 0.5, 0.0, 1.0)); }
vec3 pantul(vec3 r) { return mix(g_gnd * 0.7, mix(g_hor, g_sky, clamp(r.y * 1.6, 0.0, 1.0)), smoothstep(-0.12, 0.08, r.y)); }
vec3 surya(vec3 n, float bungkus) { return g_sun_c * clamp((dot(n, g_sun_d) + bungkus) / (1.0 + bungkus), 0.0, 1.0); }
float terbuka(float amb) { return smoothstep(0.60, 0.85, amb); }
