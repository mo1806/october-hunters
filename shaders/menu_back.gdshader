shader_type canvas_item;
// The still picture behind the menu, made to move (tools/menu_back/make.py makes the picture without lane dashes and the masks):
// dashes, kerb and barrier run towards us, smoke drifts, the exhausts spit, neon breathes. A handful of texture reads, no 3D.
uniform sampler2D mask_a : filter_linear, repeat_disable;   // road, kerb, barrier
uniform sampler2D mask_b : filter_linear, repeat_disable;   // smoke, fire, neon and lamps
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float held = -1.0;                                  // pictures for the checks: this second
const vec2 VP = vec2(1445.0, 415.0);                        // where the road ends, in pixels of 1920 x 1080
const float DASH = 1.96;                                    // from dash to dash, in 1000 / (pixels under the horizon)
float run(float v, float go) { float f = fract((v + go) / DASH - 0.895); return smoothstep(0.0, 0.03, f) * (1.0 - smoothstep(0.44, 0.47, f)); }
float band(float u, float at, float h) { return 1.0 - smoothstep(h * 0.82, h, abs(u - at)); }
vec4 look(sampler2D pic, vec2 p, vec3 which) { vec2 q = p / vec2(1920.0, 1080.0); return vec4(textureLod(pic, q, 0.0).rgb, dot(textureLod(mask_a, q, 0.0).rgb, which)); }
vec3 flow(sampler2D pic, vec2 p, float step_, float go, vec3 was, vec3 which) {   // two looks along the way, one pattern apart: the change-over cannot be seen. A look that meets a car counts for nothing
	float s = fract(go / step_); vec2 d = p - VP; float k = abs(d.x) / 6500.0;
	vec4 a = look(pic, VP + d / (1.0 + s * step_ * k), which), b = look(pic, VP + d / (1.0 + (s + 1.0) * step_ * k), which);
	float wa = s * a.a, wb = (1.0 - s) * b.a, w = wa + wb; return mix(was, (a.rgb * wa + b.rgb * wb) / max(w, 0.001), smoothstep(0.0, 0.35, w));
}
// Camera drift and exhaust intensity are uniform across the entire background.
varying flat vec4 motion;
void vertex() {
	float t = held < 0.0 ? TIME : held;
	vec2 drift = vec2(sin(t * 0.31) * 0.0040 + sin(t * 1.9) * 0.0003, sin(t * 0.43 + 1.0) * 0.0032 + sin(t * 2.7) * 0.0004);
	float pop = pow(max(0.0, sin(t * 1.55) * sin(t * 0.67 + 0.8)), 6.0);   // now and then the exhausts bang
	float lick = 0.62 + 0.55 * textureLod(noise, vec2(t * 1.9, 0.37), 0.0).r * 1.2 + (textureLod(noise, vec2(t * 7.0, 0.81), 0.0).r - 0.5) * 0.5 + pop * 1.3;
	motion = vec4(drift, pop, lick);
}
void fragment() {
	float t = held < 0.0 ? TIME : held;
	vec2 uv = (UV - 0.5) * 0.985 + 0.5 + motion.xy;
	vec2 p = uv * vec2(1920.0, 1080.0); vec3 a = texture(mask_a, uv).rgb, b = texture(mask_b, uv).rgb; float go = t * 1.5;
	float n1 = texture(noise, uv * vec2(2.6, 1.5) + vec2(t * 0.045, -t * 0.030)).r, n2 = texture(noise, uv * vec2(5.5, 3.1) + vec2(t * 0.09, -t * 0.05) + n1 * 0.18).r;
	vec2 wob = (vec2(n1, n2) - 0.5) * 0.010 * b.r;
	vec3 c = texture(TEXTURE, uv + wob).rgb;
	if (a.g > 0.004) c = mix(c, flow(TEXTURE, p, 0.56, go, c, vec3(0.0, 1.0, 0.0)), a.g);
	if (a.b > 0.004) c = mix(c, flow(TEXTURE, p, 1.24, go, c, vec3(0.0, 0.0, 1.0)), a.b);
	if (a.r > 0.004) {
		float dy = max(p.y - VP.y, 60.0), u = (p.x - VP.x) / dy, v = 1000.0 / dy;
		float grain = texture(noise, vec2(u * 1.7, (v + go) * 0.055)).r - 0.5;
		c *= 1.0 + grain * 0.34 * a.r;
		float line = max(max(band(u, -1.0, 0.046), band(u, -3.36, 0.135)), band(u, 0.17, 0.036)) * run(v, go) * smoothstep(145.0, 190.0, dy);
		line *= 0.80 + 0.5 * grain; c = mix(c, vec3(0.60, 0.61, 0.65) * (0.72 + 0.9 * dot(c, vec3(0.333))), clamp(line, 0.0, 1.0) * a.r * 0.86 * (1.0 - 0.75 * b.r));
	}
	c += vec3(0.50, 0.53, 0.60) * b.r * (n2 * 0.65 + n1 * 0.35 - 0.47) * 0.62;
	c = mix(c, c * motion.w + vec3(1.0, 0.45, 0.12) * motion.z * 0.45, b.g);
	c *= 1.0 + b.b * (0.42 * sin(t * 2.1 + uv.x * 5.0) + 0.10);
	COLOR = vec4(c, 1.0);
}
