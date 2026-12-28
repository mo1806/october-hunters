shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// The halo of a street lamp: always faces the eye and never gets smaller than a couple of pixels.
uniform vec3 col : source_color = vec3(1.0);
void vertex() {
	vec3 o = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; float g = 1.0 + max(0.0, -o.z) * 0.012; o.xy += VERTEX.xy * g; POSITION = PROJECTION_MATRIX * vec4(o, 1.0);
}
void fragment() { float d = length(UV - 0.5) * 2.0; float a = pow(max(0.0, 1.0 - d), 3.0) * 1.2 + smoothstep(0.16, 0.04, d) * 5.0; ALBEDO = col * a; }
