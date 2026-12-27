shader_type spatial;
// Precast kerb stones, 1 m each, dusty. UV.x = metres along the profile, UV.y = metres along the road.
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
void fragment() {
	float r = fract(sin(floor(UV.y) * 12.99) * 43758.5); float e = fwidth(UV.y);
	float j = 1.0 - smoothstep(0.006, 0.016 + e, min(fract(UV.y), 1.0 - fract(UV.y)));
	float n = texture(noise, UV / vec2(1.3, 7.0)).r;
	vec3 c = texture(alb, UV / 1.1 + r).rgb * vec3(1.05, 0.99, 0.86) * (0.82 + 0.3 * r) * mix(0.72, 1.12, n);
	ALBEDO = mix(c, c * 0.3, j * 0.85); ROUGHNESS = 0.93; SPECULAR = 0.3;
	NORMAL_MAP = texture(nor, UV / 1.1 + r).rgb;
}
