shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// A pothole on the asphalt: broken rim, gravel at the bottom, a puddle when it rains. UV from the middle, -1 to 1. INSTANCE_CUSTOM.x = which one.
global uniform float wet;
varying flat float id;
float h2(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float deep(vec2 p) { float a = length(p) + 0.42 * (vn(p * 3.1 + id * 17.0) - 0.5) + 0.14 * (vn(p * 9.0 + id * 31.0) - 0.5); return 1.0 - smoothstep(0.46, 0.66, a); }
void vertex() { id = INSTANCE_CUSTOM.x; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float d = deep(p); float e = 0.03; vec2 g = vec2(deep(p + vec2(e, 0)) - d, deep(p + vec2(0, e)) - d) / e;
	float grit = vn(p * 44.0 + id * 9.0); float rim = smoothstep(0.02, 0.30, d) * (1.0 - smoothstep(0.45, 0.95, d)); float round_ = 1.0 - smoothstep(0.80, 1.0, length(p));
	vec3 c = mix(vec3(0.017, 0.016, 0.015), vec3(0.034, 0.030, 0.025), smoothstep(0.55, 0.95, grit) * d) * (0.75 + 0.45 * grit); c = mix(c, vec3(0.040, 0.038, 0.035), rim * 0.5);
	c *= mix(1.0, 0.55, clamp(-dot(g, vec2(0.5, 0.35)) * 0.3, 0.0, 1.0));   // the side in its own shade
	float pool = wet * smoothstep(0.55, 0.9, d); ALBEDO = mix(c, vec3(0.03, 0.028, 0.025), pool); ROUGHNESS = mix(0.95, 0.04, pool); SPECULAR = mix(0.3, 0.6, pool);
	NORMAL = normalize(NORMAL - (TANGENT * g.x - BINORMAL * g.y) * 0.30 * (1.0 - pool)); float crack = smoothstep(0.06, 0.0, abs(vn(p * 3.6 + id * 5.0) - 0.5)) * 0.40 * round_;
	ALPHA = clamp(max(smoothstep(0.0, 0.10, d), crack), 0.0, 1.0) * round_;
}
