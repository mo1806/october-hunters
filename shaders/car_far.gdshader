shader_type spatial;
render_mode cull_disabled;
// A whole car in one piece, for distance: colour in the vertices, alpha = how much of it is body paint, uv = roughness and metal.
uniform vec3 paint : source_color = vec3(0.7);
uniform float dirt = 0.2;
uniform float van = 0.0;
varying vec3 cp;
void vertex() { cp = VERTEX; }
void fragment() { vec3 c = mix(COLOR.rgb, paint, COLOR.a); float g = 0.0; if (van > 0.5) { float win = smoothstep(1.13, 1.15, cp.y) * smoothstep(1.66, 1.64, cp.y); g = win * (cp.z < -1.9 || abs(fract(cp.z / 1.02 + 0.1) - 0.5) > 0.04 ? 1.0 : 0.0); c = mix(c, vec3(0.012, 0.016, 0.018), g); c = mix(c, vec3(0.03), step(cp.y, 0.30)); } ALBEDO = mix(c, vec3(0.30, 0.25, 0.18), dirt * 0.22); ROUGHNESS = mix(clamp(UV.x + dirt * 0.15, 0.05, 1.0), 0.08, g); METALLIC = UV.y; }
