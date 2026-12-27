extends Node3D
# Turns every heavy PC effect on, saves a picture and prints the frame time.
var t := 0.0
var n := 0
var tag := ""
func box(size: Vector3, pos: Vector3, col: Color, rough: float, metal := 0.0) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	var s := StandardMaterial3D.new()
	s.albedo_color = col
	s.roughness = rough
	s.metallic = metal
	b.material = s
	m.mesh = b
	m.position = pos
	add_child(m)
func _ready() -> void:
	var fx := OS.get_cmdline_user_args()
	get_viewport().use_taa = fx.has("taa")
	tag = "_".join(fx) if fx.size() else "base"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = PhysicalSkyMaterial.new()
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.sdfgi_enabled = fx.has("sdfgi")
	e.ssr_enabled = fx.has("ssr")
	e.ssao_enabled = fx.has("ssao")
	e.ssil_enabled = fx.has("ssil")
	e.glow_enabled = fx.has("glow")
	e.volumetric_fog_enabled = fx.has("volumetric_fog")
	e.volumetric_fog_density = 0.004
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, 40, 0)
	sun.shadow_enabled = true
	add_child(sun)
	box(Vector3(20, 0.2, 300), Vector3(0, -0.1, -100), Color(0.05, 0.05, 0.05), 0.15)
	for i in 24:
		box(Vector3(6, 8 + i % 5 * 4, 9), Vector3(-15 if i % 2 else 15, 4, -i * 11), Color.from_hsv(i / 24.0, 0.4, 0.7), 0.8)
	box(Vector3(1.8, 0.8, 4.4), Vector3(0, 0.7, -6), Color(0.6, 0.02, 0.02), 0.2, 0.6)
	var c := Camera3D.new()
	c.position = Vector3(2.5, 1.8, 2)
	add_child(c)
	c.look_at(Vector3(0, 1, -10))
func _process(d: float) -> void:
	n += 1
	if n > 60: t += d
	if n == 2460:
		print("GPU ", RenderingServer.get_video_adapter_name(), " | ", RenderingServer.get_current_rendering_driver_name(), " | ", RenderingServer.get_current_rendering_method())
		print("size ", get_viewport().get_visible_rect().size, " avg ms ", t / 2400.0 * 1000.0, " fps ", 2400.0 / t)
		get_viewport().get_texture().get_image().save_png("user://gpu_%s.png" % tag + "")
		print(ProjectSettings.globalize_path("user://gpu_%s.png" % tag + ""))
		get_tree().quit()
