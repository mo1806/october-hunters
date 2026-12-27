shader_type spatial;
render_mode cull_disabled;
// Date palm leaflets: dusty green, older fronds drier, light passes through.
uniform vec3 young  = vec3(0.070, 0.100, 0.034);
uniform vec3 tip  = vec3(0.125, 0.150, 0.055);
void fragment() {
	vec3 c = mix(young, tip, UV.x);
	c = mix(c, vec3(0.24, 0.17, 0.085), smoothstep(0.78, 1.0, UV.y));
	ALBEDO = c; ROUGHNESS = 0.62; SPECULAR = 0.35; BACKLIGHT = c * 0.7;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
