shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
// Shadows of still things painted on the ground (world/sunshade.gd), for the level without real sun shadows. UV: across, along. COLOR.r: 0 post or beam, 1 crown of a tree.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float on = 0.0;
varying float wide;
void vertex() { wide = COLOR.g; if (on < 0.5) VERTEX = vec3(0.0); }
void fragment() {
	vec2 q = abs(UV - 0.5) * 2.0; float a;
	if (COLOR.r > 0.5) { float n = texture(noise, UV * 0.9 + COLOR.g * 7.0).r; a = smoothstep(1.0, 0.45, length(q) + (n - 0.5) * 1.1); }
	else a = smoothstep(1.0, 0.55, q.x) * smoothstep(1.0, 0.92, q.y);
	ALBEDO = vec3(0.012, 0.016, 0.026); ALPHA = a * 0.56;
}
