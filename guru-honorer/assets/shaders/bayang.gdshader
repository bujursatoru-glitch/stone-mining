shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
void fragment() { float r = length(UV - 0.5) * 2.0; ALBEDO = vec3(0.0); ALPHA = 0.42 * pow(clamp(1.0 - r, 0.0, 1.0), 1.6); }
