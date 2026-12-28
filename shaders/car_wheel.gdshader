shader_type spatial;
render_mode cull_disabled;
// Wheels: like the car shader, but tyre rubber is known by its distance from the hub, because some model files leave it white.
#include "car_common.gdshaderinc"
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 col : source_color = vec3(1.0);
uniform float rough = 0.5;
uniform float metal = 0.0;
uniform float nor_on = 0.0;
uniform float tyre = 0.0;
uniform float radius = 0.31;
uniform bool machined=false;
uniform float light = 0.0;
uniform vec4 rim = vec4(0.0);      // chosen colour of the rims, w = 1 when chosen
void vertex() { cp = VERTEX; scrape = 0.0; }
void fragment() {
	vec3 c = texture(alb, UV).rgb * col; vec3 m = texture(orm, UV).rgb; float r = m.g * rough; float me = m.b * metal; float d = length(cp.yz) / radius;
	float in_ = rim.w * (1.0 - smoothstep(0.66, 0.70, d)) * smoothstep(0.008, 0.05, dot(c, vec3(0.33))); c = mix(c, rim.rgb * mix(0.75, 1.15, smoothstep(0.03, 0.6, dot(c, vec3(0.33)))), in_); r = mix(r, 0.26, in_); me = mix(me, 0.30, in_);
	float t = tyre * smoothstep(0.68, 0.70, d); c = mix(min(c, vec3(mix(1.0, 0.50, tyre))), vec3(0.022), t); r = mix(max(r, 0.22 * tyre), 0.88, t); me *= 1.0 - t;
	float du = clamp(dirt * 0.7, 0.0, 0.6); c = mix(c, vec3(0.30, 0.25, 0.18), du * 0.55); r = mix(r, 0.9, du);
	// Moulded sidewall beads and tread. Filter fine detail when a wheel becomes small.
	float aa=fwidth(d)+.001;
	float close=1.-smoothstep(.046,.16,aa);
	float shoulder=smoothstep(.717,.78,d);
	float bead=1.-smoothstep(.004,.009+aa,abs(d-.795));
	float ridge=1.-smoothstep(.004,.009+aa,abs(d-.935));
	float angle=atan(cp.y,cp.z+.00001);
	float tread=step(.85,sin(angle*66.+abs(cp.x)*61.))*smoothstep(.94,.97,d);
	float lettering=smoothstep(.34,.88,sin(angle*12.))*step(.25,cos(angle*96.))*(1.-smoothstep(.012,.023+aa,abs(d-.86)));
	float relief=close*(bead*.52+ridge*.29+lettering*.22-tread*.25);
	c=mix(c,vec3(.014,.016,.019)*(1.+relief)+vec3(.025)*du,shoulder);
	r=mix(r,.78-relief*.14,shoulder);
	me*=1.-shoulder;
	float rim_area=(1.-smoothstep(.69,.73,d))*(1.-in_);
	c=mix(c,max(c,vec3(.057,.065,.084)),rim_area*.74);
	me=mix(me,.57,rim_area*.74);
	r=mix(r,.31,rim_area*.75);
	float lip=1.-smoothstep(.008,.015+aa,abs(d-.694));
	float bolts=1.-smoothstep(.017,.029+aa,length(vec2(abs(fract(angle*.795775)-.5)*.21,d-.162)));
	float metal_edge=max(lip,bolts)*close;
	c=mix(c,vec3(.44,.46,.48),metal_edge*.74);
	me=mix(me,.78,metal_edge);
	r=mix(r,.23,metal_edge);
	if(machined) {
		float face=smoothstep(.62,.97,abs(dot(NORMAL,normalize((VIEW_MATRIX*MODEL_MATRIX)[0].xyz))));
		float edge=max(lip,bolts)*close;
		vec3 alloy=mix(vec3(.025,.031,.039),vec3(.32,.35,.39),face);
		alloy*=.73+.22*smoothstep(.11,.49,d)+.045*cos(d*390.)*close;
		alloy=mix(alloy,vec3(.014,.018,.021),1.-smoothstep(.107,.118+aa,d));
		float band=1.-smoothstep(.003,.008+aa,abs(d-.098));
		float fastener=1.-smoothstep(.016,.023+aa,length(vec2(abs(fract(angle*.795775)-.5)*.19,d-.157)));
		alloy=mix(alloy,vec3(.078,.085,.092),fastener);
		alloy=mix(alloy,vec3(.69,.71,.74),max(band,edge*.88));
		alloy+=vec3(.11)*smoothstep(.94,1.,face)*smoothstep(.18,.28,d);
		float amount=(1.-smoothstep(.69,.721,d))*(1.-in_);
		c=mix(c,alloy,amount);
		me=mix(me,.78,amount);
		r=mix(r,.32-.12*face+.16*du,amount);
	}	if (rim.w < 0.5 && !machined) { float bright = smoothstep(0.30, 0.55, max(c.r, max(c.g, c.b))) * (1.0 - shoulder); c = mix(c, c * 0.62, bright); me = mix(me, 0.72, bright); r = mix(r, 0.33, bright); }   // silver, not white paper
	ALBEDO = c; ROUGHNESS = clamp(r, 0.05, 1.0); METALLIC = me; AO = m.r; SPECULAR = mix(0.5, 0.16, shoulder);
	if (nor_on > 0.5) NORMAL_MAP = texture(nor, UV).rgb;
	if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL;   // some files have the tyre inside out
}
