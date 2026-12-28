shader_type spatial;
// A printed advert, lit from inside by night.
global uniform float night;
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 times = vec2(1.0);
uniform float turn = 0.0;
void fragment() { vec3 c = texture(pic, UV * times + vec2(turn, 0.0)).rgb; ALBEDO = c; ROUGHNESS = 0.45; SPECULAR = 0.3; EMISSION = c * night * 0.9; }
