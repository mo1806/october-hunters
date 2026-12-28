shader_type spatial;
instance uniform float heat=0.;
uniform float radius=.18;
varying vec2 p;
void vertex(){p=VERTEX.xz/radius;}
void fragment(){
	float r=length(p);
	float theta=atan(p.y,p.x+.00001);
	vec2 lane=vec2(theta*4.456+r*2.2,r*8.);
	float hole=(1.-smoothstep(.12,.23,length(fract(lane)-.5)))*step(.56,r);
	float ring=smoothstep(.46,.51,r);
	ALBEDO=mix(vec3(.064),vec3(.375+.046*sin(r*121.)),ring)*(1.-.96*hole);
	METALLIC=.78;
	ROUGHNESS=.34;
	EMISSION=vec3(3.6,.36,.033)*smoothstep(.39,.99,heat)*ring*(1.-hole);
}
