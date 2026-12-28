shader_type canvas_item;
render_mode unshaded;
uniform float sweep;
void fragment(){
	vec4 c=COLOR;
	float h=smoothstep(.448,.627,SCREEN_UV.y);
	vec3 ink=mix(vec3(1.,.96,.86),vec3(1.,.975,.91),h);
	if(SCREEN_UV.y>.5)ink=mix(vec3(1.,.84,.23),vec3(1.,.24,.097),h);
	float flash=exp(-abs(SCREEN_UV.x+SCREEN_UV.y*.29-sweep)*24.);
	COLOR=vec4(mix(ink,vec3(1.),flash*.8),c.a);
}
