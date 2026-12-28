extends Node3D
# Bumpers and mirrors coming off. Args: car ids. Picture user://loss.png: hanging, gone in front, gone behind with the pieces on the road.
func _ready() -> void:
	var ids := OS.get_cmdline_user_args(); DisplayServer.window_set_size(Vector2i(1600, 900)); var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.5, 0.6, 0.7); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.7, 0.75, 0.8); e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; w.environment = e; add_child(w)
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.8, 0.6, 0); s.light_energy = 2.0; s.shadow_enabled = true; add_child(s); var f := StaticBody3D.new(); var h := CollisionShape3D.new(); h.shape = WorldBoundaryShape3D.new(); f.add_child(h); add_child(f)
	var p := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(400, 400); pm.material = Build.flat(Color(0.12, 0.12, 0.12), 0.9); p.mesh = pm; add_child(p); Prefs.d.quality = 1; var cam := Camera3D.new(); add_child(cam); cam.fov = 42; cam.make_current(); var x := 0.0
	for id in ids:
		var row := []
		for k in 3:
			var c := Car.make(id, Garage.PAINTS[[3, 1, 6][k]]); add_child(c); c.global_position = Vector3(x + k * 3.6, 0.05, 0); c.rotation.y = PI if k == 2 else 0.0
			row.append(c)
		for i in 40: await get_tree().physics_frame
		row[0].add_dent(Vector3(0.5, 0.5, -row[0].size.z * 0.48), Vector3(-1, 0, 8)); Car.Loss.judge(row[0]); print(id, " hang ", row[0].lost)
		row[1].add_dent(Vector3(0.3, 0.5, -row[1].size.z * 0.48), Vector3(-1, 0, 13)); row[1].add_dent(Vector3(row[1].size.x * 0.48, 0.9, -0.6), Vector3(-4, 0, 0)); Car.Loss.judge(row[1]); print(id, " gone ", row[1].lost)
		row[2].add_dent(Vector3(0.3, 0.5, row[2].size.z * 0.48), Vector3(-1, 0, -13)); row[2].add_dent(Vector3(-row[2].size.x * 0.48, 0.9, -0.6), Vector3(4, 0, 0)); Car.Loss.judge(row[2]); print(id, " gone ", row[2].lost)
		for i in 100: await get_tree().physics_frame
		cam.position = Vector3(x + 3.6, 2.8, -10.5); cam.look_at(Vector3(x + 3.6, 0.3, 0))
		for i in 8:
			await get_tree().process_frame
			if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
		await RenderingServer.frame_post_draw if DisplayServer.window_can_draw() else get_tree().process_frame; get_viewport().get_texture().get_image().save_png("user://loss_%s.png" % id); x += 30.0
	get_tree().quit()
