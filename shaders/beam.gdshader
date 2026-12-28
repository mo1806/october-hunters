shader_type spatial;
render_mode unshaded, blend_add, cull_back, shadows_disabled, depth_draw_never, fog_disabled;
// Lamps of the traffic by night. Colour and strength in the vertices.
void fragment() { float d = length(UV - 0.5) * 2.0; float k = max(0.0, 1.0 - d); float a = COLOR.a < 0.2 ? k * k * 1.6 : pow(k, 2.5) * 0.9 + smoothstep(0.34, 0.12, d) * 3.5; ALBEDO = COLOR.rgb * COLOR.a * a; }
