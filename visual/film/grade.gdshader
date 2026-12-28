shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float clock;
uniform float velocity;
uniform float dusk;
uniform float flare;
uniform float title;
uniform float fade;
uniform float width;
void fragment(){
	vec2 p=SCREEN_UV;
	vec2 uv=p-.5;
	float r=dot(uv,uv);
	vec2 v=velocity*(uv+vec2(.0,-.035))*smoothstep(.012,.26,r)*.024;
	vec3 c=textureLod(frame,p,0.).rgb*.44;
	for(int i=1;i<=4;i++){
		c+=textureLod(frame,p-v*(float(i)*.25),0.).rgb*.14;
	}
	vec3 blur=textureLod(frame,p,3.7).rgb;
	vec3 light=textureLod(frame,p,5.4).rgb;
	c+=max(blur-.57,vec3(0.))*vec3(.37,.19,.26);
	c+=max(light-.52,vec3(0.))*vec3(.38,.19,.26);
	float l=dot(c,vec3(.28,.61,.11));
	c=mix(vec3(l),c,1.14);
	c=(c-.43)*1.082+.43;
	c+=vec3(.039,.036,.103)*pow(1.-clamp(l,0.,1.),2.);
	c+=vec3(.081,-.013,.056)*sin(clamp(l,0.,1.)*3.14159)*(.35+dusk*.65);
	c+=flare*vec3(.99,.44,.26)*exp(-length(vec2((p.x-.15)*.65,p.y-.46))*2.6);
	c*=1.-.48*smoothstep(.042,.44,r);
	c=mix(c,c*vec3(.38,.30,.48)+vec3(.023,.009,.037),title);
	float grain=fract(52.982*fract(dot(FRAGCOORD.xy+floor(clock*24.),vec2(.06711,.005837))));
	c+=(grain-.5)*.026;
	float border=max(.0,.5-width/4.54);
	c*=smoothstep(border,border+.0015,min(p.y,1.-p.y));
	COLOR=vec4(max(c,vec3(0.))*fade,1.);
}
