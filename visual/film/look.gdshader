shader_type canvas_item;
render_mode unshaded;
// The print: the film is a little smaller than the screen, so it is sharpened, then a breath of glow and grain, and a knock on the beat.
uniform sampler2D frame : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float clock;
uniform float punch;
uniform float flash;
uniform float fade = 1.0;
uniform float calm;       // the picture steps back behind the name
uniform vec2 dot_size = vec2(.00075, .0013);   // one dot of the film on the screen
void fragment(){
	vec2 p = SCREEN_UV, d = p - .5; float r = dot(d, d), ca = punch*.010*smoothstep(.0, .3, r)*4.; vec3 c;
	c.r = textureLod(frame, p - d*ca, 0.).r; c.g = textureLod(frame, p, 0.).g; c.b = textureLod(frame, p + d*ca, 0.).b;
	vec3 n = textureLod(frame, p + vec2(dot_size.x, 0.), 0.).rgb + textureLod(frame, p - vec2(dot_size.x, 0.), 0.).rgb + textureLod(frame, p + vec2(0., dot_size.y), 0.).rgb + textureLod(frame, p - vec2(0., dot_size.y), 0.).rgb;
	c += clamp((c - n*.25)*.55, -.06, .06);
	if(punch > .01){ vec3 s = vec3(0.); for(int i = 1; i <= 5; i++) s += textureLod(frame, p - d*punch*.05*float(i), 1.).rgb; c = mix(c, s/5., .62*min(1., punch)*smoothstep(.01, .16, r)); }
	c += max(textureLod(frame, p, 4.5).rgb - .42, vec3(0.))*.22;
	c *= 1. - .34*smoothstep(.12, .52, r); c = mix(c, c*vec3(.44, .36, .46), calm);
	float g = fract(52.9829*fract(dot(FRAGCOORD.xy + floor(clock*24.)*vec2(5.3, 9.1), vec2(.06711, .00584)))); c += (g - .5)*.024;
	COLOR = vec4(clamp(c*fade + flash, 0., 1.), 1.);
}
