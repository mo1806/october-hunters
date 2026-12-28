shader_type sky;
// The photographed sky; by night stars over the glow of the city, in fog and rain a grey lid.
// What shines back from cars, glass and shade sees lit ground below the horizon, not more sky.
uniform sampler2D panorama : filter_linear, source_color, hint_default_black;
uniform vec3 ground = vec3(0.40, 0.335, 0.26);
uniform int kind = 0;            // Weather.NAMES
float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float puff(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h3(vec3(i, 1.0)), h3(vec3(i + vec2(1.0, 0.0), 1.0)), f.x), mix(h3(vec3(i + vec2(0.0, 1.0), 1.0)), h3(vec3(i + vec2(1.0, 1.0), 1.0)), f.x), f.y); }
void sky() {
	vec3 c; vec3 g = ground; float y = EYEDIR.y;
	if (kind == 5) {
		vec3 ray=normalize(vec3(.97,.143,-.227));
		float sun=length(EYEDIR-ray);
		float warm=exp(-sun*1.75);
		float elev=max(0.0,y);
		vec3 high=vec3(.035,.15,.31);
		vec3 dust=mix(vec3(.77,.54,.41),vec3(2.4,1.04,.29),warm);
		c=mix(dust,high,1.-exp(-elev*5.3));
		vec2 uv=EYEDIR.xz/(elev+.058)*vec2(1.0,2.15);
		float a=puff(uv*.69)*.49+puff(uv*1.82+5.)*.26+puff(uv*3.4+1.0)*.14;
#ifdef LEAN
		a+=.055;
#else
		a+=puff(uv*8.3+6.)*.08+puff(uv*18.4)*.03;
#endif
		float cl=smoothstep(.46,.68,a)*smoothstep(.03,.24,elev);
		c=mix(c,mix(vec3(1.14,.73,.49),vec3(.17,.21,.28),smoothstep(.52,.70,a))* (.65+warm*1.8), cl*.79);
		c+=vec3(1.0,.47,.12)*(.24*exp(-sun*2.7)+1.85*exp(-sun*8.0)+4.1*exp(-sun*33.0));
		c+=vec3(1.,.84,.49)*(1.-smoothstep(.013,.0155,sun))*(AT_CUBEMAP_PASS?14.:55.);
		g=vec3(.16,.121,.11);
		if(AT_CUBEMAP_PASS)c=mix(c,vec3(.18,.275,.47),.30)*.73;
	}
	else if (kind == 0) c = texture(panorama, SKY_COORDS).rgb;
	else {
		vec2 q = EYEDIR.xz / max(0.12, y + 0.12); float cl = puff(q * 1.3) * 0.5 + puff(q * 2.9 + 7.0) * 0.3 + puff(q * 6.1) * 0.2;
		if (kind == 2) { c = vec3(0.66, 0.66, 0.65) * mix(1.0, 1.15, smoothstep(0.0, 0.6, y)); g = vec3(0.34, 0.32, 0.29); }
		else if (kind == 3) { c = mix(vec3(0.44, 0.47, 0.50), vec3(0.25, 0.28, 0.32), smoothstep(0.0, 0.5, y)) * mix(0.72, 1.28, cl); g = vec3(0.17, 0.165, 0.16); }
		else {
			c = mix(vec3(0.075, 0.048, 0.032), vec3(0.0055, 0.0085, 0.020), pow(smoothstep(-0.02, 0.55, y), 0.55)); g = vec3(0.045, 0.032, 0.022);
			if (kind == 4) c = c * 0.8 + vec3(0.020, 0.016, 0.014) * cl * 1.6 * smoothstep(0.0, 0.2, y);
			else if (!AT_CUBEMAP_PASS && y > 0.02) {
				vec3 p = EYEDIR * 210.0; vec3 i = floor(p); float r = h3(i); if (r > 0.9965) c += vec3(0.85, 0.92, 1.0) * smoothstep(0.42, 0.05, length(fract(p) - 0.5)) * (0.2 + 60.0 * (r - 0.9965) * 5.0) * smoothstep(0.02, 0.35, y);
				vec3 m = normalize(vec3(0.55, 0.42, -0.72)); float d = length(EYEDIR - m); c += vec3(1.0, 0.95, 0.84) * (smoothstep(0.0165, 0.0150, d) * 1.5 + 0.03 * exp(-d * 14.0));
			}
		}
	}
	if (AT_CUBEMAP_PASS && (kind == 1 || kind == 4)) { c *= 1.7; g *= 1.7; }
	if (AT_CUBEMAP_PASS) c = mix(g, c, smoothstep(-0.06, 0.03, y));
	COLOR = c;
}
