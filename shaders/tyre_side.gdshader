shader_type spatial;
render_mode cull_disabled;
// Our own tyre (tools/wheel_fix.gd). UV.x once round, UV.y 0 bead .. 1 shoulder on the side walls, 1 .. 2 across the tread.
uniform sampler2D side : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float dirt = 0.0;
varying float a;
void vertex() { a = UV.y; }
float height(vec2 uv, float near) {
	float h = texture(side, vec2(uv.x, 1.0 - uv.y)).r * 0.9 * (1.0 - step(1.0, uv.y));
	if (uv.y > 1.0) {
		float x = (uv.y - 1.0) * 2.0 - 1.0;             // across the tread
		float s = abs(x); float t = uv.x * 64.0 + (s > 0.34 ? s * 1.5 : -x * 2.2);
		float slot = smoothstep(0.10, 0.17, abs(fract(t) - 0.5)); slot = mix(slot, 1.0, step(s, 0.10));
		float groove = smoothstep(0.022, 0.040, min(abs(s - 0.10), abs(s - 0.42)));
		h = min(slot, groove);
	}
	return h * near;
}
void fragment() {
	float px = max(fwidth(UV.y), fwidth(UV.x) * 14.0); float near = 1.0 - smoothstep(0.02, 0.10, px);
	float h = height(UV, near);
	vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX); float hx = dFdx(h); float hy = dFdy(h);
	vec3 n = NORMAL; if (dot(n, VIEW) < 0.0) n = -n;
	vec3 r1 = cross(dy, n); vec3 r2 = cross(n, dx); float det = dot(dx, r1);
	vec3 g = (r1 * hx + r2 * hy) * sign(det) * (a > 1.0 ? 0.004 : 0.0011);
	NORMAL = normalize(abs(det) * n - g);
	float low = a > 1.0 ? (1.0 - h) * near : 0.0;
	vec3 c = mix(vec3(0.0115, 0.0118, 0.0128), vec3(0.021, 0.0215, 0.023), a > 1.0 ? 0.35 : h * 0.55) * (1.0 - 0.75 * low);
	float du = clamp(dirt, 0.0, 0.8); c = mix(c, vec3(0.16, 0.135, 0.10), du * (a > 1.0 ? 0.55 : 0.30));
	ALBEDO = c; ROUGHNESS = a > 1.0 ? 0.92 : 0.72 - 0.10 * h; SPECULAR = 0.28; AO = 1.0 - 0.6 * low;
}
