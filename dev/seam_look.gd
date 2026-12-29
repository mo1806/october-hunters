extends Node3D
# Flat pictures of every car from the left and from above, to read the lines of its doors, bonnet and boot (data/doors.json). Args: car ids or nothing for all. Into OUT.
func _ready() -> void:
	get_tree().create_timer(75.0).timeout.connect(func(): print("SEAM out of time"); get_tree().quit())
	var ids := OS.get_cmdline_user_args(); if ids.is_empty(): ids = PackedStringArray(Garage.SPECS.keys())
	var v := SubViewport.new(); v.size = Vector2i(1700, 640); v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.msaa_3d = Viewport.MSAA_4X; add_child(v)
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.5, 0.6, 0.7); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.6; w.environment = e; v.add_child(w)
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.7, -0.9, 0); s.light_energy = 1.5; v.add_child(s); var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 640 / 330.0; v.add_child(cam); cam.make_current()
	for id: String in ids:
		if not ResourceLoader.exists("res://assets/cars/%s.scn" % id): print("SEAM no ", id); continue
		var mo := Car.model(id, Color(0.55, 0.55, 0.55), 0.0); var n: Node3D = mo.node; v.add_child(n)
		for k in 2:
			if k == 0: cam.transform = Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-8, 0.85, 0))   # from the left, the nose to the left of the picture
			else: cam.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3.UP), Vector3(0, 8, 0))
			for i in 4:
				await get_tree().process_frame
				if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
			v.get_texture().get_image().save_png(OS.get_environment("OUT") + "/seam_%s_%d.png" % [id, k])
		print("SEAM ", id, " ", n.get_meta("size"), " ", n.get_meta("wheels")); n.queue_free(); await get_tree().process_frame
	get_tree().quit()
