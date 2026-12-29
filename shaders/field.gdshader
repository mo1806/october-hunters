shader_type spatial;
// Fields of the Nile valley in world metres: long narrow plots, each with its own crop, ridges and a strip of bare earth between them.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void fragment() {
	vec2 m = mat2(vec2(0.985, 0.174), vec2(-0.174, 0.985)) * UV;   // the plots lie a little off north
	float row = floor(m.y / 118.0); float across = m.x + hash(vec2(row, 7.0)) * 40.0;
	vec2 id = vec2(floor(across / 23.0), row); vec2 at = vec2(fract(across / 23.0) * 23.0, fract(m.y / 118.0) * 118.0);
	float h = hash(id + 3.0); float n1 = texture(noise, UV / 41.0).r; float n2 = texture(noise, UV / 6.3).r;
	float l = dot(texture(alb, UV / 1.9).rgb, vec3(0.33));
	vec3 crop = h < 0.45 ? vec3(0.36, 0.70, 0.17) : (h < 0.72 ? vec3(0.50, 0.80, 0.24) : (h < 0.88 ? vec3(0.34, 0.60, 0.30) : vec3(0.78, 0.82, 0.36)));   // clover, young wheat, cabbage, ripening
	vec3 earth = vec3(0.115, 0.082, 0.056);
	float far = fwidth(m.x);
	float ridge = mix(smoothstep(0.15, 0.55, abs(fract(m.x / 0.9) - 0.5) * 2.0), 0.74, clamp(far * 3.0, 0.0, 1.0));   // rows melt together with distance
	float edge = min(min(at.x, 23.0 - at.x), min(at.y, 118.0 - at.y)); float path = (1.0 - smoothstep(0.55, 0.95 + min(far, 0.8), edge)) * (1.0 - smoothstep(0.5, 2.5, far));   // too thin to see from afar
	vec3 c = crop * l * 1.05 * mix(0.8, 1.15, n1) * mix(0.86, 1.1, n2);
	c = mix(earth, c, ridge * (h < 0.72 ? 0.35 : 0.8) + (h < 0.72 ? 0.65 : 0.2));
	ALBEDO = mix(c, earth * 1.35, path * 0.85); ROUGHNESS = 0.95; SPECULAR = 0.15;
	NORMAL_MAP = texture(nor, UV / 1.9).rgb;
}
