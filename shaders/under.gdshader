shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled, cull_back;
// The dark patch where the car keeps daylight off the road.
instance uniform vec2 box = vec2(1.8, 4.4);
void fragment() {
	vec2 p = abs(UV - 0.5) * (box + 0.9); vec2 q = p - box * 0.5 + 0.35; float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.35;
	ALBEDO = vec3(0.006, 0.006, 0.007); ALPHA = 0.80 * pow(smoothstep(0.42, -0.45, d), 1.5);
}
