shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled, cull_back;
instance uniform vec2 box = vec2(1.8, 4.4);
instance uniform vec4 axles = vec4(.75,-1.3,.75,1.3);
instance uniform vec2 grow = vec2(0.0);   // x: metres added on every side for the shadow the sun throws where there are no real ones, y: how long it is
global uniform float night;
global uniform float wet;
varying flat vec2 sun;
void vertex(){ vec3 d=vec3(.788,0.,-.616)*grow.y; sun=vec2(dot(d,normalize(MODEL_MATRIX[0].xyz)),dot(d,normalize(MODEL_MATRIX[2].xyz)));
	if(grow.y>0.){   // so wide that it would dip into the road when the car leans: held flatter and a little nearer to the eye
		vec4 w=MODEL_MATRIX*vec4(VERTEX,1.); w.y=mix(MODEL_MATRIX[3].y,w.y,.4); vec4 v=VIEW_MATRIX*w; v.xyz*=.972; POSITION=PROJECTION_MATRIX*v;
	} else POSITION=PROJECTION_MATRIX*(MODELVIEW_MATRIX*vec4(VERTEX,1.)); }
void fragment(){
	vec2 pos=(UV-.5)*(box+.9+grow.x*2.);
	float thrown=0.;
	if(grow.y>0.){ float t=clamp(dot(pos,sun)/dot(sun,sun),0.,1.); vec2 e=abs(pos-sun*t)-box*.5+.3+.16*t; thrown=.56*(1.-smoothstep(-.12,.1+.22*t,length(max(e,vec2(0.)))+min(max(e.x,e.y),0.)-.3))*(1.-night)*(1.-wet); }
	pos.x=abs(pos.x);
	vec2 q=abs(pos)-box*.5+.35;
	float d=length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-.35;
	vec2 a=(pos-axles.xy)/vec2(.19,.25);
	vec2 b=(pos-axles.zw)/vec2(.19,.25);
	float contact=exp(-min(dot(a,a),dot(b,b)));
	float shadow=.91*pow(1.-smoothstep(-.51,.36,d),1.4);
	ALBEDO=vec3(.002,.003,.004);
	ALPHA=1.-(1.-shadow)*(1.-.94*contact)*(1.-thrown);
}
