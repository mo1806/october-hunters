shader_type spatial;
// The club logo, a sticker on the rear window. cp is the place on the car: it bends with the glass when the car is hit.
render_mode blend_mix, cull_back, depth_draw_never, shadows_disabled;
#include "car_common.gdshaderinc"
uniform sampler2D alb : filter_linear_mipmap_anisotropic, repeat_disable;   // red = the whole shape, green = the plane and the words
uniform float red = 0.0;
void vertex() { cp = VERTEX; float sc = 0.0; vec3 n = NORMAL; VERTEX = dent(VERTEX, n, sc); NORMAL = n; scrape = sc; }
void fragment() {
	vec2 t = texture(alb, UV).rg;
	ALBEDO = mix(vec3(0.58), vec3(0.40, 0.002, 0.004), red * clamp(t.g / max(t.r, 0.01), 0.0, 1.0)) * (1.0 - 0.25 * dirt);
	ALPHA = t.r * (1.0 - scrape * 0.6); ROUGHNESS = 0.5; SPECULAR = 0.25;
}
