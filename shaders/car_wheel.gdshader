shader_type spatial;
render_mode cull_disabled;
// Wheels: like the car shader, but tyre rubber is known by its distance from the hub, because some model files leave it white.
#include "car_common.gdshaderinc"
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 col : source_color = vec3(1.0);
uniform float rough = 0.5;
uniform float metal = 0.0;
uniform float nor_on = 0.0;
uniform float tyre = 0.0;
uniform float radius = 0.31;
uniform float light = 0.0;
uniform vec4 rim = vec4(0.0);      // chosen colour of the rims, w = 1 when chosen
void vertex() { cp = VERTEX; scrape = 0.0; }
void fragment() {
	vec3 c = texture(alb, UV).rgb * col; vec3 m = texture(orm, UV).rgb; float r = m.g * rough; float me = m.b * metal; float d = length(cp.yz) / radius;
	float in_ = rim.w * (1.0 - smoothstep(0.66, 0.70, d)) * smoothstep(0.008, 0.05, dot(c, vec3(0.33))); c = mix(c, rim.rgb * mix(0.75, 1.15, smoothstep(0.03, 0.6, dot(c, vec3(0.33)))), in_); r = mix(r, 0.26, in_); me = mix(me, 0.30, in_);
	float t = tyre * smoothstep(0.68, 0.70, d); c = mix(min(c, vec3(mix(1.0, 0.50, tyre))), vec3(0.022), t); r = mix(max(r, 0.22 * tyre), 0.88, t); me *= 1.0 - t;
	float du = clamp(dirt * 0.7, 0.0, 0.6); c = mix(c, vec3(0.30, 0.25, 0.18), du * 0.55); r = mix(r, 0.9, du);
	ALBEDO = c; ROUGHNESS = clamp(r, 0.05, 1.0); METALLIC = me; AO = m.r;
	if (nor_on > 0.5) NORMAL_MAP = texture(nor, UV).rgb;
	if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL;   // some files have the tyre inside out
}
