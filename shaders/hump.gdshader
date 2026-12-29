shader_type spatial;
// A speed bump of asphalt with worn yellow bars. UV = metres across and along.
global uniform float wet;
float h2(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 m = UV; float n = vn(m * 9.0); float n2 = vn(m * vec2(1.3, 3.0) + 7.0); float a = fwidth(m.x) + 0.01; float u = abs(fract((m.x + m.y * 0.35) / 1.2) - 0.5) * 1.2; float bar = smoothstep(0.30 - a, 0.30 + a, u);
	float wear = smoothstep(0.28, 0.62, n * 0.45 + n2 * 0.55); vec3 c = vec3(0.062, 0.060, 0.058) * (0.8 + 0.4 * n); c = mix(c, vec3(0.78, 0.50, 0.05), bar * mix(0.35, 0.92, wear));
	ALBEDO = c * mix(1.0, 0.6, wet); ROUGHNESS = mix(0.85, 0.25, wet); SPECULAR = 0.4;
}
