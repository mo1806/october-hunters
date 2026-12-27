shader_type spatial;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float rings = 1.0;
void fragment() {
	vec2 g = vec2(UV.x + 0.5 * mod(floor(UV.y), 2.0), UV.y); vec2 f = fract(g);
	float n = texture(noise, UV * vec2(0.11, 0.07)).r;
	float gap = smoothstep(0.0, 0.18, f.x) * smoothstep(1.0, 0.82, f.x) * smoothstep(0.0, 0.3, f.y);
	ALBEDO = vec3(0.27, 0.205, 0.14) * mix(mix(0.8, 0.30, rings), mix(0.85, 1.1, rings), gap) * mix(0.7, 1.25, n); ROUGHNESS = 0.95; AO = mix(1.0 - 0.6 * rings, 1.0, gap);
}
