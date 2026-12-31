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
uniform float ribs = 0.0;          // 1: the fluted glass of an old headlamp
#ifndef PLAIN
uniform float street_seen = 0.0;   // 1: the surroundings are photographed for this car
uniform int finish = 0;            // the workshop: lacquer, satin, metal, two-tone, carbon
uniform int top_style = 0;         // the roof: black, carbon, second colour
uniform float roof_y = 1.2;
uniform vec4 ink_custom : source_color = vec4(0.0);
#endif
uniform float gain = 1.6;
uniform bool old_sticker=false;
uniform bool double_lens=false;
uniform bool evo_optics = false;
uniform float lamp_tex = 0.0;      // 1: only the red part of the picture glows
uniform float art = 0.0;           // drawing on the paint: 1 stripes, 2 side line, 3 two colours, 4 checks, 5 flames
uniform float matt = 0.0;          // 1: no lacquer
#include "kia.gdshaderinc"
varying vec3 on;                   // normal in car space
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(ah(i.x + i.y * 57.0), ah(i.x + 1.0 + i.y * 57.0), f.x), mix(ah(i.x + (i.y + 1.0) * 57.0), ah(i.x + 1.0 + (i.y + 1.0) * 57.0), f.x), f.y); }
vec4 drawn(vec3 p, vec3 n, vec3 base) {   // colour and how much of it
	int k = int(art + 0.5); float dark = step(dot(base, vec3(0.3, 0.6, 0.1)), 0.36); vec3 ink = mix(vec3(0.012), vec3(0.80), dark); float e = fwidth(p.x) + fwidth(p.y) + fwidth(p.z) + 0.001; float side = smoothstep(0.45, 0.6, abs(n.x));
#ifndef PLAIN
	if(ink_custom.a>.5) ink=ink_custom.rgb;
	if(k>=6){
		float u=p.z/half_car.y, v=p.y;
		float r=abs(p.x-.24);
		float band=1.-smoothstep(.09-e,.09+e,r);
		float line=1.-smoothstep(.013-e,.013+e,abs(r-.131));
		float a=v-.62-.29*u;
		float d=abs(a);
		float l=1.-smoothstep(.09-e,.09+e,d);
		if(k==6)return vec4(ink,mix(max(band,line),l,side));
		if(k==7){float z=v-.63-.16*sin(6.*u)-.08*sign(u);return vec4(ink,mix(line,1.-smoothstep(.08-e,.08+e,abs(z)),side));}
		if(k==8)return vec4(ink,side*(1.-smoothstep(.18,.19,abs(v-.57)))*mod(floor(p.z*9.)+floor(v*9.),2.));
		if(k==9){float g=vn(floor(vec2(p.z,p.y+p.x)*12.)*.34);return vec4(g>.67?ink:ink*.32,step(.49,g));}
		if(k==10)return vec4(ink,side*smoothstep(.48,.52,.99-v+.23*cos(4.*u)));
		if(k==11)return vec4(ink,mix(max(band,line),max(l,1.-smoothstep(.01,.024,abs(d-.125))),side));
		vec2 g=vec2(p.z*4.,(p.x+v)*6.);return vec4(ink,step(fract(g.x),fract(g.y))*smoothstep(-.65,.7,u));
	}
#endif
	if (k == 1) { float a = abs(abs(p.x) - 0.155); return vec4(ink, (1.0 - smoothstep(0.10 - e, 0.10 + e, a)) * (1.0 - side)); }
	if (k == 2) { float t = clamp((p.z + half_car.y) / (2.0 * half_car.y), 0.0, 1.0); float w = 0.015 + 0.055 * t; float y = p.y - 0.60 - 0.06 * t; return vec4(ink, max(1.0 - smoothstep(w - e, w + e, abs(y)), 1.0 - smoothstep(0.008 - e * 0.5, 0.008 + e, abs(y - w - 0.030))) * side); }
	if (k == 3) return vec4(ink, 1.0 - smoothstep(0.56 - e, 0.56 + e, p.y + 0.05 * p.z / half_car.y));
	if (k == 4) { vec2 g = vec2(p.z, p.y) / 0.115; float c = mod(floor(g.x) + floor(g.y), 2.0); float far = smoothstep(-0.1 * half_car.y, 0.85 * half_car.y, p.z); return vec4(ink, c * step(1.0 - far, 0.12 + 0.88 * ah(floor(g.x) * 3.1 + floor(g.y) * 17.0)) * side * step(p.y, 1.02)); }
	float z = p.z + half_car.y; vec2 q = mix(vec2(p.x * 5.0 + 9.0, z * 1.3), vec2(p.y * 6.5, z * 1.3), side); float f = 1.25 - z * 0.62 + 0.75 * (vn(q) - 0.5) + 0.35 * (vn(q * 2.3 + 3.0) - 0.5); float a = smoothstep(0.5 - e, 0.5 + e, f);
	return vec4(mix(vec3(0.62, 0.05, 0.004), vec3(0.95, 0.50, 0.02), smoothstep(0.62, 1.05, f)), a * step(p.y, 1.05));
}
uniform float van = 0.0;           // minibus file has no windows of its own: draw them
#ifdef HOLLOW
// the car someone looks out of: what the model keeps behind the linings of our cabin is not drawn for eyes inside it
uniform vec4 hol_a = vec4(0.0);    // windscreen: z = x + y * height, z: how far its middle bows forward, w: 1 / half width squared
uniform vec4 hol_b = vec4(0.0);    // back window: x, y the same. Side: half width = z + w * height
uniform vec4 hol_c = vec4(0.0);    // where the windows start, half width under them, front and back of the room there
uniform float hol_more = 0.06;     // how far outside the glass the rags of the shell still count
varying flat float eye;
bool room(vec3 p, float more) {
	if (p.y > hol_c.x) return abs(p.x) < hol_b.z + hol_b.w * p.y + more && p.z > hol_a.x + hol_a.y * p.y - hol_a.z * (1.0 - min(1.0, p.x * p.x * hol_a.w)) - max(more - 0.06, 0.0) * 3.5 * step(0.62, abs(p.x)) && p.z < hol_b.x + hol_b.y * p.y;
	return p.y > 0.165 && abs(p.x) < hol_c.y + max(more - 0.06, 0.0) && p.z > max(hol_c.z, hol_a.x + hol_a.y * hol_c.x - hol_a.z * (1.0 - min(1.0, p.x * p.x * hol_a.w))) && p.z < hol_c.w;
}
#endif
void vertex() {
#ifdef HOLLOW
	eye = room((inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz, 0.0) ? 1.0 : 0.0;
#endif
	cp = VERTEX; on = NORMAL; float sc = 0.0; vec3 n = NORMAL; VERTEX = dent(VERTEX, n, sc); float mirror = smoothstep(.89,.96,abs(cp.x)/half_car.x)*smoothstep(.78,.94,cp.y)*(1.-smoothstep(.32,.55,abs(cp.z/half_car.y+.26)));
	VERTEX.y-=mirror*sc*.195;
	VERTEX.z+=mirror*sc*.16;
	NORMAL = n; scrape = sc; home = transpose(mat3(normalize(MODELVIEW_MATRIX[0].xyz), normalize(MODELVIEW_MATRIX[1].xyz), normalize(MODELVIEW_MATRIX[2].xyz))); }
void fragment() {
#ifdef HOLLOW
	if (eye > 0.5 && room(cp, hol_more)) discard;
#endif
	vec4 t = texture(alb, UV); vec3 c = t.rgb * col; vec3 m = texture(orm, UV).rgb;
	float r = m.g * rough; float me = m.b * metal; float cc = coat; float pm = step(0.5, paint_on);
	if (paint_on > 0.5 && paint_on < 1.5) c = paint;
	if (paint_on > 4.5) { float s = smoothstep(0.35, 0.65, t.a); c = mix(c * (1.0 - s), paint * min(t.g * 1.7, 1.1), s); cc *= s; pm *= s; r = mix(r, 0.3, s); me = mix(me, 0.25, s); }   // cleaned at build time
	else if (paint_on > 3.5) { float l = dot(c, vec3(0.3, 0.5, 0.2)); float s = smoothstep(0.035, 0.16, l) * smoothstep(0.3, 0.7, t.a); c = mix(c, paint * min(l * gain, 1.1), s); cc *= s; pm *= s; }   // a scan of a silver car: keep its light and dark
	else if (paint_on > 2.5) c *= paint;
	else if (paint_on > 1.5) { float mx = max(c.r, max(c.g, c.b)); float mn = min(c.r, min(c.g, c.b)); float s = smoothstep(0.12, 0.38, (mx - mn) / max(mx, 0.001)) * smoothstep(0.035, 0.075, mx - mn); c = mix(c, paint * clamp(mx * gain, 0.0, 1.15), s); cc *= s; pm *= s; }
	if (art > 0.5 && pm > 0.0) { vec4 w = drawn(cp, normalize(on), paint); c = mix(c, w.rgb, w.a * pm); }
#ifndef PLAIN
	if(pm>0. && (finish>0 || top_style>0)){
		float weave=mod(floor((cp.x+cp.z+cp.y)*152.)+floor((cp.x-cp.z)*130.),2.);
		vec3 fibre=vec3(.013+.012*weave);
		if(finish==1 || finish>=3){cc=mix(cc,1.,pm);r=mix(r,finish==3?.38:.16,pm);}
		if(finish==4)me=mix(me,.72,pm);
		if(finish==5){float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);c=mix(c,c.brg,pm*f);me=mix(me,.53,pm);}
		if(finish==6)c=mix(c,fibre,pm);
		if(top_style!=0 && cp.y>roof_y && on.y>.48)c=mix(c,top_style==1?vec3(.011):top_style==2?fibre:(ink_custom.a>.5?ink_custom.rgb:vec3(.88)),pm);
	}
#endif
	if (matt > 0.5) { cc *= 1.0 - 0.94 * pm; r = mix(r, 0.62, pm); }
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
#ifndef PLAIN
		w.a *= 1.0 - street_seen * smoothstep(-0.10, 0.02, (home * reflect(-VIEW, NORMAL)).y);   // a real picture of the street stands there (visual/mirror.gd); below, the asphalt with its running lines stays
#endif
		c *= mix(1.0, mix(0.34, 0.66, nv) * mix(1.5, 1.0, smoothstep(0.02, 0.35, dot(c, vec3(0.3, 0.6, 0.1)))), step(0.5, paint_on)); me = max(me, 0.45 * step(0.5, paint_on) * (1.0 - matt)); r = mix(r, mix(0.195, 0.55, matt), step(0.5, paint_on));   // metallic paint: deep where it turns away
#ifndef PLAIN
		r = mix(r, 0.13, step(0.5, paint_on) * (1.0 - matt) * (1.0 - du) * (1.0 - k) * step(r, 0.2));   // clean lacquer: the sky is seen in it
#endif
		c *= mix(vec3(1.),mix(vec3(.8),vec3(1.14),smoothstep(vec3(.025),vec3(.34),c)),pm);
#ifndef PLAIN
		r = mix(r, min(r, 0.13), street_seen * pm);   // sharp enough to make out a pillar or a house
#endif
		float flake = fract(sin(dot(floor((cp.xy+cp.z*vec2(.47,.85))*710.),vec2(38.1,74.4)))*412.42);
		c *= 1.+.052*(flake-.5)*pm*(1.-smoothstep(1.5,6.,-VERTEX.z));
		c *= mix(1.,.68+.38*smoothstep(.12,.87,cp.y),pm);
#ifndef PLAIN
#ifndef LEAN
		float beside = pm * (1.0 - matt) * (1.0 - du) * (1.0 - smoothstep(0.8, 2.6, -VERTEX.z));   // from close by: single grains of the metallic paint light up as one walks past
		if (beside > 0.01) { vec3 cell = floor(cp * 1500.0); float h = fract(sin(dot(cell, vec3(12.99, 78.23, 37.72))) * 43758.55); float grain = smoothstep(0.90, 1.0, fract(h * 17.0 + dot(home * VIEW, vec3(3.1, 2.3, 2.7)))) * step(0.72, h); c += (c * 0.35 + 0.004) * grain * beside * nv; }
#endif
#endif
#ifdef PLAIN
		shine = w.rgb * w.a * f * cc; c *= 1.0 - 0.45 * f * cc; RADIANCE = vec4(w.rgb, w.a * 0.36 * cc); cc *= 1.0 - w.a;
#else
		shine = w.rgb * w.a * f * cc * (studio ? 0.7 : 1.0); c *= 1.0 - 0.45 * f * cc; RADIANCE = vec4(w.rgb, w.a * (studio ? 1.0 : 0.36) * cc); cc *= 1.0 - w.a;
#endif
	}
#ifndef PLAIN
	else if (studio) { vec4 w = around(cp, home * reflect(-VIEW, NORMAL)); RADIANCE = vec4(mix(w.rgb, vec3(0.05), smoothstep(0.15, 0.5, r)), 1.0); SPECULAR = 0.12; c *= mix(0.22, 1.0, smoothstep(0.03, 0.10, max(c.r, max(c.g, c.b)))); }   // black trim in the workshop: its lamps must not turn it brown
#endif
#ifdef PLAIN
	ALBEDO = c; ROUGHNESS = clamp(r, 0.04, 1.0); METALLIC = me; CLEARCOAT = cc; CLEARCOAT_ROUGHNESS = 0.19; AO = m.r;
#else
	ALBEDO = c; ROUGHNESS = clamp(r, 0.04, 1.0); METALLIC = me; AO = m.r;
#ifdef LEAN
	SPECULAR = mix(0.5, 0.8, cc); ROUGHNESS = mix(ROUGHNESS, 0.17, cc * 0.75);   // one shine instead of paint and lacquer apart
	float lac = cc; float lac_r = 0.19;
#define CLEARCOAT lac
#define CLEARCOAT_ROUGHNESS lac_r
#else
	CLEARCOAT = cc; CLEARCOAT_ROUGHNESS = mix(0.19, 0.05, street_seen);
#endif
#endif
#ifdef HOLLOW
	if (eye > 0.5 && abs(cp.x) > 0.82 && on.z > 0.25) { ROUGHNESS = max(ROUGHNESS, 0.5); METALLIC = 0.0; SPECULAR = 0.15; CLEARCOAT = 0.0; ALBEDO *= 0.30; }   // rims of the door mirrors: headlights behind must not turn them into lamps
#endif
	EMISSION = light_col * light * mix(1.0, smoothstep(0.15, 0.6, (t.r - t.b) / max(t.r, 0.01)), lamp_tex) + shine;
	if(old_sticker && cp.z < -1.91 && cp.y<.46 && cp.x<-.22){
		ALBEDO=vec3(.017,.019,.021); ROUGHNESS=.57; EMISSION=vec3(0.);
	}
	if(double_lens && cp.z < -1.84 && abs(cp.x)<.627){
		float d=length(vec2(abs(abs(cp.x)-.502)-.062,cp.y-.571));
		float halo=1.-smoothstep(.003,.008,abs(d-.042));
		ALBEDO*=.12;
		EMISSION=vec3(.98,.93,.8)*(halo*1.8+.55*(1.-smoothstep(.006,.037,d)));
	}
	if (evo_optics) {
		// Local projector and tail reflector centres on the supplied Evo IX mesh.
		vec2 xy = vec2(abs(cp.x),cp.y);
		EMISSION = vec3(0.);
		if(cp.z > 2.0){
			float d = min(length(xy-vec2(.61138,.85331))/.0566, length(xy-vec2(.72322,.84602))/.0487);
			float ring = 1.-smoothstep(.14,.26,abs(d-.71));
			vec3 red = vec3(1.,.012,.001);
			ALBEDO = mix(vec3(.11,.012,.008),red*.44,ring);
			EMISSION = red*(.24+ring*3.3+light*1.9)*(1.-smoothstep(.95,1.03,d));
		} else if(cp.z < -1.68){
			float d = min(length(xy-vec2(.5825,.658))/.05,length(xy-vec2(.477,.6327))/.038);
			float disc = 1.-smoothstep(.06,.82,d);
			float flutes=pow(abs(cos(12.*atan(xy.y-.658,xy.x-.5825+.00001))),6.);
			disc*=.71+.23*flutes+.15*cos(d*26.);
			ROUGHNESS=.09;
			METALLIC=.6;
			float ring = 1.-smoothstep(.065,.19,abs(d-.88));
			EMISSION=vec3(.73,.87,1.)*(disc*(3.4+night*4.)+ring*1.65);
			ALBEDO *= .43;
		}
	}
	if (kia_part!=0) {
		if((kia_part==11 || kia_part==21) && pm>.5 && matt<.5){
			// Widen sharp specular highlights at discontinuities in the scanned paint.
			float spread=clamp(length(fwidth(NORMAL))*.72,0.,.28);
			ROUGHNESS+=spread;
			CLEARCOAT_ROUGHNESS+=spread;
			float shoulder=smoothstep(.34,.93,cp.y)*(1.-smoothstep(.95,1.34,cp.y));
			ALBEDO*=.87+.28*shoulder;
		}
		kia_light(cp,pm,ALBEDO,METALLIC,ROUGHNESS,CLEARCOAT,EMISSION);
	}
#ifndef PLAIN
	if (kia_part == 0 && pm > 0.5 && matt < 0.5) { float uneven = clamp(length(fwidth(NORMAL)) * 0.45, 0.0, 0.22); ROUGHNESS += uneven; CLEARCOAT_ROUGHNESS += uneven; }   // no white splinters of light where the metal of a model is uneven
#endif
	if (ribs > 0.5 && FRONT_FACING) { float g = cp.x * 330.0; float fine = 1.0 - smoothstep(0.4, 1.6, fwidth(g)); NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(cos(g) * 0.42 * fine, 0.0, 0.0, 0.0)).xyz); ALBEDO *= 0.62 + 0.38 * mix(0.5, 0.5 + 0.5 * sin(g), fine); }
	if (nor_on > 0.5) NORMAL_MAP = texture(nor, UV).rgb;
}
