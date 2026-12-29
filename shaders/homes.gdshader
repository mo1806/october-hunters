shader_type spatial;
// House walls. UV = metres along the wall (3.4 per bay) and up, UV2 = (kind of bay, look of the house + 10 x floors), COLOR = plaster.
// Kinds: 0 window, 1 balcony door, 2 blank, 3 stair strip, 4 shop on the ground floor, 5 stone with window, 6 wood, 7 big glass, 8 arched door.
// Looks: 0 town, 1 Khamayel, 2 modern, 3 stone villa, 4 classic, 5 public block, 6 modern flats. Windows are set back: the eye sees the sides of the opening.
uniform sampler2D wall : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
global uniform float night;
const float FH = 3.2; const float BAY = 3.4;
varying flat vec2 kl;
varying vec3 up_v;
void vertex() { kl = UV2; up_v = (MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; }
float h21(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float hole(vec2 p, vec2 h, bool arch) {
	float b = max(abs(p.x) - h.x, abs(p.y) - h.y);
	if (arch && p.y > h.y - h.x) b = max(length(vec2(p.x, p.y - h.y + h.x)) - h.x, abs(p.x) - h.x);
	return b;
}
void fragment() {
	int k = int(kl.x + 0.5); int fl = int(kl.y + 0.5); int s = fl % 10; fl /= 10;
	vec2 g = UV / vec2(BAY, FH); vec2 id = floor(g); vec2 p = (fract(g) - 0.5) * vec2(BAY, FH); float r = h21(id + 0.5); float house = h21(vec2(floor(UV.x / 340.0), 3.0));
	vec2 fw = fwidth(UV); float px = max(fw.x, fw.y) + 0.0005; float near = 1.0 - smoothstep(0.03, 0.11, px);
	vec2 h = vec2(0.62, 0.74); float cy = 0.05; bool arch = false; float dep = 0.17; vec3 fr = vec3(0.62, 0.60, 0.56); float trim = 0.0;
	if (s == 1) { h = vec2(0.58, 0.78); fr = vec3(0.10, 0.06, 0.035); trim = 0.12; }
	else if (s == 2) { h = vec2(1.10, 0.95); fr = vec3(0.025); dep = 0.22; }
	else if (s == 3) { h = vec2(0.92, 0.95); fr = vec3(0.03); dep = 0.22; }
	else if (s == 4) { h = vec2(0.60, 0.92); fr = vec3(0.16, 0.08, 0.04); trim = 0.16; arch = house > 0.35 && id.y > 0.5; }
	else if (s == 5) { h = vec2(0.66, 0.62); fr = vec3(0.55, 0.55, 0.53); }
	else if (s == 6) { h = vec2(0.80, 0.86); fr = vec3(0.035); }
	else { h = vec2(0.55 + house * 0.25, 0.68); fr = mix(vec3(0.62), vec3(0.14, 0.08, 0.05), step(0.5, house)); }
	if (k == 1 || k == 8) { h = vec2(s == 2 || s == 3 || s == 6 ? 1.35 : 1.02, 1.17); cy = -0.42; arch = k == 8; }
	else if (k == 3) { h = vec2(0.42, FH); cy = 0.0; dep = 0.12; }
	else if (k == 7) { h = vec2(1.56, 1.32); cy = -0.10; }
	else if (k == 4 && id.y < 0.5) { h = vec2(1.52, 1.18); cy = -0.40; fr = vec3(0.05); trim = 0.0; }
	bool open = k != 2 && k != 6 && !(k == 3 && id.y < 0.5) && id.y >= 0.0 && (int(id.y) < fl || k == 3);
	p.y -= cy; vec3 V = VIEW; vec3 up = normalize(up_v); vec3 rt = normalize(cross(up, NORMAL)); float vz = max(dot(V, NORMAL), 0.14);
	vec2 q = p - vec2(dot(V, rt), dot(V, up)) / vz * dep * near; float dp = open ? hole(p, h, arch) : 9.0; float dq = open ? hole(q, h, arch) : 9.0;
	// plaster
	float grime = texture(noise, UV / vec2(9.0, 23.0)).r; vec3 base = COLOR.rgb; vec3 tex = texture(wall, UV / 3.0).rgb; vec3 n = texture(wall_n, UV / 3.0).rgb; float ro = 0.88; float y = UV.y;
	float lum = dot(base, vec3(0.33));
	if (k == 5) {   // stone slabs
		vec2 b = vec2(UV.x / 0.90 + floor(y / 0.45) * 0.5, y / 0.45); vec2 c = abs(fract(b) - 0.5); float gap = max(smoothstep(0.5 - 0.012 - fw.x, 0.5 - 0.006, c.x), smoothstep(0.5 - 0.024 - fw.y * 2.0, 0.5 - 0.012, c.y));
		base *= 0.80 + 0.36 * h21(floor(b)); base *= 1.0 - 0.45 * gap * near; ro = 0.7;
	} else if (k == 6) {   // wood
		float b = UV.y / 0.14; base = vec3(0.30, 0.145, 0.065) * (0.75 + 0.5 * h21(vec2(floor(b), 7.0))) * (1.0 - 0.6 * near * smoothstep(0.38, 0.5, abs(fract(b) - 0.5))); tex = vec3(0.62); ro = 0.55; n = vec3(0.5, 0.5, 1.0);
	} else if (s == 1) {
		if (id.y < 0.5) base = mix(base, vec3(0.62, 0.38, 0.24), 0.55);
		base = mix(base, vec3(0.93, 0.86, 0.73), 1.0 - smoothstep(0.11, 0.11 + px, abs(fract(g.y + 0.5) - 0.5) * FH));
	} else if (s == 4) {
		if (id.y < 0.5) { float b = fract(y / 0.55); base *= 0.90 - 0.30 * near * (1.0 - smoothstep(0.03, 0.06 + fw.y, b)); }
		base = mix(base, base * 1.16, 1.0 - smoothstep(0.10, 0.10 + px, abs(fract(g.y + 0.5) - 0.5) * FH));
	} else if (s == 5) {
		float c = step(0.55, h21(vec2(id.x, 2.0) + floor(house * 9.0))); base = mix(base, vec3(0.70, 0.45, 0.28), c * 0.75 * step(0.3, house));
		base *= 1.0 - 0.25 * near * (1.0 - smoothstep(0.02, 0.03 + px, abs(fract(g.y + 0.5) - 0.5) * FH));
	} else if (s == 7) {   // bare brick: courses, then the concrete frame of slabs and columns
		vec2 b = vec2(UV.x / 0.25 + floor(y / 0.085) * 0.5, y / 0.085); vec2 e = abs(fract(b) - 0.5); float gap = max(smoothstep(0.44, 0.48, e.x), smoothstep(0.36, 0.44, e.y)); float n2 = 1.0 - smoothstep(0.008, 0.035, px);
		base *= 0.92 + 0.22 * (h21(floor(b)) - 0.5) * n2; base = mix(base, vec3(0.44, 0.39, 0.34), gap * 0.6 * n2);
		float fr_ = max(1.0 - smoothstep(0.15, 0.15 + px, abs(fract(g.y + 0.5) - 0.5) * FH), 1.0 - smoothstep(0.14, 0.14 + px, abs(fract(g.x + 0.5) - 0.5) * BAY)); base = mix(base, vec3(0.40, 0.385, 0.36), fr_);
	} else if (s == 0) base *= 1.0 - 0.22 * (1.0 - smoothstep(0.04, 0.05 + px, abs(fract(g.y + 0.5) - 0.5) * FH));
	if (s != 2 && s != 3 && k != 6) base *= mix(0.70, 1.0, smoothstep(0.0, 0.9, y));
	base *= mix(0.80, 1.0, smoothstep(0.0, 2.6, y));   // less sky reaches the foot of a wall
	if (k == 1 || k == 8) base *= mix(1.0, 0.74, smoothstep(0.35, 0.95, fract(g.y)));   // and the wall under the balcony above
	float streak = texture(noise, vec2(UV.x / 1.3, y / 14.0)).r; float under = open ? (1.0 - smoothstep(h.x, h.x + 0.15, abs(p.x))) * (1.0 - smoothstep(0.0, 1.1, -h.y - p.y)) * step(p.y, -h.y) : 0.0;
	vec3 c = tex * base * 1.5 * mix(s == 2 || s == 3 ? 0.90 : 0.74, 1.06, grime); c *= 1.0 - under * streak * 0.34;
	if (trim > 0.0 && k != 3) { float t = 1.0 - smoothstep(trim, trim + px, dp); c = mix(c, tex * vec3(0.95, 0.89, 0.78) * 1.5, t); c *= 1.0 - 0.35 * near * (1.0 - smoothstep(0.0, 0.02 + px, abs(dp - trim))); }
	if (s != 2 && open && k != 1 && k != 8 && k != 4) c *= 1.0 + 0.16 * step(abs(p.x), h.x + 0.1) * step(abs(p.y + h.y + 0.05), 0.05);   // sill
	if (k == 4 && id.y < 0.5 && p.y > h.y + 0.05 && p.y < h.y + 0.62) { c = 0.5 * (0.5 + 0.5 * cos(6.28 * (h21(vec2(id.x, 9.0)) + vec3(0.0, 0.33, 0.67)))) + 0.03; ro = 0.4; c = mix(c, vec3(0.8), step(abs(p.y - h.y - 0.34), 0.11) * step(abs(p.x), 0.8) * step(0.35, fract(p.x * 3.7 + r))); }
	// the opening
	float inw = 1.0 - smoothstep(-px * 0.5, px * 0.5, dp); float side = smoothstep(-0.004 - px * 0.3, 0.004 + px * 0.3, dq);
	vec3 rev = c * (q.y > h.y ? 0.34 : (q.y < -h.y ? 0.95 : 0.60));
	float fw_ = 0.055; float bar = min(-dq, abs(q.x)); if (h.x > 1.2) bar = min(bar, abs(abs(q.x) - h.x * 0.5)); if (k == 3) bar = min(bar, abs(fract(y / 0.8) - 0.5) * 0.8);
	float frm = 1.0 - smoothstep(fw_ - px * 0.5, fw_ + px * 0.5, bar);
	vec3 gl = mix(vec3(0.018, 0.024, 0.030), vec3(0.055, 0.065, 0.075), r); float gr = 0.06 + 0.05 * r; float sp = 0.9;
	if (k != 3 && k != 4 && s != 2) {
		float cur = step(0.45, r) * step(abs(fract(r * 7.0)) * h.x, abs(q.x)); vec3 cc = mix(vec3(0.42, 0.38, 0.30), vec3(0.26, 0.17, 0.12), step(0.75, r)); cc = mix(cc, mix(vec3(.08,.18,.22),vec3(.36,.116,.08),step(.5,fract(r*53.))),step(.61,fract(r*21.))); gl = mix(gl, cc * (0.55 + 0.20 * sin(q.x * 42.0) * near), cur * 0.8);
		float down = fract(r * 13.0); bool shut = k != 8 && (s == 5 || s == 0 || s == 1 || s == 4);   // wooden and metal blinds, half down on many
		if (shut && down > 0.5 && q.y > h.y - (down - 0.5) * 4.4 * h.y) { vec3 sc = house < 0.33 ? vec3(0.10, 0.17, 0.11) : (house < 0.66 ? vec3(0.24, 0.13, 0.07) : vec3(0.52, 0.50, 0.45)); gl = sc * (1.0 - 0.4 * near * smoothstep(0.25, 0.5, abs(fract(q.y / 0.07) - 0.5))); gr = 0.6; sp = 0.4; frm *= 0.4; }
	} else if (k == 4 && id.y < 0.5) gl = mix(vec3(0.02), vec3(0.30, 0.25, 0.16), step(0.5, r) * (0.4 + 0.6 * texture(noise, UV * 0.9).r));
	vec3 inn = mix(gl, fr, frm); float ir = mix(gr, 0.4, frm);
	inn = mix(inn, rev, side); ir = mix(ir, 0.88, side);
	inn *= 1.0 - 0.45 * near * (1.0 - side) * smoothstep(0.30, 0.0, h.y - q.y);   // the lintel's shade
	ALBEDO = mix(c, inn, inw); ROUGHNESS = mix(ro, ir, inw); SPECULAR = mix(0.35, mix(sp, 0.4, max(frm, side)), inw);
	if (night > 0.0) {
		float shop = float(k == 4 && id.y < 0.5); float on = max(shop, step(0.62, fract(r * 31.7 + house * 3.1))) * float(open); vec3 lc = mix(vec3(1.0, 0.60, 0.26), vec3(0.80, 0.90, 1.0), step(0.78, fract(r * 77.0)));
		EMISSION = inw * (1.0 - side) * (1.0 - frm) * on * lc * (0.25 + 0.75 * fract(r * 191.0) + shop * 0.7) * (gr > 0.5 ? 0.12 : 0.70) * night;
	}
	NORMAL_MAP = mix(n, vec3(0.5 + (r - 0.5) * 0.012, 0.5, 1.0), inw);
}
