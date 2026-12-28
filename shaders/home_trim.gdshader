shader_type spatial;
// Slabs, cornices, tiled roofs, hedges. COLOR = colour, UV2.x: 0 plaster, 1 roof tiles, 2 metal, 3 hedge, 5 stone
uniform sampler2D wall : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying flat float kind;
void vertex() { kind = UV2.x; }
void fragment() {
	int k = int(kind + 0.5); vec3 c = COLOR.rgb; float r = 0.85; vec2 fw = fwidth(UV); float near = 1.0 - smoothstep(0.04, 0.14, max(fw.x, fw.y));
	if (k == 1) { float row = fract(UV.y / 0.34); float col = abs(fract(UV.x / 0.24) - 0.5) * 2.0; c *= (0.80 + 0.35 * texture(noise, floor(UV / vec2(0.24, 0.34)) * 0.137).r) * mix(0.72, (0.45 + 0.55 * sqrt(max(0.0, 1.0 - col * col))) * (0.6 + 0.4 * smoothstep(0.0, 0.2, row)), near); r = 0.8; }
	else if (k == 2) r = 0.45;
	else if (k == 3) { float n = texture(noise, UV * 0.9).r * 0.6 + texture(noise, UV * 3.7).r * 0.7; c *= 0.25 + 1.3 * n * n; r = 0.9; }
	else c *= texture(wall, UV / 2.4).rgb * 1.5 * mix(0.80, 1.05, texture(noise, UV / 7.0).r);
	ALBEDO = c; ROUGHNESS = r; SPECULAR = 0.35;
}
