// Dents: each hit pushes nearby body points along the blow; paint is scraped there.
uniform vec4 dent_at[10];    // place in car space, w = radius
uniform vec4 dent_by[10];    // push, w = scrape 0..1
uniform float dirt = 0.25;
uniform float seed = 0.0;
varying float scrape;
varying vec3 cp;
vec3 dent(vec3 v, inout vec3 n, inout float sc) {
	sc = 0.0; if (dent_at[0].w <= 0.0) return v;   // the first hit takes the first place
	vec3 o = v;
	for (int i = 0; i < 10; i++) {
		float r = dent_at[i].w; if (r <= 0.0) continue;
		vec3 d = o - dent_at[i].xyz; float k = clamp(1.0 - length(d) / r, 0.0, 1.0); k = k * k * (3.0 - 2.0 * k);
		// crumple: sheet metal folds instead of sinking evenly
		float f = 0.80 + 0.30 * sin(o.x * 17.0 + seed) * sin(o.y * 23.0) * sin(o.z * 14.0 + 1.7);
		v += dent_by[i].xyz * k * f; n = normalize(n + d / r * k * length(dent_by[i].xyz) * 1.6 + 0.5 * k * length(dent_by[i].xyz) * vec3(cos(o.x * 17.0 + seed), cos(o.y * 23.0), cos(o.z * 14.0 + 1.7)));
		sc = max(sc, k * dent_by[i].w);
	}
	return v;
}
