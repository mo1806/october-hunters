shader_type spatial;
// Cladding made of rectangular tiles in two colours. UV = metres along the wall and up.
uniform vec2 tile = vec2(1.2, 0.8);
uniform vec3 a : source_color = vec3(0.80, 0.77, 0.70);
uniform vec3 b : source_color = vec3(0.45, 0.46, 0.47);
uniform float share = 0.25;
uniform float rise = 0.0;       // more of colour b towards the top
uniform float top = 14.0;
uniform float rough = 0.6;
uniform float metal = 0.0;
uniform float vary = 0.10;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
void fragment() {
	vec2 g = UV / tile; vec2 id = floor(g); vec2 f = min(fract(g), 1.0 - fract(g)) * tile;
	float r = fract(sin(dot(id, vec2(12.99, 78.23))) * 43758.5); float q = fract(r * 91.7);
	float s = clamp(share * mix(1.0, 2.0 * UV.y / top, rise), 0.0, 1.0);
	vec2 e = fwidth(UV); float j = 1.0 - min(smoothstep(0.004, 0.012 + e.x, f.x), smoothstep(0.004, 0.012 + e.y, f.y));
	float n = texture(noise, UV / vec2(11.0, 27.0)).r;
	vec3 c = mix(a, b, step(r, s)) * (1.0 - vary + 2.0 * vary * q) * mix(0.86, 1.06, n);
	ALBEDO = mix(c, c * 0.35, j * 0.8); ROUGHNESS = rough; METALLIC = metal; SPECULAR = 0.4;
}
