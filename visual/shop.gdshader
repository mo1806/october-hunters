shader_type spatial;
global uniform float night;
varying vec3 local_view;
void vertex(){
	vec3 view=(inverse(MODELVIEW_MATRIX)*vec4(0.,0.,0.,1.)).xyz-VERTEX;
	local_view=vec3(dot(view,TANGENT),view.y,dot(view,NORMAL));
}
float line_at(float x,float width){
	float aa=fwidth(x)*.55+.001;
	return 1.-smoothstep(width-aa,width+aa,abs(x));
}
void fragment(){
	vec2 cell=vec2(1.54,3.52);
	vec2 uv=UV/cell;
	float frame=max(line_at((fract(uv.x+.5)-.5)*cell.x,.032),line_at(UV.y-3.63,.043));
	float id=floor(uv.x);
	float k=fract(sin(id*178.73)*718.12);
	// Recessed retail interiors seen through dark glass with view-dependent parallax.
	vec2 room=UV+vec2(0.,1.75)-local_view.xy/max(.05,abs(local_view.z))*2.2;
	float post=line_at((fract(room.x/3.+.5)-.5)*3.,.095);
	float light=line_at(room.y-2.92,.045)*(1.-post);
	float shelf=line_at((fract(room.y*2.5)-.5)*.4,.032)*step(room.y,2.)*step(.35,room.y);
	vec3 interior=mix(vec3(.064,.039,.024),vec3(.26,.123,.056),shelf)*(1.-post*.8);
	interior+=vec3(1.,.56,.23)*(light*.91+.12*smoothstep(1.5,3.6,room.y));
	vec2 product=fract(room*vec2(5.4,2.5));
	float goods=step(.13,product.x)*step(product.x,.86)*step(.08,product.y)*step(product.y,.63)*step(room.y,2.)*step(.35,room.y);
	interior+=mix(vec3(.41,.105,.029),vec3(.12,.27,.25),fract(sin(floor(room.x*5.4))*531.))*goods*(1.-post);
	vec2 table=UV+vec2(0.,1.75)-local_view.xy/max(.05,abs(local_view.z))*.84;
	float desk=abs(mod(table.x,3.7)-1.85);
	float silhouette=max(step(desk,.83)*line_at(table.y-.85,.058),step(desk,.06)*step(table.y,.85));
	interior=mix(interior,vec3(.021,.012,.009),silhouette);
	interior+=vec3(1.,.61,.31)*step(desk,.235)*line_at(table.y-2.33,.093)*.9;
	float sky=smoothstep(1.,3.94,UV.y);
	vec3 tint=mix(vec3(.035,.055,.061),vec3(.09,.15,.195),sky);
	ALBEDO=mix(tint*(.7+.32*k),vec3(.022),frame);
	EMISSION=interior*(.42+night*2.0)*(1.-frame);
	ROUGHNESS=mix(.105+k*.045,.35,frame);
	METALLIC=mix(.36,.58,frame);
	SPECULAR=.68;
}
