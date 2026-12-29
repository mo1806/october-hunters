extends Node
# The menu picture of every car (assets/ui/cars), or of some (menu=id,id), or with an id: that car from six sides, one from the driver's seat.
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var some := Array(a[0].substr(5).split(",")) if a.size() and a[0].begins_with("menu=") else []; var one := a.size() > 0 and some.is_empty(); get_window().size = Vector2i(960, 540); var v := SubViewport.new(); v.size = Vector2i(960, 540) if one else Vector2i(640, 360); v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.transparent_bg = not one; v.msaa_3d = Viewport.MSAA_4X; add_child(v)
	var e := Environment.new(); e.sky = Sky.new(); var m := PanoramaSkyMaterial.new(); m.panorama = load("res://assets/sky/qwantani_late_afternoon_puresky.hdr"); e.sky.sky_material = m; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.background_mode = Environment.BG_SKY if one else Environment.BG_CLEAR_COLOR; e.sky_rotation = Vector3(0, 2.2, 0)
	var w := WorldEnvironment.new(); w.environment = e; v.add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-38, 150, 0); s.light_energy = 3.4 if not one else 2.2; e.tonemap_exposure = 1.45 if not one else 1.0; s.shadow_enabled = true; v.add_child(s)
	if one: var p := PlaneMesh.new(); p.size = Vector2(60, 60); var f := MeshInstance3D.new(); f.mesh = p; f.material_override = Build.flat(Color(0.12, 0.12, 0.12), 0.9); v.add_child(f)
	var c := Camera3D.new(); v.add_child(c); c.fov = 15 if not one else 32; c.near = 0.05
	DirAccess.make_dir_recursive_absolute("res://assets/ui/cars")
	for id: String in ([a[0]] if one else some if some.size() else Garage.SPECS.keys()):
		var mo := Car.model(id, Garage.PAINTS[int(a[1]) if a.size() > 1 else [0, 1, 3, 1, 5, 2, 1, 5][Garage.SPECS.keys().find(id) % 8]], 0.03); var n: Node3D = mo.node; v.add_child(n)
		if one: Car.people(n, id, "sport", "hoodie")
		var big: Vector3 = n.get_meta("size"); var shots: Dictionary = {"": Vector3(-5.6, 1.7, -6.6)} if not one else {"f34": Vector3(-4.6, 1.5, -5.4), "r34": Vector3(4.6, 1.7, 5.4), "side": Vector3(-7.4, 0.9, 0), "front": Vector3(0, 0.9, -7), "back": Vector3(0, 1.0, 7), "far": Vector3(-20, 3, -24)}
		if a.has("near"): shots = {"n1": [Vector3(-1.5, 1.1, -3.4), Vector3(-0.5, 0.7, -2)], "n2": [Vector3(-2.6, 1.5, -0.6), Vector3(-0.8, 1.1, 0)], "n3": [Vector3(1.7, 1.2, 3.6), Vector3(0.4, 0.9, 2)], "n4": [Vector3(-2.2, 0.7, -2.0), Vector3(-0.8, 0.4, -1.2)]}; v.size = Vector2i(1280, 720)
		for k in shots:
			if shots[k] is Array: c.position = shots[k][0]; c.look_at(shots[k][1])
			else: c.position = shots[k] * (1.0 if one else maxf(big.z, big.y * 2.7) / 4.4 * 1.13); c.look_at(Vector3(0, big.y * 0.45, 0))
			for i in 8:
				await get_tree().process_frame
				if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
			var g := v.get_texture().get_image()
			if one: g.save_png("user://ca_%s_%s.png" % [id, k])
			else: g.resize(320, 180, Image.INTERPOLATE_LANCZOS); g.save_webp("res://assets/ui/cars/%s.webp" % id, true, 0.88)
		n.queue_free(); await get_tree().process_frame
	get_tree().quit()
