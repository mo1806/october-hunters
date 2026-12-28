shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
// Falling rain around the eye: three tubes of streaks. The tubes lean into the wind of the drive.
global uniform float night;
uniform float fell = 0.0;
uniform float fast = 0.0;
float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
void fragment() {
	float k = floor(COLOR.r * 3.0 + 0.5); float n = k < 0.5 ? 90.0 : (k < 1.5 ? 170.0 : 300.0); float tall = k < 0.5 ? 7.0 : (k < 1.5 ? 11.0 : 16.0); float len = 1.1 + 1.6 * fast;
	float x = UV.x * n; float c = floor(x); float r = h1(vec2(c, k * 7.0 + 1.0)); float y = (UV.y * tall + fell * (0.9 + 0.25 * r)) / (len * 2.2) + r * 13.0; float i = floor(y); float q = h1(vec2(c + k * 91.0, i));
	float fx = abs(fract(x) - 0.3 - 0.4 * q); float w = 0.028 + fwidth(x) * 0.5; float f = fract(y); float a = (1.0 - smoothstep(w * 0.4, w, fx)) * step(0.45, q) * smoothstep(0.0, 0.1, f) * smoothstep(0.46, 0.2, f);
	a *= smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.75, UV.y) * (0.028 / w);
	ALBEDO = mix(vec3(0.62, 0.66, 0.70), vec3(0.34, 0.30, 0.26), night); ALPHA = a * mix(0.55, 0.42, night);
}
