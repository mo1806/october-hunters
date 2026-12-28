shader_type spatial;
render_mode cull_disabled;
// Everything inside a car. COLOR = colour, UV2.x = material:
// 0 plastic, 1 leather, 2 cloth, 3 carpet, 4 chrome, 5 piano black, 6 wood, 7 carbon, 8 brushed metal, 9 roof lining, 10 pleated leather, 11 rubber
global uniform float night;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float fill = 0.0; uniform float low = -9.0; uniform float high = -8.0;   // feet are in the shade, the dashboard in the light
varying vec3 pos; varying vec3 nor; varying flat float kind;
void vertex() { pos = VERTEX; nor = NORMAL; kind = UV2.x; }
void fragment() {
	int k = int(kind + 0.5); vec3 a = abs(nor); bool X = a.x > a.y && a.x > a.z; bool Y = !X && a.y > a.z; vec2 p = X ? pos.zy : (Y ? pos.xz : pos.xy);
	vec3 c = COLOR.rgb; float r = 0.72; float m = 0.0; float sp = 0.35; vec2 b = vec2(0.0); float px = max(length(fwidth(p)), 0.00001); float near = 1.0 - smoothstep(0.0006, 0.004, px);
	if (k == 0 || k == 1 || k == 11) { b = (texture(grain, p * (k == 1 ? 17.0 : 30.0)).xy - 0.5) * (k == 1 ? 0.65 : 0.42) * near; r = k == 1 ? 0.50 : 0.66; c *= 0.92 + 0.16 * texture(noise, p * 3.1).r; }
	else if (k == 2) { vec2 w = p * 420.0; float t = sin(w.x) * sin(w.y); c *= 0.94 + 0.18 * t * near + 0.12 * (texture(noise, p * 24.0).r - 0.5); r = 0.95; sp = 0.15; }
	else if (k == 3 || k == 9) { c *= 0.70 + 0.6 * texture(noise, p * (k == 3 ? 40.0 : 26.0)).r; r = 1.0; sp = 0.1; }
	else if (k == 4) { m = 0.95; r = 0.18; }
	else if (k == 5) { r = 0.07; sp = 0.6; }
	else if (k == 6) { float n = texture(noise, vec2(p.x * 1.3, p.y * 9.0)).r; float g = sin((p.y * 210.0 + n * 26.0) + sin(p.x * 23.0) * 2.0); c *= 0.62 + 0.52 * smoothstep(-0.7, 0.8, g) + 0.25 * (texture(noise, p * vec2(14.0, 90.0)).r - 0.5); r = 0.16; sp = 0.55; }
	else if (k == 7) { vec2 w = p / 0.007; float t = step(0.5, fract((floor(w.x) + floor(w.y)) * 0.25)); float s = t > 0.5 ? abs(fract(w.x) - 0.5) : abs(fract(w.y) - 0.5); c *= mix(0.8, (0.45 + 1.1 * t) * (1.1 - s), near); r = 0.20; sp = 0.6; }
	else if (k == 8) { c *= 0.86 + 0.28 * texture(noise, p * vec2(3.0, 160.0)).r; m = 0.75; r = 0.38; }
	else if (k == 10) { float w = Y ? p.x : p.x; float s = abs(fract(w / 0.052) - 0.5) * 2.0; b = vec2((fract(w / 0.052) - 0.5) * 1.1 * pow(s, 3.0), 0.0) * near + (texture(grain, p * 17.0).xy - 0.5) * 0.5 * near; c *= 1.0 - 0.45 * smoothstep(0.86, 1.0, s) * near; r = 0.52; }
	vec3 d = X ? vec3(0.0, b.y, b.x) : (Y ? vec3(b.x, 0.0, b.y) : vec3(b.x, b.y, 0.0)); vec3 n = normalize(normalize(nor) + d);
	NORMAL = normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(n, 0.0))).xyz); if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL;
	float sh = mix(0.34, 1.0, smoothstep(low, high, pos.y)); ALBEDO = c * sh; ROUGHNESS = r; METALLIC = m; SPECULAR = sp; AO = sh; EMISSION = c * sh * fill * (1.0 - 0.93 * night);
}
