shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform float on = 0.0;
uniform float hit = 0.0;
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6); vec2 g = UV * vec2(34.0, 17.0); g.x += 0.5 * mod(floor(g.y), 2.0); vec2 q = abs(fract(g) - 0.5); float cell = smoothstep(0.42, 0.49, max(q.x, q.y));
	float wave = smoothstep(0.08, 0.0, abs(fract(TIME * 0.45) - UV.y)); ALBEDO = vec3(0.12, 0.45, 0.95) * (f * 0.9 + cell * f * 0.7 + wave * 0.25) * on + vec3(0.7, 0.9, 1.0) * hit * (f + cell * 0.5); ALPHA = 1.0;
}
