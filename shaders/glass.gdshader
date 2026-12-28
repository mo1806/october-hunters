shader_type spatial;
// Office glazing. UV = metres along the wall and up. Each pane tilts a little and some have blinds.
uniform vec2 pane = vec2(1.4, 1.75);
uniform vec3 body : source_color = vec3(0.10, 0.14, 0.17);
uniform vec3 frame : source_color = vec3(0.10, 0.10, 0.11);
uniform float frame_w = 0.05;
global uniform float night;
uniform float blinds = 0.25;
void fragment() {
	vec2 g = UV / pane; vec2 id = floor(g); vec2 f = min(fract(g), 1.0 - fract(g)) * pane;
	vec2 e = fwidth(UV) + 0.002; vec2 a = 1.0 - smoothstep(vec2(frame_w * 0.5) - e, vec2(frame_w * 0.5) + e, f);
	float fr = max(a.x, a.y);
	float r = fract(sin(dot(id, vec2(41.3, 17.7))) * 4375.5); float q = fract(r * 57.3);
	float bl = step(1.0 - blinds, r) * step(fract(g.y) , 1.0) * step(1.0 - fract(g.y), 0.35 + 0.65 * q);
	vec3 c = mix(body * (0.45 + 0.5 * q), vec3(0.34, 0.32, 0.28), bl * 0.65);
	ALBEDO = mix(c, frame, fr); METALLIC = mix(0.35 * (1.0 - bl), 0.3, fr); SPECULAR = 0.9;
	ROUGHNESS = mix(0.05 + 0.05 * q, 0.42, fr);
	if (night > 0.0) EMISSION = (1.0 - fr) * step(0.55, fract(r * 23.0 + floor(id.y / 2.0) * 0.37)) * mix(vec3(1.0, 0.78, 0.50), vec3(0.80, 0.92, 1.0), q) * (0.12 + 0.45 * fract(r * 311.0)) * night;
	NORMAL_MAP = vec3(0.5 + (r - 0.5) * 0.016 * (1.0 - fr), 0.5 + (q - 0.5) * 0.010 * (1.0 - fr), 1.0);
}
