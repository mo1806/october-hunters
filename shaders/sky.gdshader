shader_type sky;
// The photographed sky. What shines back from cars, glass and shade sees sunlit ground below the horizon, not more sky.
uniform sampler2D panorama : filter_linear, source_color, hint_default_black;
uniform vec3 ground = vec3(0.40, 0.335, 0.26);
void sky() {
	vec3 c = texture(panorama, SKY_COORDS).rgb;
	if (AT_CUBEMAP_PASS) c = mix(ground, c, smoothstep(-0.06, 0.03, EYEDIR.y));
	COLOR = c;
}
