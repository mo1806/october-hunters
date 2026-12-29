shader_type spatial;
// A shop window with a real room behind it: floor, ceiling lamps, walls, shelves or a counter, and things standing in the middle.
// Nothing is built, the look through the pane is worked out here. The room hangs on world places, so any wall can have it.
global uniform float night;
uniform int kind = 0;               // 0 shop with shelves, 1 cafe
uniform vec3 brand : source_color = vec3(0.1, 0.4, 0.25);
uniform float ground = 0.12;
varying vec3 wp; varying vec3 wn;
float h1(float n) { return fract(sin(n * 91.345) * 47453.545); }
vec3 cloth(float i) { float k = h1(i); return k < 0.3 ? vec3(0.035, 0.04, 0.05) : k < 0.5 ? vec3(0.42, 0.41, 0.38) : k < 0.7 ? vec3(0.05, 0.08, 0.16) : k < 0.85 ? vec3(0.20, 0.13, 0.08) : vec3(0.24, 0.045, 0.04); }
// shoulders, chest and head of somebody, p from between the feet or the chair, metres
float torso(vec2 p, float s) { float w = 0.205 - 0.045 * smoothstep(0.12, -0.35, p.y); float a = abs(p.x) - w; float top = p.y - 0.24 + 0.35 * p.x * abs(p.x) / 0.2 * sign(p.x); return (1.0 - smoothstep(-s, s, a)) * (1.0 - smoothstep(-s, s, top)) * smoothstep(-0.36 - s, -0.36 + s, p.y); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
float box(float x, float a, float b, float s) { return smoothstep(a - s, a + s, x) * (1.0 - smoothstep(b - s, b + s, x)); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
vec3 goods(vec2 p, float s, float far) {   // shelves full of things, p in metres
	float row = floor(p.y / 0.42); float y = fract(p.y / 0.42); float w = mix(0.11, 0.24, h1(row * 3.7 + floor(p.x / 1.3) * 11.0)); float i = floor(p.x / w); float x = fract(p.x / w);
	float hi = 0.45 + 0.35 * h2(vec2(floor(i / 4.0), row)); float a = h2(vec2(floor(i / 4.0) * 1.7, row + 3.0)); vec3 c = 0.5 + 0.5 * cos(6.283 * (a + vec3(0.0, 0.35, 0.62))); c = mix(vec3(dot(c, vec3(0.33))), c, 0.55) * vec3(1.0, 0.90, 0.76); c = mix(c, vec3(0.80, 0.77, 0.70), 0.55 * h2(vec2(i, row))) * (0.55 + 0.45 * h2(vec2(i * 3.1, row)));
	float on = box(x, 0.08, 0.92, s / w) * box(y, 0.09, hi, s / 0.42); vec3 back = vec3(0.10, 0.095, 0.09); vec3 o = mix(back, c, on); o = mix(o, vec3(0.72, 0.70, 0.66), 1.0 - smoothstep(0.045, 0.045 + s / 0.42 + 0.02, y)); return mix(o, vec3(0.36, 0.31, 0.27), far);
}
void fragment() {
	vec3 n = normalize(wn); vec3 v = normalize(wp - CAMERA_POSITION_WORLD); vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n)); float dist = distance(wp, CAMERA_POSITION_WORLD); float far = smoothstep(35.0, 95.0, dist); float s = 0.004 + dist * 0.0011;
	vec3 o = vec3(dot(wp, t), wp.y - ground, 0.0); vec3 d = vec3(dot(v, t), v.y, max(0.02, -dot(v, n)));
	float W = kind == 1 ? 9.0 : 15.0; float D = kind == 1 ? 5.0 : 8.0; float H = 3.5; float cell = floor(o.x / W); float x = o.x - cell * W; float r = h1(cell + 3.0);
	float tx = (d.x > 0.0 ? W - x : -x) / (abs(d.x) < 1e-4 ? 1e-4 : d.x); float ty = (d.y > 0.0 ? H - o.y : -o.y) / (abs(d.y) < 1e-4 ? 1e-4 : d.y); float tz = D / d.z; float q = min(abs(tx), min(abs(ty), tz)); vec3 h = vec3(x, o.y, 0.0) + d * q; vec3 c; float deep = clamp(h.z / D, 0.0, 1.0);
	vec3 wall = kind == 1 ? mix(vec3(0.42, 0.27, 0.16), vec3(0.50, 0.44, 0.36), r) : vec3(0.72, 0.71, 0.68); vec3 warm = kind == 1 ? vec3(1.0, 0.80, 0.56) : vec3(1.0, 0.97, 0.90);
	if (abs(ty) <= q + 1e-4) {
		if (d.y > 0.0) { vec2 g = fract(vec2(h.x / 2.5, h.z / 2.0)) - 0.5; float lamp = kind == 1 ? 1.0 - smoothstep(0.07, 0.10, length(g)) : box(abs(g.x), -1.0, 0.30, 0.02) * box(abs(g.y), -1.0, 0.09, 0.02); c = mix(kind == 1 ? vec3(0.16, 0.13, 0.11) : vec3(0.60), warm * 3.4, mix(lamp, 0.16, far)); }
		else { vec2 g = fract(h.xz / 0.6); float tile = max(step(g.x, 0.02), step(g.y, 0.02)) * (1.0 - far); c = (kind == 1 ? vec3(0.23, 0.15, 0.095) * (0.8 + 0.4 * h2(floor(vec2(h.x * 0.8, h.z * 7.0)))) : vec3(0.50, 0.48, 0.45)) * (1.0 - 0.25 * tile); float gl = box(abs(fract(h.x / 2.5) - 0.5), -1.0, 0.24, 0.12); c += warm * 0.16 * gl; }
	} else if (tz <= q + 1e-4) {
		if (kind == 1) {   // counter, coffee machines, boards with the menu over it
			c = wall; float b = floor(h.x / 1.8); vec2 m = vec2(fract(h.x / 1.8), h.y); float board = box(m.x, 0.06, 0.94, s) * box(m.y, 2.05, 2.85, s); float text_ = step(0.45, h2(floor(vec2(h.x * 14.0, h.y * 11.0)))) * step(0.35, fract(h.y * 11.0)) * step(0.12, m.x) * step(m.x, 0.60); c = mix(c, mix(vec3(0.03, 0.035, 0.03), vec3(1.1, 1.0, 0.85), text_ * (1.0 - far) + 0.25 * far), board);
			float pic = box(m.x, 0.66, 0.88, s) * box(m.y, 2.2, 2.7, s); c = mix(c, 0.35 + 0.65 * vec3(h1(b), h1(b + 7.0) * 0.7, h1(b + 13.0) * 0.4), pic);
			float cup = box(h.y, 1.12, 1.22 + 0.45 * step(0.6, h1(floor(h.x / 0.45))), s) * box(fract(h.x / 0.45), 0.15, 0.85, s * 2.0); c = mix(c, mix(vec3(0.62), vec3(0.30, 0.12, 0.05), h1(floor(h.x / 0.45) + 2.0)), cup * 0.9); c = mix(c, brand * 0.8 + 0.03, box(h.y, -1.0, 1.05, s)); c = mix(c, vec3(0.75, 0.70, 0.62), box(h.y, 1.04, 1.12, s)); c += warm * 0.35 * exp(-abs(h.y - 2.0) * 1.6);
		} else { c = goods(vec2(h.x, h.y - 0.1), s, far); c = mix(c, wall, step(2.3, h.y)); c = mix(c, brand + 0.05, box(h.y, 2.55, 3.1, s)); }
	} else { c = kind == 1 ? wall * 0.9 : goods(vec2(h.z + 40.0, h.y - 0.1), s, far); if (h.y > 2.3) c = wall; float fr = box(fract(h.z / 1.7), 0.2, 0.8, s) * box(h.y, 1.3, 2.1, s); if (kind == 1) c = mix(c, 0.2 + 0.5 * vec3(h1(floor(h.z / 1.7) + cell), 0.45, 0.35), fr); }
	c *= mix(1.0, 0.72, deep) * (0.75 + 0.25 * smoothstep(0.0, 1.2, h.y));
	// what stands in the middle of the room
	for (int i = 1; i >= 0; i--) {
		float z = kind == 1 ? 1.1 + float(i) * 1.7 : 1.7 + float(i) * 2.8; float k = z / d.z; if (k > q) continue; vec2 p = vec2(x, o.y) + d.xy * k; if (p.x < 0.2 || p.x > W - 0.2) continue;
		if (kind == 1) {
			float u = p.x / 2.2 + float(i) * 0.5; float id = floor(u) + cell * 17.0 + float(i) * 5.0; float a = (fract(u) - 0.5) * 2.2; float table = box(p.y, 0.70, 0.76, s) * step(abs(a), 0.42) + box(p.y, 0.0, 0.70, s) * step(abs(a), 0.035); c = mix(c, vec3(0.13, 0.08, 0.05), min(1.0, table));
			if (h1(id) > 0.35) { float b = abs(a) - 0.68; float who = sign(a); vec3 shirt = cloth(id * 1.3 + who); float body = torso(vec2(b, p.y - 0.84), s); float head = 1.0 - smoothstep(0.9, 1.0 + s * 8.0, length(vec2(b / 0.095, (p.y - 1.26) / 0.125))); c = mix(c, shirt, body); c = mix(c, vec3(0.36, 0.22, 0.14), head); c = mix(c, vec3(0.03, 0.022, 0.018), head * smoothstep(1.27, 1.31, p.y)); }
			float cord = step(abs(a), 0.008 + s) * step(2.2, p.y); c = mix(c, vec3(0.03), cord * (1.0 - far)); float bulb = 1.0 - smoothstep(0.10, 0.13 + s, length(vec2(a, (p.y - 2.12) * 1.2))); c = mix(c, vec3(3.6, 2.5, 1.35), bulb); c += vec3(0.9, 0.55, 0.25) * 0.10 * exp(-3.0 * length(vec2(a, p.y - 2.12)));
		} else {
			float u = p.x / 3.4 + float(i) * 0.5; float a = (fract(u) - 0.5) * 3.4; if (abs(a) < 1.05 && p.y < 1.55) c = mix(goods(vec2(p.x + float(i) * 9.0, p.y), s, far), vec3(0.65), step(1.49, p.y)) * (0.95 - 0.12 * float(i));
			float id = floor(u) + cell * 13.0 + float(i) * 3.0; float b = a - 1.45 * (h1(id) > 0.5 ? 1.0 : -1.0); if (h1(id + 4.0) > 0.5) { vec3 shirt = cloth(id + 1.0); float body = torso(vec2(b, p.y - 1.22), s); float legs = step(abs(b), 0.14) * step(p.y, 0.95); float head = 1.0 - smoothstep(0.9, 1.0 + s * 8.0, length(vec2(b / 0.095, (p.y - 1.63) / 0.125))); c = mix(c, vec3(0.05, 0.055, 0.08), legs); c = mix(c, shirt, body); c = mix(c, vec3(0.36, 0.22, 0.14), head); c = mix(c, vec3(0.03, 0.022, 0.018), head * smoothstep(1.64, 1.68, p.y)); }
		}
	}
	float fx = abs(fract(o.x / 1.6) - 0.5) * 1.6; float frame = max(1.0 - smoothstep(0.03, 0.03 + s, fx), box(o.y, 2.62, 2.70, s)); frame = max(frame, 1.0 - smoothstep(0.09, 0.09 + s, o.y));
	ALBEDO = mix(vec3(0.016, 0.020, 0.022), vec3(0.030), frame); EMISSION = c * warm * mix(0.62, 1.15, night) * (1.0 - frame); ROUGHNESS = mix(0.07, 0.4, frame); METALLIC = mix(0.0, 0.6, frame); SPECULAR = mix(0.55, 0.5, frame);
}
