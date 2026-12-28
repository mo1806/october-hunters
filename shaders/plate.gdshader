shader_type spatial;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic;
instance uniform float no = 0.0;
void fragment() { vec2 c = vec2(mod(no, 4.0), floor(no / 4.0)); ALBEDO = texture(alb, (UV * 0.996 + 0.002 + c) * vec2(0.25, 0.125)).rgb * 0.42; ROUGHNESS = 0.8; SPECULAR = 0.15; }
