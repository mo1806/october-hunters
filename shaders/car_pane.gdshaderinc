// Car glass, shared by the clear one (car_glass) and the black film (car_film)
#include "car_common.gdshaderinc"
#include "around.gdshaderinc"
varying flat mat3 home;
uniform vec3 tint : source_color = vec3(0.012, 0.016, 0.018);
uniform float alpha = 0.72;
uniform int privacy_glass=0;
uniform float crack = 0.0;
#ifdef FILM
uniform float pane_low = 0.9;   // bottom of the rear window: glass lower than this at the tail is a lamp
varying flat float within;      // the eyes are inside this car: they look out through the film
#endif
void vertex() { cp = VERTEX;
#ifdef FILM
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; within = abs(eye.x) < half_car.x && abs(eye.z) < half_car.y && eye.y > 0.3 && eye.y < 2.2 ? 1.0 : 0.0;
#endif
	 float sc = 0.0; vec3 n = NORMAL; VERTEX = dent(VERTEX, n, sc); NORMAL = n; scrape = sc; home = transpose(mat3(normalize(MODELVIEW_MATRIX[0].xyz), normalize(MODELVIEW_MATRIX[1].xyz), normalize(MODELVIEW_MATRIX[2].xyz))); }
void fragment() {
#ifdef FILM
	bool lamp = cp.z < -0.66 * half_car.y || (cp.z > 0.6 * half_car.y && cp.y < pane_low);
	bool shut = !lamp && within < 0.5;
	if (!FRONT_FACING && !shut) discard;
	if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL;   // some models have panes turned inside out
#endif
	// star shaped cracks around hits
	float w = max(scrape, crack); float l = 0.0;
	if (w > 0.02) { vec2 q = cp.xy * 9.0 + cp.zz * 4.0; vec2 i = floor(q); float a = 9.0; float b = 9.0;
		for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) { vec2 g = i + vec2(float(x), float(y)); vec2 p = g + fract(sin(vec2(dot(g, vec2(127.1, 311.7)), dot(g, vec2(269.5, 183.3)))) * 43758.5); float d = length(q - p); if (d < a) { b = a; a = d; } else b = min(b, d); }
		l = (1.0 - smoothstep(0.0, 0.05, b - a)) * smoothstep(0.02, 0.4, w); }
	float du = dirt * 0.35; ALBEDO = mix(mix(tint, vec3(0.30, 0.25, 0.18), du), vec3(0.7), l); ALPHA = clamp(alpha + du * 0.3 + l, 0.0, 1.0); ROUGHNESS = mix(0.03, 0.5, max(l, du)); SPECULAR = 0.54;
	float window=smoothstep(.75,.94,cp.y);
	ALBEDO=mix(ALBEDO,vec3(.013,.028,.043),window*.54);
	ALPHA=min(1.,ALPHA+window*.09);
	float f = mix(0.05, 1.0, pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0)); vec4 a = around(cp, home * reflect(-VIEW, NORMAL)); float k = 1.0 - max(l, du);
	if (wet > 0.0 && -VERTEX.z < 7.0) {   // drops, running back on the windscreen
		vec2 u = vec2(cp.x + cp.z * 0.35, cp.y - cp.z * 0.55) * 62.0; float run = 0.0; for (int i = 0; i < 2; i++) { vec2 g = u * (1.0 + float(i) * 0.8) + vec2(0.0, -TIME * (0.25 + float(i) * 0.9)); vec2 c = floor(g); float h = fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5); vec2 o = fract(g) - 0.5 - 0.3 * (vec2(h, fract(h * 37.0)) - 0.5); run = max(run, step(0.45, h) * smoothstep(0.26 * h, 0.12 * h, length(o))); }
		run *= wet; ALBEDO = mix(ALBEDO, mix(vec3(0.55, 0.60, 0.64), vec3(0.10, 0.085, 0.07), night), run * 0.7); ALPHA = clamp(ALPHA + run * 0.35, 0.0, 1.0); }
	if (privacy_glass>0){
		float rear=smoothstep(-.05,.22,cp.z);
		ALPHA=min(1.,ALPHA+.10+.16*rear);
		ALBEDO*=vec3(.46,.62,.66);
		f*=.83;
		if (privacy_glass==1 && abs(cp.x)>.58) {
			float post=1.-smoothstep(.052,.061,abs(cp.z-.128-.095*(cp.y-.91)));
			ALPHA=mix(ALPHA,1.,post);
			ALBEDO=mix(ALBEDO,vec3(.005,.006,.007),post);
			f*=1.-.66*post;
		}
	}
	if(studio){EMISSION = min(a.rgb,vec3(2.))*f*.66*k; SPECULAR=.24;}
	RADIANCE = vec4(a.rgb, a.a * k); ALPHA = clamp(ALPHA + f * 0.6 * k, 0.0, 1.0);
#ifdef FILM
	if (shut) { ALPHA = 1.0; ALBEDO = mix(vec3(0.0008), vec3(0.30, 0.25, 0.18), du * 0.25) + vec3(0.7) * l; ROUGHNESS = mix(0.02, 0.4, max(l, du)); SPECULAR = 0.35; }   // piano black
#endif
}
