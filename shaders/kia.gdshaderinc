// Part numbers match Body surfaces on the two 2011 cars. Lamps stay in mesh space
// when panels dent. Do not brighten the entire reflector when the brake is applied.
uniform int kia_part = 0;
instance uniform float traffic_brake = 0.;
void kia_light(vec3 pos, float paint_mask, inout vec3 base, inout float metalness,
		inout float gloss, inout float lacquer, inout vec3 glow) {
	float x=abs(pos.x), y=pos.y, z=pos.z;
	bool mpv=kia_part>=20;
	float aa=min(.005, .0008+fwidth(y));
	if(kia_part==11 && x>.695 && y>.30 && y<.97 && z> -1.09 && z<1.22) {
		float cut=max(.0,.79-y);
		float rear=1.12-.61*smoothstep(.0,.60,cut);
		float gap=min(abs(z-.128),min(abs(z+.938-.11*cut),abs(z-rear)));
		if(z>-.89 && z<.58)gap=min(gap,abs(y-.317));
		float seam=(1.-smoothstep(.0008,.002+.68*aa,gap))*smoothstep(.735,.766,x);
		base*=1.-.78*seam;
		glow*=1.-.76*seam;
		gloss=mix(gloss,.62,seam);
		lacquer*=1.-seam;
	}
	if(kia_part==11 && z>2.11 && y<.342-.11*pow(x/.74,8.) && x<.72) {
		base=vec3(.019,.022,.026);
		metalness=.14; gloss=.55; lacquer=.03; glow*=.06;
	}
	if(kia_part==13 || kia_part==23) {
		float arc=(x-.40)*.16;
		float u=mpv ? x-.785+.36*(2.05-z) : x-.62+.48*(2.06-z);
		float v=y-(mpv ? .89 : .823);
		vec2 uv=vec2(u,v);
		float field=mpv ? length(vec2(u*1.19,v*.81)) : length(vec2(u*.63,v));
		float radius=mpv ? .076 : .051;
		float ring=1.-smoothstep(.005,.009+aa,abs(field-radius));
		float strip=mpv ? 1.-smoothstep(.005,.011+aa,abs(abs(v)-.108)) :
			1.-smoothstep(.005,.011+aa,abs(y-.849-arc*.84));
		float facets=.5+.5*cos(u*340.)*cos(y*290.);
		float bulbs=1.-smoothstep(.08,.46,length(fract(uv*vec2(47.,62.))-.5));
		float lit=max(ring,strip);
		float clear=mpv ? smoothstep(1.017,1.025,y)*(1.-smoothstep(1.09,1.097,y)) :
			(1.-smoothstep(.474,.49,x))*(1.-smoothstep(.012,.019,abs(y-.823)));
		if(y>1.4){lit=.65;clear=0.;}
		base=mix(vec3(.155,.0025,.004)*(.64+.55*facets+lit),vec3(.24,.26,.28)*(.6+.45*facets),clear);
		metalness=.32; gloss=.26; lacquer=.55;
		glow=vec3(1.,.009,.002)*(.035+lit*(.88+night*.4)+max(light,traffic_brake)*(.25+.40*bulbs+.48*lit))*(1.-clear);
	}
	bool sedan_lens=kia_part==11 && z< -1.61 && x>.337 && y>.655 && y<.852 && paint_mask<.46;
	if(kia_part==24 || sedan_lens) {
		vec2 p=vec2(x,y);
		vec2 a=p-(mpv ? vec2(.748,.869) : vec2(.607,.743));
		vec2 b=p-(mpv ? vec2(.662,.845) : vec2(.462,.734));
		a.x*=mpv ? 1.17:1.09;
		float r=mpv ? .048:.044;
		vec2 q=length(a)<length(b)*1.21 ? a : b*1.21;
		float d=length(q);
		float cut=1.-smoothstep(r+.007,r+.01+aa,d);
		float rim=1.-smoothstep(.002,.0045+aa,abs(d-r));
		float core=1.-smoothstep(.002,.029,d);
		float spokes=pow(abs(cos(12.*atan(q.y,q.x+.00001))),4.);
		float lens=1.-smoothstep(.027,.031+aa,d);
		float line=mpv ? y-.795 : y-.685-.12*max(0.,x-.55);
		float guide=1.-smoothstep(.002,.005+aa,abs(line));
		float amber=mpv ? smoothstep(.941,.955,y)*smoothstep(.663,.674,x) : smoothstep(.741,.77,x);
		float flutes=.5+.5*cos((x+z*.25)*420.);
		base=mix(vec3(.026,.033,.044)*(.8+flutes*.37),vec3(.24,.27,.31)*(.35+.65*spokes),cut);
		base=mix(base,vec3(.012,.035,.067)+vec3(.23)*smoothstep(.005,.03,q.y),lens);
		base+=vec3(.48)*rim;
		base=mix(base,vec3(.61,.134,.006)*(.65+.5*flutes),amber);
		glow=vec3(.68,.84,1.)*(guide*1.52+rim*.74+core*(1.55+night*5.)+cut*.07)*(1.-amber);
		glow+=vec3(.73,.143,.006)*amber*(.28+.22*flutes);
		metalness=.58; gloss=.14; lacquer=.85;
	}
	if ((kia_part==11 || kia_part==25) && z< -1.93 && y<.59){
		float d=length(vec2(x,y)-(mpv ? vec2(.701,.519) : vec2(.661,.373)));
		float cap=1.-smoothstep(.042,.057,d);
		float bezel=1.-smoothstep(.002,.006+aa,abs(d-.038));
		base=mix(base,vec3(.035,.048,.06)+bezel*vec3(.35),cap);
		glow=mix(glow,vec3(.8,.9,1.)*(.13*bezel+(1.-smoothstep(.004,.028,d))*(.51+night*2.1)),cap);
	}
}
