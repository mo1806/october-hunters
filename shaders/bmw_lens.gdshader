shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque, specular_schlick_ggx;
// The red glass over them: one looks into the lamp.
#include "car_common.gdshaderinc"
#include "around.gdshaderinc"
varying flat mat3 home;
uniform float light = 0.12;
void vertex() { cp = VERTEX; float sc = 0.0; vec3 n = NORMAL; VERTEX = dent(VERTEX, n, sc); NORMAL = n; scrape = sc; home = transpose(mat3(normalize(MODELVIEW_MATRIX[0].xyz), normalize(MODELVIEW_MATRIX[1].xyz), normalize(MODELVIEW_MATRIX[2].xyz))); }
void fragment() {
	float f = mix(0.05, 1.0, pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0)); vec4 a = around(cp, home * reflect(-VIEW, NORMAL));
	ALBEDO = mix(vec3(0.16, 0.002, 0.002), vec3(0.30, 0.25, 0.18), dirt * 0.25); ROUGHNESS = 0.05; SPECULAR = 0.5; ALPHA = clamp(0.46 + f * 0.5 + scrape, 0.0, 1.0);
	EMISSION = vec3(0.55, 0.004, 0.002) * light * 0.16; RADIANCE = vec4(a.rgb, a.a);
}
