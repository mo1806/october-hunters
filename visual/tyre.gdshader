shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	float r=length(p.yz);
	float a=atan(p.y,p.z+.000001);
	float aa=fwidth(r)+.0001;
	float near_detail=1.-smoothstep(.008,.055,aa);
	float groove=abs(fract(p.x*2.)-.5);
	float shoulder=smoothstep(.956,.992,r);
	float cut=1.-smoothstep(.042,.06+fwidth(p.x),groove);
	float slot=smoothstep(.84,.97,sin(72.*a+abs(p.x)*4.5))*smoothstep(.28,.7,abs(p.x));
	float bead=1.-smoothstep(.002,.006+aa,min(abs(r-.794),abs(r-.931)));
	float rib=smoothstep(.825,.835,r)*(1.-smoothstep(.91,.92,r))*max(0.,cos(a*320.))*.11;
	float mould=bead*.42+rib-shoulder*max(cut*.78,slot*.64);
	ALBEDO=vec3(.016,.018,.021)*(1.+mould*near_detail);
	ROUGHNESS=.74-.14*mould*near_detail;
	if (!FRONT_FACING) NORMAL=-NORMAL;
}
