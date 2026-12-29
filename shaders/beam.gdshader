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
// red lamps, p and h in metres. `on`: the brake. 0 bulbs behind ribs, 1 rows of LEDs, 2 bars, 3 outline
float back(vec2 p, vec2 h, float style, float on, float s) {
	vec2 e = h - abs(p); float edge = min(e.x, e.y); float in_ = smoothstep(0.0, 0.006, edge); vec2 g = fract(p / 0.0165) - 0.5; float w = s / 0.0165; float dots = 1.0 - smoothstep(0.26 - w, 0.30 + w, length(g)); bool tall = h.y > h.x;
	if (style < 1.5) { vec2 u = abs(p / h); in_ = 1.0 - smoothstep(0.62, 1.0, pow(pow(u.x, 3.5) + pow(u.y, 3.5), 1.0 / 3.5)); }
	if (style < 0.5) { vec2 c = tall ? vec2(p.x, abs(p.y) - h.y * 0.45) : vec2(abs(p.x) - h.x * 0.45, p.y); float rib = 0.78 + 0.30 * cos((tall ? p.y : p.x) * 700.0) * max(0.0, 1.0 - s * 160.0); return in_ * rib * (0.38 + 1.9 * exp(-dot(c, c) * 900.0)); }
	if (style < 1.5) return in_ * (0.16 + dots * (0.95 + 1.1 * on));
	if (style < 2.5) { float across = tall ? p.x : p.y; float hh = tall ? h.x : h.y; float n = hh > 0.04 ? 0.5 : 0.0; float b = hh > 0.04 ? abs(abs(across) - hh * 0.5) : abs(across); return in_ * (0.10 + 1.7 * band(b, 0.0085, 0.003 + s) + 0.45 * exp(-b * b * 3500.0) + dots * on * 0.9 * (1.0 - band(b, 0.012, 0.003))); }
	return in_ * (0.08 + 1.9 * band(edge - 0.011, 0.0065, 0.002 + s) + (0.18 + 1.2 * on) * dots * band(tall ? p.x : p.y, 0.017, 0.002));
}
void fragment() {
	float d = length(q), k = max(0.0, 1.0 - d), a;
	if (kind == 4) {
		a = mix(smoothstep(1.0, 0.45, d) * 3.2, front(q, half_.y, 0.02 + fwidth(q.y)) * step(d, 1.0 + 0.45 * step(1.5, half_.y)), near); ALBEDO = COLOR.rgb * a * see;
	} else if (kind == 5) {
		vec2 e = smoothstep(vec2(1.0), vec2(0.35), abs(q)); float far = sqrt(e.x * e.y) * (0.75 + 0.6 * k); a = mix(far, back(q * half_, half_, COLOR.r * 4.0, COLOR.g, fwidth(q.y) * half_.y), near) * COLOR.a * see;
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
