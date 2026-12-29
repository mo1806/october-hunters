shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
// The glow on the lamps of a car (visual/lamps.gd). Every square stands at the middle of its lamp and is drawn a little nearer to the eye
// at the same place of the picture, so the curved wing next to it never cuts it; seen from the side or from behind it fades away.
varying vec2 q;
varying flat int kind;
varying flat float see;
void vertex() {
	kind = int(floor((UV.x + 2.0) * 0.25)); q = vec2(UV.x - 4.0 * float(kind), UV.y); see = 1.0;
	vec3 c = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (kind > 0) {
		float d = max(length(c), 0.01); vec3 n = normalize(mat3(MODELVIEW_MATRIX) * NORMAL); see = smoothstep(kind == 2 ? 0.10 : 0.03, 0.40, dot(n, -c / d));
		if (kind == 2) c += normalize(MODELVIEW_MATRIX[0].xyz) * q.x * UV2.x + normalize(MODELVIEW_MATRIX[1].xyz) * q.y * UV2.y;
		else c.xy += q * max(UV2, vec2(d * (kind == 1 ? 0.0011 : 0.0030)));   // far away: never thinner than a dot
		c *= 1.0 - min(kind == 3 ? 0.40 : 0.16, d * 0.4) / d;
	}
	VERTEX = c; NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float d = length(q), k = max(0.0, 1.0 - d), a;
	if (kind == 0) a = k * k * 1.6;
	else if (kind == 1) a = smoothstep(1.0, 0.45, d) * 3.2;
	else if (kind == 2) { vec2 e = smoothstep(vec2(1.0), vec2(0.35), abs(q)); a = sqrt(e.x * e.y) * (0.75 + 0.6 * k); }
	else a = k * k * k * 0.85;
	ALBEDO = COLOR.rgb * COLOR.a * a * see;
}
