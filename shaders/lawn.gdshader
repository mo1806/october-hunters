shader_type spatial;
// Watered grass with dry and bare patches, in world metres.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
void fragment() {
	vec2 m = UV; float n1 = texture(noise, m / 37.0).r; float n2 = texture(noise, m / 5.1).r; float n3 = texture(noise, m / 1.3).r;
	vec3 g = mix(texture(alb, m / 1.9).rgb, texture(alb, m.yx / 2.7 + 0.37).rgb, smoothstep(0.4, 0.6, n2));
	float l = dot(g, vec3(0.33)); g = mix(vec3(0.62, 0.86, 0.30), vec3(0.95, 0.88, 0.50), smoothstep(0.40, 0.68, n1 * 0.6 + n2 * 0.4)) * l * 1.15 * mix(0.75, 1.2, n3);
	float bare = smoothstep(0.62, 0.72, n2 * 0.6 + n1 * 0.4);
	ALBEDO = mix(g, texture(soil, m / 2.6).rgb, bare); ROUGHNESS = 0.94; SPECULAR = 0.2;
	NORMAL_MAP = texture(nor, m / 1.9).rgb;
}
