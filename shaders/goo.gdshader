shader_type canvas_item;
// What hit the glass: covers the whole view, then runs down and clears from the top.
uniform vec4 tint : source_color = vec4(0.9, 0.6, 0.1, 1.0);
uniform vec4 thick : source_color = vec4(1.0, 0.75, 0.3, 1.0);
uniform float gone = 0.0;      // 0 whole view covered, 1 clear
uniform float grow = 1.0;      // 0..1 the first splash
uniform float shine = 1.0;
uniform vec2 size = vec2(16.0, 9.0);
uniform float seed = 0.0;
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21) + seed); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return n(p) * 0.55 + n(p * 2.1 + 7.0) * 0.28 + n(p * 4.3 + 3.0) * 0.17; }
float body(vec2 p) { return fbm(vec2(p.x * 1.1, p.y * 0.55 - gone * 1.2)) ; }
void fragment() {
	vec2 p = UV * size * 0.45;
	float a = body(p), e = 0.03;
	vec2 g = vec2(body(p + vec2(e, 0.0)) - a, body(p + vec2(0.0, e)) - a) / e;
	vec3 nn = normalize(vec3(-g * 1.6, 1.0));
	float light = 0.72 + 0.40 * dot(nn, normalize(vec3(-0.4, -0.7, 0.6)));
	float spec = pow(max(dot(nn, normalize(vec3(-0.3, -0.55, 0.9))), 0.0), 60.0) * shine;
	vec3 c = mix(tint.rgb, thick.rgb, smoothstep(0.45, 0.7, a)) * light + spec * 0.45;
	float runs = n(vec2(UV.x * size.x * 1.6, 1.0)) * 0.55 + a * 0.45;       // each streak clears at its own time
	float keep = smoothstep(0.0, 0.10, runs + UV.y * 0.55 + 0.12 - gone * 1.75);
	float in_ = smoothstep(0.0, 0.12, grow * 1.6 - distance(UV, vec2(0.5, 0.45)) - a * 0.3);
	COLOR = vec4(c, keep * in_);
}
