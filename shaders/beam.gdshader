shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
// The glow on the lamps of a car (visual/lamps.gd). Every square stands at the middle of its lamp and is drawn a little nearer to the eye
// at the same place of the picture, so the curved wing next to it never cuts it; seen from the side or from behind it fades away.
varying vec2 q;
varying flat int kind;
varying flat float see;
varying flat vec2 half_;
varying flat float near;           // 1 close by, where the inside of a lamp can be made out
void vertex() {
	kind = int(floor((UV.x + 2.0) * 0.25)); q = vec2(UV.x - 4.0 * float(kind), UV.y); see = 1.0; half_ = UV2; near = 0.0;
	vec3 c = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (kind > 0) {
		float d = max(length(c), 0.01); vec3 n = normalize(mat3(MODELVIEW_MATRIX) * NORMAL); bool red = kind == 2 || kind == 5; see = smoothstep(red ? 0.10 : 0.03, 0.40, dot(n, -c / d)); near = 1.0 - smoothstep(9.0, 26.0, d);
		if (red) c += normalize(MODELVIEW_MATRIX[0].xyz) * q.x * UV2.x + normalize(MODELVIEW_MATRIX[1].xyz) * q.y * UV2.y;
		else if (kind == 6) { c.xy += q * UV2; see *= near; }
		else c.xy += q * max(UV2.xx, vec2(d * (kind == 3 ? 0.0030 : 0.0011)));   // far away: never thinner than a dot
		c *= 1.0 - min(kind == 3 ? 0.40 : 0.16, d * 0.4) / d;
	}
	VERTEX = c; NORMAL = vec3(0.0, 0.0, 1.0);
}
float band(float x, float w, float s) { return 1.0 - smoothstep(w - s, w + s, abs(x)); }
// headlights. style 0: bulb in a fluted mirror, 1: lens inside a ring, 2: six LED blocks
float front(vec2 p, float style, float s) {
	float d = length(p);
	if (style < 0.5) { float r = atan(p.y, p.x); return 4.2 * exp(-d * d * 26.0) + (0.55 + 0.9 * pow(abs(cos(r * 9.0)), 5.0)) * smoothstep(0.12, 0.35, d) * smoothstep(0.92, 0.55, d) + 0.9 * band(d - 0.90, 0.04, s); }
	if (style < 1.5) return (1.0 - smoothstep(0.56 - s, 0.56 + s, d)) * (1.3 + 2.4 * exp(-dot(p - vec2(0.0, -0.10), p - vec2(0.0, -0.10)) * 9.0)) * mix(1.0, 0.45, smoothstep(0.06, 0.16, p.y)) + 2.3 * band(d - 0.86, 0.065, s);
	vec2 g = vec2(p.x * 1.5, p.y * 1.15) + vec2(1.5, 1.0); vec2 f = abs(fract(g) - 0.5); float in_ = step(0.0, g.x) * step(g.x, 3.0) * step(0.0, g.y) * step(g.y, 2.0);
	return in_ * (1.0 - smoothstep(0.36 - s, 0.36 + s, max(f.x, f.y))) * (1.0 + 2.8 * exp(-dot(f, f) * 22.0));
}
void fragment() {
	float d = length(q), k = max(0.0, 1.0 - d), a;
	if (kind == 4) {
		a = mix(smoothstep(1.0, 0.45, d) * 3.2, front(q, half_.y, 0.02 + fwidth(q.y)) * step(d, 1.0 + 0.45 * step(1.5, half_.y)), near); ALBEDO = COLOR.rgb * a * see;
	} else if (kind == 5) {
		// Light without a shape of its own: it dies away before its edge, so no square ever shows on a lamp that is a wedge or a curve. The shape comes from the red glass of the car itself
		vec2 u = q * q; float m = 1.0 - smoothstep(0.0, 1.0, sqrt(sqrt(u.x * u.x + u.y * u.y))); a = m * m * mix(1.5, 1.9, COLOR.g) * COLOR.a * see;
		ALBEDO = mix(vec3(1.0, 0.02, 0.012), vec3(1.0, 0.10, 0.05), COLOR.g) * a + vec3(0.0, 0.10, 0.06) * max(0.0, a - 1.1);   // the hottest spots turn towards orange
	} else {
	if (kind == 0) a = k * k * 1.6;
	else if (kind == 1) a = smoothstep(1.0, 0.45, d) * 3.2;
	else if (kind == 2) { vec2 e = smoothstep(vec2(1.0), vec2(0.35), abs(q)); a = sqrt(e.x * e.y) * (0.75 + 0.6 * k); }
	else a = k * k * k * 0.85;
	if (kind == 6) a = smoothstep(1.0, 0.35, d) * 2.6;
	ALBEDO = COLOR.rgb * COLOR.a * a * see;
	}
}
