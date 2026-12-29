shader_type spatial;
// Asphalt with tyre-polished tracks, oil, patches and worn lane paint. UV = metres across (x) and along (y).
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
global uniform float wet;
global uniform float night;
uniform float half_width = 7.2;
uniform int lanes = 4;
uniform float tile = 2.6;
uniform float yellow = 0.0;
uniform float painted = 1.0;
uniform vec3 tint : source_color = vec3(0.80, 0.79, 0.77);
float band(float d, float w) { float a = fwidth(d) + 0.004; return 1.0 - smoothstep(w - a, w + a, abs(d)); }
#ifdef LEAN
// the light level: the same road from a third of the reading. LEAN is put in by Prefs.lean()
void fragment() {
	vec2 m = UV; vec2 uv = m / tile; bool close = -VERTEX.z < 40.0;
	float n1 = texture(noise, m / 23.0).r; float n2 = texture(noise, m / vec2(5.0, 61.0)).r;
	vec4 q = texture(alb, uv); vec3 c = mix(q.rgb, vec3(dot(q.rgb, vec3(0.30, 0.59, 0.11))), 0.62) * tint * mix(0.80, 1.22, n2) * mix(0.82, 1.15, n1); float n3 = clamp(q.g * 2.2, 0.0, 1.0);
	float lw = 2.0 * half_width / float(lanes); float lx = fract((m.x + half_width) / lw) * lw - lw * 0.5; float inside = step(abs(m.x), half_width);
	float tr = (abs(lx) - 0.78) / 0.30; float track = inside * (0.55 + 0.6 * n2) / (1.0 + tr * tr * tr * tr); float ol = lx / 0.34; float oil = inside * smoothstep(0.35, 0.75, n2) / (1.0 + ol * ol * ol * ol);
	c *= 1.0 - 0.20 * track - 0.30 * oil; float rough = clamp(0.88 - 0.17 * track - 0.12 * oil, 0.32, 1.0);
	float edge = band(abs(m.x) - (half_width - 0.05), 0.075); float dl = abs(fract((m.x + half_width) / lw + 0.5) - 0.5) * lw; float mid = step(abs(m.x), half_width - 1.0);
	float paint = max(edge, band(dl, 0.075) * step(fract(m.y / 12.0), 0.34) * inside * mid) * mix(0.55, 0.92, smoothstep(0.35, 0.60, n1 * 0.6 + n3 * 0.4)) * painted;
	float sand = smoothstep(half_width - 0.6, half_width + 1.1, abs(m.x) + (n1 - 0.5) * 1.6); float lane_mask = inside * painted * (1.0 - paint) * (1.0 - sand);
	c *= mix(vec3(1.0), vec3(0.55, 0.62, 0.72) * (1.14 - 0.25 * track), lane_mask);
	c = mix(c, mix(vec3(0.74, 0.73, 0.69), vec3(0.72, 0.52, 0.12), yellow * step(m.x, 0.0) * edge), paint); c = mix(c, vec3(0.8, 0.38, 0.052), edge * smoothstep(half_width - 0.18, half_width + 0.12, abs(m.x)) * painted * 0.85);
	c = mix(c, vec3(0.36, 0.29, 0.20), sand * 0.55); rough = mix(mix(rough, 0.58, paint), 0.95, sand); float sp = 0.47; float dep = 0.6;
	if (wet > 0.0) { float pool = smoothstep(0.42, 0.62, n2 * 0.75 + 0.28 * track + 0.35 * sand); c *= mix(1.0, mix(0.62, 0.42, pool), wet); rough = mix(rough, mix(max(0.16, rough * 0.42), 0.04, pool), wet); dep *= mix(1.0, 0.3, pool * wet); sp = mix(sp, 0.6, wet); }
	if (close && painted > 0.5) { float st = step(dl, 0.055) * step(abs((fract(m.y / 12.0) - 0.67) * 12.0), 0.05) * mid; c = mix(c, vec3(0.80, 0.78, 0.70), st); EMISSION = vec3(1.0, 0.86, 0.55) * st * night * 1.6; }
	ALBEDO = c; ROUGHNESS = rough; SPECULAR = sp; NORMAL_MAP = texture(nor, uv).rgb; NORMAL_MAP_DEPTH = dep;
}
#else
void fragment() {
	vec2 m = UV;
	vec2 uv = m / tile;
	float n1 = texture(noise, m / 23.0).r;
	float n2 = texture(noise, m / vec2(5.0, 61.0)).r;
	bool close = -VERTEX.z < 55.0;   // further away the small things are under a pixel: read less
	vec2 dx = dFdx(m); vec2 dy = dFdy(m);
	float n3 = 0.5; if (close) n3 = textureGrad(noise, m / 1.7, dx / 1.7, dy / 1.7).r;
	// a second, rotated copy hides the tiling
	vec2 uv2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv * 0.73;
	float k = smoothstep(0.42, 0.58, n1);
	vec3 c; vec3 a; vec3 nm; vec2 ux = dx / tile; vec2 uy = dy / tile;
	if (!close) { c = textureGrad(alb, uv, ux, uy).rgb; a = vec3(1.0, 0.86, 0.0); nm = vec3(0.5, 0.5, 1.0); }
	else if (k < 0.01) { c = textureGrad(alb, uv, ux, uy).rgb; a = textureGrad(arm, uv, ux, uy).rgb; nm = textureGrad(nor, uv, ux, uy).rgb; }
	else {
		mat2 rt = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)); vec2 vx = rt * ux * 0.73; vec2 vy = rt * uy * 0.73; c = textureGrad(alb, uv2, vx, vy).rgb; a = textureGrad(arm, uv2, vx, vy).rgb; nm = textureGrad(nor, uv2, vx, vy).rgb;
		if (k < 0.99) { c = mix(textureGrad(alb, uv, ux, uy).rgb, c, k); a = mix(textureGrad(arm, uv, ux, uy).rgb, a, k); nm = mix(textureGrad(nor, uv, ux, uy).rgb, nm, k); }
	}
	float mac = dot(texture(macro, m / vec2(17.0, 41.0)).rgb, vec3(0.333));
	c = mix(c, vec3(dot(c, vec3(0.30, 0.59, 0.11))), 0.62);
	c *= tint * mix(0.75, 1.3, mac * 1.6) * mix(0.85, 1.12, n1);
	float lw = 2.0 * half_width / float(lanes);
	float lx = fract((m.x + half_width) / lw) * lw - lw * 0.5;
	float inside = step(abs(m.x), half_width);
	float tk = (abs(lx) - 0.78) / 0.30; float track = exp(-tk * tk) * inside * (0.55 + 0.6 * n2);
	float oil = exp(-(lx / 0.34) * (lx / 0.34)) * inside * smoothstep(0.35, 0.75, n2);
	c *= 1.0 - 0.20 * track - 0.30 * oil;
	float rough = clamp(a.g * 1.02 - 0.17 * track - 0.12 * oil, 0.32, 1.0);
	// repair patches
	vec2 cell = floor(m / vec2(3.6, 19.0));
	float h = fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.5);
	vec2 q = fract(m / vec2(3.6, 19.0));
	float patch_m = step(0.90, h) * smoothstep(0.10, 0.115, q.x) * smoothstep(0.90, 0.885, q.x) * smoothstep(0.1, 0.103, q.y) * smoothstep(0.1 + 0.7 * fract(h * 97.0), 0.097 + 0.7 * fract(h * 97.0), q.y);
	c = mix(c, c * 0.62, patch_m);
	if (close) {   // cracks where the surface is old, and black lines left by hard braking
		float old = smoothstep(0.57, 0.70, texture(noise, m / vec2(67.0, 173.0) + 0.61).r) * inside; float fade = 1.0 - smoothstep(18.0, 50.0, -VERTEX.z);
		float r1 = abs(textureGrad(noise, m / vec2(4.3, 7.1), dx / vec2(4.3, 7.1), dy / vec2(4.3, 7.1)).r + (n3 - 0.5) * 0.10 - 0.5); float crack = (1.0 - smoothstep(0.010, 0.026, r1)) * old * fade;
		c *= 1.0 - 0.46 * crack; rough = mix(rough, 1.0, crack * 0.6);
		vec2 sc = vec2(floor((m.x + half_width) / lw), floor(m.y / 37.0)); float sh = fract(sin(dot(sc, vec2(41.3, 17.9))) * 9631.7); float sy = fract(m.y / 37.0); float bend = (sy - 0.3) * (fract(sh * 31.0) - 0.5) * 2.4;
		float sk = (abs(lx - bend) - 0.74) / 0.10; float skid = step(0.74, sh) * inside * exp(-sk * sk) * smoothstep(0.08, 0.30, sy) * (1.0 - smoothstep(0.34 + 0.4 * fract(sh * 7.0), 0.38 + 0.4 * fract(sh * 7.0), sy)); c *= 1.0 - min(0.8, 0.95 * skid * (0.6 + 0.6 * n3));
	}
	// paint
	float edge = band(abs(m.x) - (half_width - 0.05), 0.075);
	float dl = abs(fract((m.x + half_width) / lw + 0.5) - 0.5) * lw;
	float dash = step(fract(m.y / 12.0), 0.34) * inside * step(abs(m.x), half_width - 1.0);
	float paint = max(edge, band(dl, 0.075) * dash);
	float wear = smoothstep(0.30, 0.62, n3 * 0.55 + n1 * 0.35 + a.r * 0.25 - 0.10 * track);
	paint *= mix(0.25, 0.92, wear) * painted;
	vec3 pc = mix(vec3(0.74, 0.73, 0.69), vec3(0.72, 0.52, 0.12), yellow * step(m.x, 0.0) * edge);
	c = mix(c, pc * (0.72 + 0.35 * n3), paint);
	rough = mix(rough, 0.58, paint);
	// wind-blown sand gathers at the kerbs
	float sand = smoothstep(half_width - 0.6, half_width + 1.1, abs(m.x) + (n3 - 0.5) * 0.35 + (n1 - 0.5) * 1.5);
	c = mix(c, vec3(0.36, 0.29, 0.20) * (0.8 + 0.4 * n3), sand * 0.55);
	rough = mix(rough, 0.95, sand);
	float dep = mix(0.9, 0.35, max(paint, sand * 0.6)); float sp = 0.45;
	// Cool binder, burnished wheel paths, patched joints and faded hard-shoulder pigment.
	float lane_mask=inside*painted*(1.0-paint)*(1.0-sand);
	c*=mix(vec3(1.),vec3(.55,.62,.72)*(1.14-.25*track),lane_mask);
	float seam=band(dl-.245+.085*(n1-.5)+.02*(n3-.5),.019);
	float oldedge=smoothstep(half_width-.18,half_width+.12,abs(m.x))*painted;
	c*=1.-.42*seam*lane_mask;
	c=mix(c,vec3(.8,.38,.052),edge*oldedge*.85);
	rough=mix(rough,clamp(rough*.83-.082*track-.051*n2,.41,.78),lane_mask);
	sp+=.035*lane_mask;
	dep*=.74;
	if(close && painted>.5){
		vec2 drain=vec2(abs(m.x)-half_width+.41,mod(m.y,51.)-8.);
		float edgebox=max(abs(drain.x)-.231,abs(drain.y)-.37);
		float slot=step(.51,fract(drain.y*12.))*step(edgebox,-.038);
		c=mix(c,vec3(.072-.061*slot),1.-smoothstep(-.009,.012,edgebox));
		float section=floor(m.y/79.);
		float at=fract(sin(section*17.82)*4671.6);
		vec2 q=vec2(m.x-(at-.5)*half_width*1.65,mod(m.y,79.)-43.);
		float rim=max(abs(q.x)-.86,abs(q.y)-1.34)+.08*(n3-.5);
		c*=.98-.25*(1.-smoothstep(-.015,.022,rim))-.28*band(rim,.022);
		float rut=length((q-vec2(.48,2.))*vec2(1.,.72))+.092*(n2-.5);
		float hole=1.-smoothstep(.18,.265,rut);
		c*=1.-.72*hole+.22*band(rut-.268,.032);
		rough=mix(rough,.92,hole);
	}
	if (wet > 0.0) {   // a film of water, standing in the ruts and at the edges
		float low = texture(noise, m / vec2(7.0, 26.0) + 0.37).r; float pool = smoothstep(0.50, 0.66, low * 0.75 + 0.28 * track + 0.35 * sand); vec3 dry=c; float dry_r=rough; c *= mix(0.62, 0.42, pool); rough = mix(max(0.16, rough * 0.42), 0.035, pool); dep *= mix(0.55, 0.04, pool); sp = mix(sp,.6,wet); rough=mix(dry_r,rough,wet); c=mix(dry,c,wet);
		if (close && -VERTEX.z < 14.0) { vec2 rp = m * 7.0; vec2 ri = floor(rp); float rh = fract(sin(dot(ri, vec2(12.99, 78.23))) * 43758.5); float t = fract(TIME * 1.7 + rh); float d = length(fract(rp) - 0.5 - 0.25 * (vec2(rh, fract(rh * 57.0)) - 0.5)); float ring = smoothstep(0.05, 0.0, abs(d - t * 0.42)) * (1.0 - t) * step(0.45, fract(rh * 23.0)) * smoothstep(14.0, 6.0, -VERTEX.z); c += 0.018 * ring; rough += 0.10 * ring; }
	}
	if (close && painted > 0.5) {   // reflectors between the dashes: they throw the headlights back
		vec2 e = vec2(dl, (fract(m.y / 12.0) - 0.67) * 12.0); float st = step(abs(e.x), 0.055) * step(abs(e.y), 0.05) * inside * step(abs(m.x), half_width - 1.0); c = mix(c, vec3(0.80, 0.78, 0.70), st); EMISSION = vec3(1.0, 0.86, 0.55) * st * night * 1.6 * smoothstep(55.0, 12.0, -VERTEX.z);
	}
	ALBEDO = c; ROUGHNESS = rough; AO = a.r; SPECULAR = sp;
	NORMAL_MAP = nm; NORMAL_MAP_DEPTH = dep;
}
#endif
