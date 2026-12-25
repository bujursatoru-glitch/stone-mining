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
#ifndef SRGB
#define SRGB 0 // 1 = OpenGL: mesin meminta ALBEDO dan EMISSION dalam sRGB dan tidak mengubah tekstur warna ke linear
#endif
#ifndef RONA
#define RONA 0 // 1 = warna sedikit lebih jenuh, dihitung di sini karena OpenGL tidak memakai tahap akhir
#endif
#if SRGB == 1
#if RONA == 1
vec3 rona(vec3 c) { return max(mix(vec3(dot(c, vec3(0.25, 0.62, 0.13))), c, 1.20), vec3(0.0)); }
#else
vec3 rona(vec3 c) { return c; }
#endif
vec3 ke_linear(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
vec3 ke_srgb(vec3 c) { return max(1.055 * pow(max(c, vec3(0.0)), vec3(0.416666667)) - 0.055, vec3(0.0)); }
vec4 warna(vec4 t) { return vec4(ke_linear(t.rgb), t.a); }
#define KELUAR ALBEDO = ke_srgb(rona(ALBEDO)); EMISSION = ke_srgb(rona(EMISSION));
#define KELUAR_POLOS ALBEDO = ke_srgb(rona(ALBEDO));
#else
vec3 ke_linear(vec3 c) { return c; }
vec4 warna(vec4 t) { return t; }
#define KELUAR
#define KELUAR_POLOS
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
