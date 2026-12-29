shader_type spatial;
render_mode cull_disabled;
// Date palm leaflets: dusty green, older fronds drier, light passes through.
uniform vec3 young  = vec3(0.070, 0.100, 0.034);
uniform vec3 tip  = vec3(0.125, 0.150, 0.055);
void fragment() {
	vec3 c = mix(young, tip, UV.x);
	c = mix(c, vec3(0.24, 0.17, 0.085), smoothstep(0.78, 1.0, UV.y));
	float far = smoothstep(35.0, 130.0, -VERTEX.z);   // from far the leaflets are thinner than a dot: one calm colour, no glints, lit like a round crown
	c = mix(c, mix(young, tip, 0.45) * 0.92, far * 0.7);
	ALBEDO = c; ROUGHNESS = mix(0.62, 0.95, far); SPECULAR = 0.35 * (1.0 - far); BACKLIGHT = c * 0.7;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL; NORMAL = normalize(mix(n, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, far * 0.55));
}
