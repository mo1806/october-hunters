shader_type spatial;
render_mode cull_disabled;
// Railings. UV = metres along and up from the slab, UV2 = (kind, height): 0 iron bars, 1 stone balusters, 2 glass, 3 washing lines, 4 lattice
varying flat vec2 kh;
void vertex() { kh = UV2; }
float h11(float p) { p = fract(p * 0.1031); p *= p + 33.33; return fract(p * p * 2.0); }
void fragment() {
	int k = int(kh.x + 0.5); float H = kh.y; vec2 p = UV; vec2 fw = fwidth(UV); float px = max(fw.x, 0.001); vec3 c = COLOR.rgb; bool on = false; float r = 0.5;
	float lod = exp2(max(0.0, ceil(log2(px / 0.035))));   // farther away: fewer, thicker bars, so they do not flicker
	if (k == 0) { float s = 0.13 * lod; on = abs(fract(p.x / s) - 0.5) * s < 0.011 * lod || p.y > H - max(0.05, fw.y) || abs(p.y - 0.10) < max(0.02, fw.y * 0.5) || abs(p.y - H + 0.22) < 0.014; }
	else if (k == 1) { float s = 0.26 * lod; float y = clamp((p.y - 0.10) / (H - 0.24), 0.0, 1.0); float w = (0.040 + 0.055 * pow(sin(y * 3.14159 * 0.8 + 0.45), 2.0)) * lod; float d = abs(fract(p.x / s) - 0.5) * s; on = d < w || p.y > H - 0.14 || p.y < 0.10; c *= p.y > H - 0.14 || p.y < 0.10 ? 1.0 : mix(1.0, 0.45, d / w); r = 0.85; }
	else if (k == 2) { on = true; c = vec3(0.10, 0.16, 0.17) * (0.8 + 0.4 * p.y / H); r = 0.05; if (p.y > H - 0.05 || abs(fract(p.x / 1.2) - 0.5) > 0.48) { c = vec3(0.45); r = 0.35; } }
	else if (k == 3) { float i = floor(p.x / 0.5); float q = h11(i + floor(COLOR.r * 97.0)); float drop = 0.35 + 0.6 * q; on = q > 0.25 && abs(fract(p.x / 0.5) - 0.5) < 0.38 && p.y > H - drop; c = 0.06 + 0.6 * (0.5 + 0.5 * cos(6.28 * (q * 3.7 + vec3(0.0, 0.33, 0.67)))); if (q > 0.7) c = vec3(0.75); c *= 0.75 + 0.25 * sin(p.x * 31.0); r = 0.95; on = on || p.y > H - 0.02; }
	else { vec2 q = vec2(p.x + p.y, p.x - p.y) / (0.22 * lod); on = min(abs(fract(q.x) - 0.5), abs(fract(q.y) - 0.5)) < 0.16 || p.y > H - 0.08 || p.y < 0.06; r = 0.85; }
	if (!on) discard;
	ALBEDO = c; ROUGHNESS = r; SPECULAR = k == 2 ? 0.8 : 0.4; if (!FRONT_FACING) NORMAL = -NORMAL;
}
