extends Node3D
# Pictures of the far shape of traffic cars at each step of simplification, side by side, large. Args: names. Writes user://far_steps.png
func _ready() -> void:
	get_window().size = Vector2i(1500, 1000); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.5, 0.55, 0.6); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_energy = 0.6; add_child(e)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.8, 0.6, 0); add_child(l); var y := 0
	for id in OS.get_cmdline_user_args():
		var o: ArrayMesh = load("res://assets/light/%s_far.res" % id); var n: Node = load("res://assets/cars/%s.scn" % id).instantiate(); var mt: Material = n.get_node("Far").mesh.surface_get_material(0); n.free()
		var d := RenderingServer.mesh_get_surface(o.get_rid(), 0); var w := 2 if d.vertex_count <= 65536 else 4; var sets := [null]; for q in d.lods: sets.append(q.index_data)
		for i in sets.size():
			var a := o.surface_get_arrays(0)
			if sets[i] != null: var b: PackedByteArray = sets[i]; var ix := PackedInt32Array(); for j in range(0, b.size(), w): ix.append(b.decode_u16(j) if w == 2 else b.decode_u32(j)); a[Mesh.ARRAY_INDEX] = ix
			var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var x := MeshInstance3D.new(); x.mesh = m; x.material_override = mt; add_child(x); x.position = Vector3(i * 6.0 - 6.0, -y * 3.4 + 3.4, 0); x.rotation.y = 2.4
		y += 1
	var c := Camera3D.new(); c.position = Vector3(0, 1.5, 22); c.fov = 32; add_child(c); c.look_at(Vector3(0, 0.6, 0))
	for i in 12: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("user://far_steps.png"); get_tree().quit()
