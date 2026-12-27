shader_type spatial;
// Desert soil in world metres, two scales so it never looks tiled.
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float tile = 3.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 m = wp.xz;
	float n1 = texture(noise, m / 31.0).r;
	float n2 = texture(noise, m / 7.3).r;
	vec2 b = mat2(vec2(0.71, 0.70), vec2(-0.70, 0.71)) * m / (tile * 1.9);
	float k = smoothstep(0.4, 0.6, n2);
	vec3 c = mix(texture(alb, m / tile).rgb, texture(alb, b).rgb, k);
	c *= tint * mix(0.78, 1.18, n1) * mix(0.9, 1.1, n2);
	ALBEDO = c; ROUGHNESS = 0.96; SPECULAR = 0.2;
	AO = mix(texture(arm, m / tile).r, texture(arm, b).r, k);
	NORMAL_MAP = mix(texture(nor, m / tile).rgb, texture(nor, b).rgb, k);
	NORMAL_MAP_DEPTH = 1.1;
}
