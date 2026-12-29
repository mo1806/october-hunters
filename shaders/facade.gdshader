shader_type spatial;
// Plaster walls with recessed windows. UV = metres along the wall and up.
uniform sampler2D wall : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.86, 0.76, 0.60);
uniform float floor_h = 3.3;
uniform float bay = 3.4;
uniform vec2 win = vec2(0.5, 0.52);
uniform float glass = 0.0;
global uniform float night;
void fragment() {
	vec2 g = UV / vec2(bay, floor_h); vec2 id = floor(g); vec2 f = fract(g) - 0.5;
	vec2 w = mix(win, vec2(0.95, 0.90), glass) * 0.5;
	vec2 e = fwidth(g) + 0.004;
	vec2 in2 = 1.0 - smoothstep(w - e, w + e, abs(f)); float inw = in2.x * in2.y;
	vec2 fr = 1.0 - smoothstep(w - 0.03 - e, w - 0.03 + e, abs(f)); float pane = fr.x * fr.y * (1.0 - (1.0 - smoothstep(0.008, 0.008 + e.x, abs(f.x))) * (1.0 - glass));
	float r = fract(sin(dot(id, vec2(41.3, 17.7))) * 4375.5);
	float grime = texture(noise, UV / vec2(9.0, 23.0)).r;
	vec3 c = texture(wall, UV / 3.0).rgb * tint * COLOR.rgb * 1.5 * mix(0.72, 1.08, grime);
	c *= 1.0 - 0.28 * smoothstep(0.42, 0.5, abs(f.y)) * (1.0 - glass);
	// Reveal and sill shadows, faded over the footprint of a pixel.
	vec2 reveal=abs(f-vec2(.0,-.021))-w;
	float shade=1.-smoothstep(.0,.038+e.x,max(reveal.x,reveal.y));
	c *= 1.-.48*shade;
	float streak=texture(noise,UV*vec2(1.14,.09)).r;
	c *= .91+.15*streak;
	c *= mix(.68, 1., smoothstep(0., 1.4, UV.y)) * mix(.93, 1.05, smoothstep(0., 14., UV.y));   // dust and splashes at the foot, more sky further up
	c = mix(c, vec3(.095,.089,.077), inw);
	float sill=(1.-smoothstep(.005,.012+e.y,abs(f.y+w.y+.009)))*(1.-smoothstep(w.x+.01,w.x+.04+e.x,abs(f.x)));
	c=mix(c,vec3(.46,.41,.33),sill);
	vec3 gl = mix(vec3(0.018, 0.026, 0.034), vec3(0.16, 0.14, 0.11), step(0.72, r) * (1.0 - glass));
	float blind=step(.59,fract(r*51.7))*smoothstep(.05,.08,f.y+r*.36);
	float drape=smoothstep(.05,.22,abs(f.x))*(.5+.3*sin(f.x*102.))*step(.59,fract(r*88.));
	gl=mix(gl,vec3(.22,.19,.15),max(blind*.69,drape));
	gl+=vec3(.016,.027,.045)*smoothstep(-.18,.15,f.y);
	ALBEDO = mix(c, gl, pane); METALLIC = 0.0; SPECULAR = mix(0.4, 0.9, pane);
	ROUGHNESS = mix(0.88, 0.07 + 0.06 * r, pane);
	if (night > 0.0) { float on = step(0.60, fract(r * 31.7 + floor(id.y * 0.5) * 0.21)); EMISSION = pane * on * mix(vec3(1.0, 0.62, 0.28), vec3(0.75, 0.88, 1.0), step(0.8, fract(r * 77.0))) * (0.35 + 0.65 * fract(r * 191.0)) * 0.75 * night; }
	NORMAL_MAP = mix(texture(wall_n, UV / 3.0).rgb, vec3(0.5 + (r - 0.5) * 0.012, 0.5, 1.0), inw);
}
