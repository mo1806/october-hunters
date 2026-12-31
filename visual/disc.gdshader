shader_type spatial;
render_mode cull_disabled;
// A brake disc of radius 1 round the X axis (visual/brakes.gd): turned steel with holes and slots, a dark hat, red when hot.
instance uniform float heat = 0.0;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float r = length(p.yz); float a = atan(p.y, p.z + 0.00001); float px = fwidth(r) + 0.0001; float near = 1.0 - smoothstep(0.01, 0.05, px);
	float ring = smoothstep(0.545, 0.555, r) * step(r, 0.997);
	float best = 0.0;
	for (int k = 0; k < 3; k++) { float fk = float(k); float R = 0.65 + 0.12 * fk; float n = 24.0; float q = (a + fk * 0.10) * n / 6.2831853; float d = length(vec2((fract(q) - 0.5) * 6.2831853 * R / n, r - R)); best = max(best, 1.0 - smoothstep(0.026 - px, 0.026 + px, d)); }
	float edge = step(0.997, r); float vent = step(0.45, fract(a * 11.0)) * step(abs(p.x), 0.028) * edge;
	float turned = 0.05 * sin(r * 420.0) * near;
	vec3 c = mix(vec3(0.085, 0.082, 0.080), vec3(0.27, 0.27, 0.28) + turned, ring); c = mix(c, vec3(0.20, 0.17, 0.15), edge); c *= 1.0 - 0.94 * best * ring; c *= 1.0 - 0.9 * vent;
	ALBEDO = c; METALLIC = mix(0.3, 0.85, ring * (1.0 - best)); ROUGHNESS = mix(0.62, 0.33, ring);
	EMISSION = vec3(3.6, 0.36, 0.033) * smoothstep(0.39, 0.99, heat) * max(ring, edge) * (1.0 - best);
}
