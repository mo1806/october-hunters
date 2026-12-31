// What a car's paint and glass see around them: asphalt with its lines, the concrete barrier, trees and houses going by.
// All in the car's own space, so it works on every level and costs no extra picture.
global uniform float night;
global uniform float wet;
uniform float way = 0.0;          // metres driven: the picture slides along
uniform vec2 half_car = vec2(0.88, 2.2);
float ah(float n) { return fract(sin(n * 91.345) * 47453.545); }
// p, r: place and direction in car space. Gives the colour, and in w how much of the sky it hides
vec4 around_(vec3 p, vec3 r) {
	if (r.y < -0.015) {
		float t = max(p.y, 0.02) / -r.y; vec2 g = p.xz + r.xz * t; float d = length(g - p.xz);
		vec3 c = vec3(0.175, 0.160, 0.145) * (0.9 + 0.2 * ah(floor((g.y + way) * 3.0)));
		float soft = 0.04 + d * 0.03; float s = fract((g.y - way) / 9.0);
		float line = (1.0 - smoothstep(0.09, 0.09 + soft, abs(abs(g.x) - 1.85))) * smoothstep(0.0, 0.05, s) * smoothstep(0.38, 0.33, s);
		c = mix(c, vec3(0.85, 0.82, 0.76), line * 0.8);
		vec2 q = abs(g) - half_car; float under = smoothstep(0.55, -0.15, max(q.x, q.y));   // the car's own shade
		c *= 1.0 - 0.85 * under;
		float wall = (abs(r.x) > 0.001 && abs(g.x) > 8.4) ? 1.0 : 0.0; c = mix(c, vec3(0.62, 0.55, 0.45), wall * 0.7);
		c = mix(c, vec3(0.50, 0.44, 0.36), smoothstep(12.0, 70.0, d));
		return vec4(c, 1.0);
	}
	float ax = max(abs(r.x), 0.02); float sd = r.x < 0.0 ? 17.0 : 0.0;
	float t1 = (8.4 - p.x * sign(r.x)) / ax; float y1 = p.y + r.y * t1;
	float t2 = (24.0 - p.x * sign(r.x)) / ax; float y2 = p.y + r.y * t2; float z2 = (p.z + r.z * t2 - way) / 13.0;
	float i = floor(z2); float f = fract(z2); float h = 4.0 + 9.0 * ah(i + sd); float hn = 4.0 + 9.0 * ah(i + 1.0 + sd); float top = mix(h, hn, smoothstep(0.7, 1.0, f));
	float blur = 0.6 + t2 * 0.02; float o = 1.0 - smoothstep(top - blur, top + blur, y2); vec3 c = mix(vec3(0.34, 0.32, 0.27), vec3(0.58, 0.52, 0.44), mix(ah(i * 1.7 + sd), ah((i + 1.0) * 1.7 + sd), smoothstep(0.6, 1.0, f)));
	c *= 0.94 + 0.06 * sin(y2 * 2.1); c = mix(c, vec3(0.70, 0.68, 0.64), smoothstep(40.0, 260.0, t2) * 0.8);
	float b = 1.0 - smoothstep(0.80, 1.0, y1); c = mix(c, vec3(0.66, 0.60, 0.50), b); o = max(o, b);
	return vec4(c, o * (1.0 - smoothstep(200.0, 600.0, t2) * 0.5));
}
uniform bool studio = false;
vec4 around(vec3 p, vec3 r) {
	if (studio) {
		// Reflected light banks on the walls and roof of the bay, in vehicle space.
		vec2 d = vec2(6.0) - sign(r.xz) * p.xz;
		vec2 t = d / max(abs(r.xz), vec2(.001));
		float wall = min(t.x, t.y);
		float ceiling = (4.9-p.y)/max(.001,r.y);
		vec3 q = p + r*min(wall,ceiling);
#ifdef PLAIN
		vec3 lit = mix(vec3(.022,.029,.04),vec3(.16,.2,.24),smoothstep(-.2, .6, r.y));
#else
		vec3 lit = mix(vec3(.022,.025,.030),vec3(.055,.060,.066),smoothstep(-.2, .6, r.y));   // black paint stays black
#endif
		if(ceiling < wall){
			vec2 uv=abs(q.xz);
			float bar = 1.-smoothstep(.13,.21,abs(uv.x-1.75));
			bar += 1.-smoothstep(.09,.16,abs(uv.x-2.18));
			lit += vec3(3.6,4.,4.5)*bar*(1.-smoothstep(3.0,3.4,uv.y));
		} else {
			lit += vec3(2.7,3.1,3.6)*(1.-smoothstep(.06,.13,abs(q.y-3.25)));
			lit += vec3(1.4,.62,.09)*(1.-smoothstep(.03,.08,abs(q.y-1.85)));
		}
		return vec4(lit,.89);
	}
	vec4 a = around_(p, r);
	a.rgb *= mix(vec3(.52,.57,.61),vec3(.81,.87,.96),smoothstep(-.12,.28,r.y)); a.rgb *= mix(mix(1.0, 0.55, wet), 0.045, night); return a; }
