shader_type spatial;
void fragment() { float s = sin(UV.x * 6.2832 * 7.0 + sin(UV.y * 40.0) * 0.5 + sin(UV.y * 17.0 + UV.x * 60.0) * 0.4); ALBEDO = mix(vec3(0.16, 0.30, 0.07), vec3(0.015, 0.07, 0.015), smoothstep(-0.2, 0.35, s)); ROUGHNESS = 0.35; }
