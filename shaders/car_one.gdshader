shader_type spatial;
render_mode cull_disabled;
// Light traffic from close by: every plain colour of the car in one surface. Colour in the vertices, alpha = body paint, uv = roughness and metal.
#include "car_common.gdshaderinc"
uniform vec3 paint : source_color = vec3(0.7);
void vertex() { cp = VERTEX; float sc = 0.0; vec3 n = NORMAL; VERTEX = dent(VERTEX, n, sc); NORMAL = n; scrape = sc; }
void fragment() {
	vec3 c = mix(COLOR.rgb, paint, COLOR.a); float r = mix(UV.x, 0.32, COLOR.a); float me = mix(UV.y, 0.25, COLOR.a); float cc = max(COLOR.a, step(UV.x, 0.09));
	float low = smoothstep(0.75, 0.15, cp.y); float n = fract(sin(dot(floor(cp.xz * 40.0), vec2(12.9, 78.2))) * 43758.5);
	float du = clamp(dirt * (0.25 + 1.1 * low) * (0.8 + 0.3 * n), 0.0, 0.85); c = mix(c, vec3(0.30, 0.25, 0.18), du * 0.75); r = mix(r, 0.9, du); cc *= 1.0 - du;
	float k = smoothstep(0.25, 0.75, scrape + 0.35 * (n - 0.5)); c = mix(c, vec3(0.16, 0.155, 0.15), k * 0.8); r = mix(r, 0.55, k); me = mix(me, 0.7, k); cc *= 1.0 - k;
	if (!FRONT_FACING) { c *= 0.35; cc = 0.0; }
	ALBEDO = c; ROUGHNESS = clamp(r, 0.04, 1.0); METALLIC = me; 
#if defined(LEAN) && !defined(PLAIN)
	ROUGHNESS = mix(ROUGHNESS, 0.15, cc * 0.75);
#else
	CLEARCOAT = cc; CLEARCOAT_ROUGHNESS = 0.04;
#endif

}
