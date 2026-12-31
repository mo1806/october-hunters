shader_type spatial;
render_mode cull_disabled;
// The rims of the cars people drive (tools/wheel_fix.gd): the metal of the model itself, no drawn bolts or rings. Traffic keeps car_wheel.gdshader.
#include "car_common.gdshaderinc"
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 col : source_color = vec3(1.0);
uniform float rough = 0.5;
uniform float metal = 0.0;
uniform float nor_on = 0.0;
uniform float radius = 0.31;
uniform float satin = 0.0;
uniform float silver = 0.0;      // the model has its silver rims painted black: how much of that is put right (tools/wheel_fix.gd)
uniform vec4 rim = vec4(0.0);      // chosen colour of the rims, w = 1 when chosen
instance uniform vec2 hub = vec2(0.0);   // which way is out, and how far out the lip stands
void vertex() { cp = VERTEX; scrape = 0.0; }
void fragment() {
	vec3 c = texture(alb, UV).rgb * col; vec3 m = texture(orm, UV).rgb; float d = length(cp.yz) / radius;
	float sat = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)); c = mix(vec3(dot(c, vec3(0.33))), c, smoothstep(0.05, 0.14, sat));   // a faint green or blue in the grey of a model is no colour
	float lum = dot(c, vec3(0.33)); float grey = 1.0 - smoothstep(0.10, 0.30, max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)));
	float lift = silver * grey; c = mix(c, vec3(0.30 + lum * 0.7), lift); lum = mix(lum, 0.30 + lum * 0.7, lift);
	float alloy = smoothstep(0.05, 0.20, lum) * grey;      // bright and colourless: metal. Dark: gloss paint. Coloured: a badge or a painted line
	float r = mix(clamp(m.g * rough, 0.28, 0.75), 0.27 + satin * 0.16, alloy); float me = mix(m.b * metal * 0.6, 0.74 - satin * 0.20, alloy);
	c = mix(c, pow(c, vec3(0.66)) * 0.93, alloy);   // the photographs of the models have the shade drawn in: lifted, or silver looks like lead
	float behind = abs(hub.x) * smoothstep(0.30, 0.34, (hub.y - cp.x * hub.x) / radius) * (1.0 - smoothstep(0.64, 0.67, d));   // drum and shield, deep inside: not the rim
	r = mix(r, 0.11, (1.0 - alloy) * grey * (1.0 - behind) * step(d, 0.85));   // what the car has in black is piano black
	float in_ = rim.w * smoothstep(0.008, 0.05, lum) * grey * (1.0 - behind); c = mix(c, rim.rgb * mix(0.75, 1.10, smoothstep(0.03, 0.6, lum)), in_); float piano = 1.0 - smoothstep(0.11, 0.16, max(rim.r, max(rim.g, rim.b))); r = mix(r, mix(0.24, 0.05, piano), in_); me = mix(me, mix(0.35, 0.0, piano), in_); c *= 1.0 - 0.95 * piano * in_;
	float du = clamp(dirt * 0.7, 0.0, 0.6); c = mix(c, vec3(0.30, 0.25, 0.18), du * 0.45); r = mix(r, 0.85, du); me *= 1.0 - du * 0.5;
	ALBEDO = c; ROUGHNESS = r; METALLIC = me; AO = mix(m.r, 1.0, 0.3) * mix(0.55, 1.0, smoothstep(0.0, 0.10, d)); AO_LIGHT_AFFECT = 0.4;
	if (nor_on > 0.5) NORMAL_MAP = texture(nor, UV).rgb;
	if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL;
}
