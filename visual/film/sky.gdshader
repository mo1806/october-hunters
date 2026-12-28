shader_type sky;
uniform float dusk=0.;
float hash2(vec2 v){return fract(sin(dot(v,vec2(18.712,54.81)))*34475.2);}
float noise2(vec2 v){
	vec2 f=fract(v); f=f*f*(3.-2.*f);vec2 i=floor(v);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+1.),f.x),f.y);
}
void sky(){
	vec3 ray=normalize(vec3(.97,.133,-.227));
	float d=length(EYEDIR-ray);
	float h=max(EYEDIR.y,0.);
	float warm=exp(-d*1.8);
	vec3 horizon=mix(vec3(1.57,.39,.28),vec3(3.7,1.1,.21),warm);
	vec3 mid=mix(vec3(.43,.098,.30),vec3(.94,.23,.28),warm);
	vec3 high=vec3(.027,.063,.182);
	vec3 col=mix(horizon,mid,smoothstep(.025,.24,h));
	col=mix(col,high,smoothstep(.09,.51,h));
	vec2 p=EYEDIR.xz*vec2(1.65,1.)/(h+.051);
	float cloud=noise2(p)*.51+noise2(p*2.3+1.5)*.29+noise2(p*5.5+4.3)*.14+noise2(p*11.8)*.06;
	float mask=smoothstep(.44,.68,cloud)*smoothstep(.018,.18,h);
	col=mix(col,mix(vec3(.96,.34,.29),vec3(.079,.05,.14),smoothstep(.45,.69,cloud))*(.49+warm*1.24),mask*.83);
	col+=vec3(1.,.39,.083)*(exp(-d*6.)*1.65+exp(-d*19.)*4.2);
	col+=vec3(1.,.8,.33)*(1.-smoothstep(.025,.027,d))*23.;
	col=mix(col,mix(vec3(.54,.079,.196),vec3(.007,.016,.067),smoothstep(0.,.32,h))+vec3(.21,.042,.10)*mask,dusk);
	if(AT_CUBEMAP_PASS) col=mix(vec3(.08,.04,.055),mix(col,vec3(.16,.19,.31),.42),smoothstep(-.06,.036,EYEDIR.y));
	COLOR=col;
}
