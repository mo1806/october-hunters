shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// A baked person. INSTANCE_CUSTOM: phase, metres to stroll (0 = stands), speed.
uniform sampler2D alb : source_color, filter_linear_mipmap;
uniform float hair = 0.0;
vec3 swing(vec3 v, vec3 o, float a) { float c = cos(a); float s = sin(a); v -= o; return o + vec3(v.x, c * v.y - s * v.z, s * v.y + c * v.z); }
void vertex() {
	float len = INSTANCE_CUSTOM.y;
	if (len > 0.1) {
		float go = TIME * INSTANCE_CUSTOM.z + INSTANCE_CUSTOM.x * 97.0; float lap = mod(go, 2.0 * len); float back = step(len, lap); float along = back > 0.5 ? 2.0 * len - lap : lap;
		float st = sin(go * 4.3); float side = sign(VERTEX.x); float leg = smoothstep(0.98, 0.80, VERTEX.y);
		float arm = smoothstep(0.19, 0.24, abs(VERTEX.x)) * smoothstep(0.62, 0.70, VERTEX.y) * smoothstep(1.50, 1.38, VERTEX.y);
		if (arm > 0.01) VERTEX = swing(VERTEX, vec3(0.0, 1.40, 0.0), -0.42 * st * side * arm);
		else if (leg > 0.0) { float a = 0.46 * st * side; VERTEX = swing(VERTEX, vec3(0.0, 0.92, 0.0), a * leg); float knee = smoothstep(0.52, 0.38, VERTEX.y) * max(0.0, cos(go * 4.3) * side); VERTEX = swing(VERTEX, vec3(0.0, 0.48, 0.92 * 0.0), knee * 0.5); }
		VERTEX.y += 0.022 * abs(cos(go * 4.3)) - 0.02;
		if (back > 0.5) { VERTEX.xz = -VERTEX.xz; NORMAL.xz = -NORMAL.xz; }
		VERTEX.z += along - len * 0.5;
	} else { float s = sin(TIME * 0.7 + INSTANCE_CUSTOM.x * 40.0); VERTEX.x += s * 0.018 * smoothstep(0.3, 1.6, VERTEX.y); }
}
void fragment() { vec4 c = texture(alb, UV); ALBEDO = c.rgb; ROUGHNESS = 0.85; SPECULAR = 0.25; if (hair > 0.5) { ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.35; } if (!FRONT_FACING) NORMAL = -NORMAL; }
