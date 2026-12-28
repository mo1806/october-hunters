shader_type spatial;
// Slow brown-green canal water: small ripples from noise, reeds and dirt near nothing, sky in the reflection.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hgt(vec2 p) { return texture(noise, p / 9.0 + TIME * vec2(0.004, 0.002)).r + 0.5 * texture(noise, p / 3.1 - TIME * vec2(0.006, 0.003)).r; }
void fragment() {
	float n = texture(noise, wp.xz / 47.0).r; vec2 p = wp.xz; float far = smoothstep(120.0, 20.0, -VERTEX.z);
	vec2 g = vec2(hgt(p + vec2(0.2, 0.0)) - hgt(p), hgt(p + vec2(0.0, 0.2)) - hgt(p)) * far;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-g.x * 1.2, 1.0, -g.y * 1.2)), 0.0)).xyz);
	float weed = smoothstep(0.60, 0.70, n); ALBEDO = mix(vec3(0.030, 0.040, 0.022), vec3(0.055, 0.10, 0.018), weed); ROUGHNESS = mix(0.07, 0.8, weed); SPECULAR = 0.5;
}
