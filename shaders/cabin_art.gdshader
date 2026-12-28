shader_type spatial;
render_mode cull_disabled;
// Radio, screens, switches and badges inside a car, from assets/cabin. COLOR.r = own light, COLOR.g = 1: cut out on black
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic;
void fragment() { vec3 c = texture(art, UV).rgb; float l = max(c.r, max(c.g, c.b)); if (COLOR.g > 0.5 && l < 0.035) discard; ALBEDO = c * 0.8; EMISSION = c * c * COLOR.r * 1.6; ROUGHNESS = 0.42; SPECULAR = COLOR.r > 0.8 ? 0.1 : 0.4; METALLIC = COLOR.g * 0.5; }
