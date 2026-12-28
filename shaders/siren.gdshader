shader_type spatial;
void fragment() {
	vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; float side = step(0.0, (inverse(MODEL_MATRIX) * vec4(p, 1.0)).x);
	float beat = step(0.5, fract(TIME * 1.7)); float quick = step(0.35, fract(TIME * 10.0)); float on = mix(1.0 - beat, beat, side) * quick;
	vec3 c = mix(vec3(0.9, 0.02, 0.02), vec3(0.03, 0.12, 1.0), side); ALBEDO = c * 0.35; ROUGHNESS = 0.15; EMISSION = c * (0.15 + 9.0 * on);
}
