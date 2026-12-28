extends Node3D
# Which part of a downloaded car each material covers: that one red, the rest grey. Args: file ids in assets/cars/src. Pictures to OUT.
func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(480, 270)); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.75, 0.8, 0.85); e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.7; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var w := WorldEnvironment.new(); w.environment = e; add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 40, 0); add_child(s); var c := Camera3D.new(); add_child(c); c.fov = 32
	for id in OS.get_cmdline_user_args():
		var d := GLTFDocument.new(); var st := GLTFState.new(); d.append_from_file("res://assets/cars/src/%s.glb" % id, st); var n: Node3D = d.generate_scene(st); add_child(n); var b := AABB(); var first := true; var by := {}
		for q: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var x := q.global_transform * q.get_aabb(); b = x if first else b.merge(x); first = false
			for k in q.mesh.get_surface_count(): var m := q.mesh.surface_get_material(k); by.get_or_add(m.resource_name, []).append([q, k])
		var z := 4.6 / b.size.z; n.scale *= z; n.position = -Vector3(b.get_center().x, b.position.y, b.get_center().z) * z; var grey := Build.flat(Color(0.5, 0.5, 0.5, 0.10), 0.9); grey.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; var red := Build.flat(Color(0.9, 0.05, 0.02), 0.6); red.cull_mode = BaseMaterial3D.CULL_DISABLED
		for k in by: for q in by[k]: q[0].set_surface_override_material(q[1], grey)
		var i := 0
		for k in by:
			for q in by[k]: q[0].set_surface_override_material(q[1], red)
			for side in [1, -1]:
				c.position = Vector3(5.2, 2.1, -5.6 * side); c.look_at(Vector3(0, 0.6, 0)); for f in 3: await get_tree().process_frame
				await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s_%02d_%d.jpg" % [OS.get_environment("OUT"), id, i, int(side < 0)])
			print("MAT ", id, " ", i, " ", k); for q in by[k]: q[0].set_surface_override_material(q[1], grey)
			i += 1
		n.queue_free(); await get_tree().process_frame
	get_tree().quit()
