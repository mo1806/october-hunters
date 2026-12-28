shader_type spatial;
global uniform float night;
varying vec3 ray;
void vertex(){
	vec3 v=(inverse(MODELVIEW_MATRIX)*vec4(0.,0.,0.,1.)).xyz-VERTEX;
	ray=vec3(dot(v,TANGENT),v.y,dot(v,NORMAL));
}
void fragment(){
	vec2 slope=ray.xy/max(.12,abs(ray.z));
	vec2 q=UV-slope*4.;
	vec2 b=UV-slope*1.3;
	float band=abs(mod(q.y+.25,4.2)-.25);
	float beam=(1.-smoothstep(.17,.28,band));
	float light=1.-smoothstep(.035,.099,abs(band-.32));
	float post=1.-smoothstep(.095,.145,abs(mod(b.x+2.2,4.4)-2.2));
	float spot=1.-smoothstep(.054,.113,length(vec2(mod(q.x,1.05)-.52,band-.53)));
	float pane=fract(sin(dot(floor(UV/vec2(1.57,1.53)),vec2(46.34,7.3)))*593.17);
	vec3 gold=vec3(1.,.55,.21);
	ALBEDO=mix(vec3(.024,.046,.061)*(.74+pane*.5),vec3(.13,.092,.05),post);
	EMISSION=gold*(beam*.15+light*.8+spot*2.+.055)*(1.-post*.9)*(.83+night*.91);
	ROUGHNESS=.097+pane*.035;
	METALLIC=.52;
	SPECULAR=.76;
}
