shader_type spatial;
// The back of an advert: a plain colour that is lit from inside by night.
global uniform float night;
uniform vec3 col : source_color = vec3(0.5);
void fragment() { ALBEDO = col; ROUGHNESS = 0.42; EMISSION = col * night * 1.1; }
