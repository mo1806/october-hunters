shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque, specular_schlick_ggx;
#include "car_common.gdshaderinc"
#include "around.gdshaderinc"
varying flat mat3 home;
uniform vec3 tint : source_color = vec3(0.012, 0.016, 0.018);
uniform float alpha = 0.72;
uniform float crack = 0.0;
void vertex() { cp = VERTEX; float sc = 0.0; vec3 n = NORMAL; VERTEX = dent(VERTEX, n, sc); NORMAL = n; scrape = sc; home = transpose(mat3(normalize(MODELVIEW_MATRIX[0].xyz), normalize(MODELVIEW_MATRIX[1].xyz), normalize(MODELVIEW_MATRIX[2].xyz))); }
void fragment() {
	// star shaped cracks around hits
	float w = max(scrape, crack); float l = 0.0;
	if (w > 0.02) { vec2 q = cp.xy * 9.0 + cp.zz * 4.0; vec2 i = floor(q); float a = 9.0; float b = 9.0;
		for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) { vec2 g = i + vec2(float(x), float(y)); vec2 p = g + fract(sin(vec2(dot(g, vec2(127.1, 311.7)), dot(g, vec2(269.5, 183.3)))) * 43758.5); float d = length(q - p); if (d < a) { b = a; a = d; } else b = min(b, d); }
		l = (1.0 - smoothstep(0.0, 0.05, b - a)) * smoothstep(0.02, 0.4, w); }
	float du = dirt * 0.35; ALBEDO = mix(mix(tint, vec3(0.30, 0.25, 0.18), du), vec3(0.7), l); ALPHA = clamp(alpha + du * 0.3 + l, 0.0, 1.0); ROUGHNESS = mix(0.03, 0.5, max(l, du)); SPECULAR = 0.8;
	float f = mix(0.05, 1.0, pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0)); vec4 a = around(cp, home * reflect(-VIEW, NORMAL)); float k = 1.0 - max(l, du);
	RADIANCE = vec4(a.rgb, a.a * k); ALPHA = clamp(ALPHA + f * 0.6 * k, 0.0, 1.0);
}
