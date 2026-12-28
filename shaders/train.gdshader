shader_type spatial;
// Monorail car: white body, black glass, the drawing on its sides. Nose at -z when `nose` is 1.
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
global uniform float night;
uniform float nose = 1.0;
uniform vec3 lamp = vec3(1.0);
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float t = p.z + 7.4; float wide = t < 1.5 ? sqrt(max(0.0, 1.0 - pow(1.0 - t / 1.5, 2.2))) : 1.0; float ax = abs(p.x);
	vec3 c = vec3(0.80, 0.81, 0.82); float r = 0.32; float g = 0.0;
	float e = fwidth(p.y) + 0.004;
	bool head = nose > 0.5 && t < 6.0;
	if (head) g = step(ax, 1.18 * wide) * smoothstep(0.80 - e, 0.80 + e, p.y) * step(t, 4.3 + 0.35 * (1.0 - ax));
	float low = head ? mix(0.42, 0.86, smoothstep(1.6, 4.6, t)) : 0.86; float side = step(1.33, ax) * smoothstep(low - e, low + e, p.y) * (1.0 - smoothstep(2.26 - e, 2.26 + e, p.y));
	if (head) side *= step(1.75 + (p.y - 0.42) * 1.05, t);
	float bay = abs(fract(p.z / 1.66 + 0.5) - 0.5) * 1.66;
	g = max(g, side); c = mix(c, vec3(0.006, 0.007, 0.009), g); r = mix(r, 0.06, g);
	c += side * vec3(0.035) * (1.0 - smoothstep(0.03, 0.05, bay));   // posts between the panes
	float door = min(abs(abs(p.z + 0.4) - 1.9), abs(abs(p.z + 0.4) - 3.2)); if (ax > 1.33 && p.y > -0.55 && p.y < 2.3) c *= 1.0 - 0.75 * (1.0 - smoothstep(0.012, 0.030, door)) * (1.0 - g);
	if (ax < 0.56 && p.y < 0.2 && (t > 2.0 || nose < 0.5)) { c = vec3(0.02); r = 0.9; }   // the slot the beam runs through
	if (p.y < -1.1) c *= 0.35;
	if (ax > 1.2) { vec2 u = vec2((p.z + 2.6) / 7.6, 1.0 - (p.y + 0.95) / 2.85); if (u.x > 0.0 && u.x < 1.0 && u.y > 0.0 && u.y < 1.0) { vec4 q = texture(art, u); c = mix(c, q.rgb, q.a); r = mix(r, 0.35, q.a); } }
	if (head && t < 1.6 && p.y > 0.62 && p.y < 0.78 && ax > 0.72 * wide && ax < 1.08 * wide) { c = lamp * 0.6; EMISSION = lamp * 3.0; }
	EMISSION += side * night * vec3(0.95, 0.92, 0.80) * 0.7 * smoothstep(0.03, 0.05, bay);
	ALBEDO = c; ROUGHNESS = r; SPECULAR = 0.5; CLEARCOAT = 0.6 * (1.0 - g); CLEARCOAT_ROUGHNESS = 0.08;
}
