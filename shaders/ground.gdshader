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
#ifndef LEAN
	vec2 b = mat2(vec2(0.71, 0.70), vec2(-0.70, 0.71)) * m / (tile * 1.9);
	float k = smoothstep(0.4, 0.6, n2);
#endif
#ifdef LEAN
	ALBEDO = texture(alb, m / tile).rgb * tint * mix(0.74, 1.22, n1) * mix(0.86, 1.12, n2); ROUGHNESS = 0.96; SPECULAR = 0.2; NORMAL_MAP = texture(nor, m / tile).rgb; NORMAL_MAP_DEPTH = 1.1;
#else
	bool close = -VERTEX.z < 60.0; vec2 dx = dFdx(m) / tile; vec2 dy = dFdy(m) / tile; vec2 u = m / tile;
	if (k > 0.5) { u = b; dx = mat2(vec2(0.71, 0.70), vec2(-0.70, 0.71)) * dx / 1.9; dy = mat2(vec2(0.71, 0.70), vec2(-0.70, 0.71)) * dy / 1.9; }   // the two scales meet on the noise line
	vec3 c = textureGrad(alb, u, dx, dy).rgb;
	c *= tint * mix(0.78, 1.18, n1) * mix(0.9, 1.1, n2);
	ALBEDO = c; ROUGHNESS = 0.96; SPECULAR = 0.2;
	AO = 1.0; NORMAL_MAP = vec3(0.5, 0.5, 1.0);
	if (close) { AO = textureGrad(arm, u, dx, dy).r; NORMAL_MAP = textureGrad(nor, u, dx, dy).rgb; }
	NORMAL_MAP_DEPTH = 1.1;
#endif
}
