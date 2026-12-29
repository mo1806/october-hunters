// PLAIN: phones. Their chips left out the whole painted body with the longer program of update 0.5.1 (seen on a real phone, not on the computer),
// so there it stays word for word the one of 0.5: no finishes of the workshop, no parts that come off, no LEAN. Check: dev/plain_check.py
#if CURRENT_RENDERER == RENDERER_MOBILE
#define PLAIN
#endif
// Dents: each hit pushes nearby body points along the blow; paint is scraped there.
uniform vec4 dent_at[10];    // place in car space, w = radius
uniform vec4 dent_by[10];    // push, w = scrape 0..1
uniform float dirt = 0.25;
uniform float seed = 0.0;
#ifndef PLAIN
// parts that come off (vehicles/loss.gd): front bumper, back bumper, left mirror, right mirror. Up to 1 = hangs, 2 = gone
uniform vec4 parts_lost = vec4(0.0);
uniform vec4 parts_at = vec4(9.0);      // how far out the bumpers begin in front and behind, their upper edge, half width where the mirrors begin
uniform vec4 parts_m = vec4(0.0, 0.0, 9.0, 0.0);   // mirrors: from, to along the car, lower edge
uniform vec2 parts_sag = vec2(1.0);      // the side that hangs
uniform int parts_only = 0;              // the piece on the road: only this part of the car
#endif
varying float scrape;
varying vec3 cp;
#ifndef PLAIN
int part(vec3 v) { return v.y < parts_at.z ? (v.z < -parts_at.x ? 1 : v.z > parts_at.y ? 2 : 0) : (abs(v.x) > parts_at.w && v.y > parts_m.z && v.z > parts_m.x && v.z < parts_m.y) ? (v.x < 0.0 ? 3 : 4) : 0; }
vec3 without(vec3 v, vec3 o) {   // a corner that is no number: the card leaves the whole triangle out
	int p = part(o); const uint no = 0x7fc00000u;
	if (parts_only > 0) return p == parts_only ? v : vec3(uintBitsToFloat(no));
	if (p == 0) return v;
	float l = parts_lost[p - 1]; if (l > 1.5) return vec3(uintBitsToFloat(no));
	if (p < 3 && l > 0.0) { float a = abs(o.z) - (p == 1 ? parts_at.x : parts_at.y); float k = smoothstep(-0.55, 0.85, o.x * parts_sag[p - 1]) * smoothstep(0.0, 0.22, a); v.y -= 0.17 * l * k * smoothstep(parts_at.z, parts_at.z - 0.10, o.y); v.z += (p == 1 ? -0.05 : 0.05) * l * k; }
	return v;
}
#endif
#ifdef PLAIN
vec3 dent(vec3 v, inout vec3 n, inout float sc) {
#else
vec3 dent_(vec3 v, inout vec3 n, inout float sc) {
#endif
	sc = 0.0;
#ifndef PLAIN
	if (dent_at[0].w <= 0.0) return v;   // the first hit takes the first place
#endif
	vec3 o = v;
	for (int i = 0; i < 10; i++) {
		float r = dent_at[i].w; if (r <= 0.0) continue;
		vec3 d = o - dent_at[i].xyz; float k = clamp(1.0 - length(d) / r, 0.0, 1.0); k = k * k * (3.0 - 2.0 * k);
		// crumple: sheet metal folds instead of sinking evenly
		float f = 0.80 + 0.30 * sin(o.x * 17.0 + seed) * sin(o.y * 23.0) * sin(o.z * 14.0 + 1.7);
		v += dent_by[i].xyz * k * f; n = normalize(n + d / r * k * length(dent_by[i].xyz) * 1.6 + 0.5 * k * length(dent_by[i].xyz) * vec3(cos(o.x * 17.0 + seed), cos(o.y * 23.0), cos(o.z * 14.0 + 1.7)));
		sc = max(sc, k * dent_by[i].w);
	}
	return v;
}
#ifndef PLAIN
vec3 dent(vec3 v, inout vec3 n, inout float sc) { vec3 o = v; v = dent_(v, n, sc); return parts_lost == vec4(0.0) && parts_only == 0 ? v : without(v, o); }
#endif
