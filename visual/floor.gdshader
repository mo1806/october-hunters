shader_type spatial;
uniform sampler2D concrete : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
varying vec2 local;
void vertex(){local=VERTEX.xz;}
float strip(float d, float w){float a=fwidth(d)+0.0001;return 1.0-smoothstep(w-a,w+a,abs(d));}
void fragment(){
	vec2 p=local;
	vec3 grain_c=texture(concrete,p*0.29).rgb;
	vec3 tint=vec3(.024,.031,.041)*(0.53+grain_c.r*1.6);
	vec2 cell=abs(fract(p/1.6+0.5)-0.5)*1.6;
	float seam=min(cell.x,cell.y);
	float r=length(p);
	float a=atan(p.y,p.x);
	float rim=strip(r-3.25,0.013)+strip(r-3.38,0.009);
	float tick=strip(r-3.315,0.037)*strip(fract(a*28.64789)-0.5,0.06);
	float arc=strip(r-3.31,0.055)*smoothstep(0.72,0.74,cos(4.0*a+1.1));
	float paint=clamp(tick+rim+arc,0.,1.);
	float platform=1.-smoothstep(3.25,3.27,r);
	tint*=1.+0.34*platform;
	tint*=1.-0.6*strip(seam,0.005)*(1.-platform);
	tint*=1.-0.9*strip(r-3.19,0.028);
	tint=mix(tint,vec3(.88,.46,.034),paint);
	float under = length(p/vec2(1.03,2.33));
	tint*=.19+.81*smoothstep(.52,1.36,under);
	ALBEDO=tint;
	METALLIC=mix(0.24,0.05,paint);
	ROUGHNESS=0.155+grain_c.g*0.22+0.14*paint;
	NORMAL_MAP=texture(grain,p*0.29).rgb;
	NORMAL_MAP_DEPTH=0.07;
	SPECULAR=0.45;
}
