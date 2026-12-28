shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled, cull_back;
instance uniform vec2 box = vec2(1.8, 4.4);
instance uniform vec4 axles = vec4(.75,-1.3,.75,1.3);
void fragment(){
	vec2 pos=(UV-.5)*(box+.9);
	pos.x=abs(pos.x);
	vec2 q=abs(pos)-box*.5+.35;
	float d=length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-.35;
	vec2 a=(pos-axles.xy)/vec2(.19,.25);
	vec2 b=(pos-axles.zw)/vec2(.19,.25);
	float contact=exp(-min(dot(a,a),dot(b,b)));
	float shadow=.91*pow(1.-smoothstep(-.51,.36,d),1.4);
	ALBEDO=vec3(.002,.003,.004);
	ALPHA=1.-(1.-shadow)*(1.-.94*contact);
}
