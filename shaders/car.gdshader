shader_type spatial;
render_mode cull_disabled;
// One shader for every solid part of every car.
#include "car_common.gdshaderinc"
#include "around.gdshaderinc"
varying flat mat3 home;   // view space -> car space
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 col : source_color = vec3(1.0);
uniform vec3 paint : source_color = vec3(1.0);
uniform float paint_on = 0.0;      // 1: `paint` replaces the colour, 2: only where the texture is coloured
uniform float rough = 0.5;
uniform float metal = 0.0;
uniform float coat = 0.0;
uniform float light = 0.0;         // glow of lamps
uniform vec3 light_col : source_color = vec3(1.0);
uniform float nor_on = 0.0;
uniform float gain = 1.6;
uniform float lamp_tex = 0.0;      // 1: only the red part of the picture glows
uniform float van = 0.0;           // minibus file has no windows of its own: draw them
void vertex() { cp = VERTEX; float sc = 0.0; vec3 n = NORMAL; VERTEX = dent(VERTEX, n, sc); NORMAL = n; scrape = sc; home = transpose(mat3(normalize(MODELVIEW_MATRIX[0].xyz), normalize(MODELVIEW_MATRIX[1].xyz), normalize(MODELVIEW_MATRIX[2].xyz))); }
void fragment() {
	vec4 t = texture(alb, UV); vec3 c = t.rgb * col; vec3 m = texture(orm, UV).rgb;
	float r = m.g * rough; float me = m.b * metal; float cc = coat;
	if (paint_on > 0.5 && paint_on < 1.5) c = paint;
	if (paint_on > 3.5) { float l = dot(c, vec3(0.3, 0.5, 0.2)); float s = smoothstep(0.035, 0.16, l) * smoothstep(0.3, 0.7, t.a); c = mix(c, paint * min(l * gain, 1.1), s); cc *= s; }   // a scan of a silver car: keep its light and dark
	else if (paint_on > 2.5) c *= paint;
	else if (paint_on > 1.5) { float mx = max(c.r, max(c.g, c.b)); float mn = min(c.r, min(c.g, c.b)); float s = smoothstep(0.12, 0.38, (mx - mn) / max(mx, 0.001)); c = mix(c, paint * clamp(mx * gain, 0.0, 1.15), s); cc *= s; }
	if (van > 0.5) {
		float side = step(0.0, 1.0); float win = smoothstep(1.13, 1.15, cp.y) * smoothstep(1.66, 1.64, cp.y);
		float post = smoothstep(0.0, 0.02, abs(fract(cp.z / 1.02 + 0.1) - 0.5) - 0.035); float body = smoothstep(-1.93, -1.90, cp.z);
		float g = abs(NORMAL.y) < 0.75 ? win * post : win * step(cp.z, -1.2) ; c = mix(c, vec3(0.012, 0.016, 0.018), g); r = mix(r, 0.06, g);
		float ty = step(cp.y, 0.30) ; c = mix(c, vec3(0.03), ty);
	}
	float low = smoothstep(0.75, 0.15, cp.y); float n = fract(sin(dot(floor(cp.xz * 40.0), vec2(12.9, 78.2))) * 43758.5);
	float du = clamp(dirt * (0.25 + 1.1 * low) * (0.8 + 0.3 * n), 0.0, 0.85);
	c = mix(c, vec3(0.30, 0.25, 0.18), du * 0.75); r = mix(r, 0.9, du); cc *= 1.0 - du;
	float k = smoothstep(0.25, 0.75, scrape + 0.35 * (n - 0.5)); c = mix(c, vec3(0.16, 0.155, 0.15), k * 0.8); r = mix(r, 0.55, k); me = mix(me, 0.7, k); cc *= 1.0 - k;
	if (!FRONT_FACING) { c = vec3(0.045, 0.044, 0.043); r = 0.95; me = 0.0; cc = 0.0; }   // seen from inside: lining, not paint
	vec3 shine = vec3(0.0);
	if (cc > 0.01) {   // the lacquer: what stands around the car hides the sky in it
		float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float f = mix(0.07, 1.0, pow(1.0 - nv, 5.0)); vec4 w = around(cp, home * reflect(-VIEW, NORMAL));
		c *= mix(1.0, mix(0.34, 0.66, nv) * mix(1.5, 1.0, smoothstep(0.02, 0.35, dot(c, vec3(0.3, 0.6, 0.1)))), step(0.5, paint_on)); me = max(me, 0.45 * step(0.5, paint_on)); r = mix(r, 0.26, step(0.5, paint_on));   // metallic paint: deep where it turns away
		shine = w.rgb * w.a * f * cc; c *= 1.0 - 0.45 * f * cc; RADIANCE = vec4(w.rgb, w.a * 0.85 * cc); cc *= 1.0 - w.a;
	}
	ALBEDO = c; ROUGHNESS = clamp(r, 0.04, 1.0); METALLIC = me; CLEARCOAT = cc; CLEARCOAT_ROUGHNESS = 0.04; AO = m.r;
	EMISSION = light_col * light * mix(1.0, smoothstep(0.15, 0.6, (t.r - t.b) / max(t.r, 0.01)), lamp_tex) + shine;
	if (nor_on > 0.5) NORMAL_MAP = texture(nor, UV).rgb;
}
