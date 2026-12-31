shader_type spatial;
render_mode cull_disabled;
// Inside the lamps of the 340i and the M3 (visual/bmw_lamps.gd). In front: rings open at the top and a line towards the grille in the chosen colour, in a black housing; behind: red bars.
#include "car_common.gdshaderinc"
global uniform float night;
uniform vec3 front = vec3(0.88, 0.95, 1.0);
uniform vec4 rings = vec4(0.5695, 0.625, 0.698, 0.640);   // the middles of both: across, up
uniform bool housing = false;     // the chrome of the car: black where it is inside a headlamp
uniform int pipe = 0;             // the exhaust, which is of the same chrome
uniform float light = 0.12;       // the brake
void vertex() { cp = VERTEX; float sc = 0.0; vec3 n = NORMAL; VERTEX = dent(VERTEX, n, sc); NORMAL = n; scrape = sc; }
void fragment() {
	float ahead = step(cp.z, 0.0); float x = abs(cp.x); float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0); vec3 glow = front * (1.7 + night * 1.8);
	if (housing) {
		float in_ = ahead * step(cp.z, -1.78) * step(0.425, x) * step(0.55, cp.y) * step(cp.y, 0.735);
		float line = in_ * step(x, rings.x - 0.045) * smoothstep(rings.y - 0.012, rings.y - 0.010, cp.y) * (1.0 - smoothstep(rings.y - 0.002, rings.y, cp.y));
		vec2 q = x < (rings.x + rings.z) * 0.5 ? rings.xy : rings.zw; float eye = in_ * (1.0 - smoothstep(0.030, 0.034, length(vec2(x, cp.y) - q)));   // the lens in the middle stays bright
		float dark = in_ * (1.0 - eye);
		ALBEDO = mix(vec3(0.75, 0.76, 0.78), vec3(0.012, 0.012, 0.014), dark); METALLIC = mix(0.95, 0.15, dark); ROUGHNESS = mix(0.15, 0.22, dark); EMISSION = glow * line;
		if (pipe > 0 && cp.z > 1.95 && cp.y < 0.39 && x < 0.53) {
			float burn = smoothstep(2.17, 2.29, cp.z);
			if (pipe == 1) { ALBEDO = vec3(0.006); METALLIC = 0.0; ROUGHNESS = 0.08; }
			else if (pipe == 2) { ALBEDO = mix(vec3(0.55, 0.42, 0.33), mix(vec3(0.42, 0.18, 0.55), vec3(0.05, 0.22, 0.75), smoothstep(0.35, 0.85, burn)), smoothstep(0.05, 0.45, burn)); METALLIC = 0.9; ROUGHNESS = 0.2; }
			else { ALBEDO = vec3(0.85, 0.52, 0.12); METALLIC = 0.95; ROUGHNESS = 0.16; }
		}
	} else {
		vec2 q = x < (rings.x + rings.z) * 0.5 ? rings.xy : rings.zw; vec2 d = vec2(x, cp.y) - q; float r = length(d);
		float ring = step(0.038, r) * step(r, 0.080) * (1.0 - smoothstep(0.026, 0.030, d.y));   // open at the top
		float lit = mix(1.0, ring, ahead); vec3 red = vec3(1.0, 0.012, 0.006) * (0.75 + night * 1.1 + light * 1.7);
		ALBEDO = mix(vec3(0.03), mix(vec3(0.20, 0.004, 0.003), front * 0.6, ahead), lit); ROUGHNESS = 0.25; METALLIC = 0.0;
		EMISSION = mix(red, glow, ahead) * (0.80 + 0.35 * edge) * lit;
	}
	ALBEDO = mix(ALBEDO, vec3(0.30, 0.25, 0.18), dirt * 0.15); EMISSION *= 1.0 - scrape;
}
