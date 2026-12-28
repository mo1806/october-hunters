shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture,repeat_disable,filter_linear;
uniform float speed;
void fragment() {
	vec2 ray=SCREEN_UV-vec2(.5,.46);
	float k=smoothstep(.17,.59,length(ray))*speed;
	vec3 c=textureLod(scene,SCREEN_UV,0.).rgb*.35;
	for(int i=1;i<=5;i++) c+=textureLod(scene,SCREEN_UV-ray*k*.008*float(i),0.).rgb*.13;
	COLOR=vec4(c,1.);
}
