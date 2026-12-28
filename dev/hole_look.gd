extends Node3D
func _ready() -> void:
	get_window().size = Vector2i(960, 540); var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w)
	while not w.has_node("Mono"): await get_tree().process_frame
	Prefs.save_off = true; Prefs.d.quality = 1; var c := Camera3D.new(); add_child(c); c.make_current(); c.far = 5000; c.near = 0.1; c.position = w.lane_frame(458.0, -2.0).origin + Vector3.UP * 1.6; c.look_at(w.lane_frame(540.0, 6.0).origin + Vector3.UP * 6)
	var at: Vector3 = w.lane_frame(500.0, 7.0).origin; var cols := [Color.RED, Color.GREEN, Color.BLUE, Color.YELLOW, Color.MAGENTA, Color.CYAN]; var k := 0
	print("AT ", at)
	for n in w.get_children():
		if not n is MeshInstance3D: continue
		var g: AABB = n.global_transform * n.get_aabb()
		if g.position.y > 8 and g.end.y > 11 and g.grow(5).has_point(Vector3(at.x, g.get_center().y, at.z)):
			var v: PackedVector3Array = n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; var near := 0
			for q in v: near += int(Vector2(q.x + n.position.x - at.x, q.z + n.position.z - at.z).length() < 40)
			print("NEAR %s verts %d close %d colour %s range %.0f shadow %d surf %s" % [n.position, v.size(), near, cols[k % 6], n.visibility_range_end, n.cast_shadow, n.mesh.get_surface_count()]); n.material_override = Build.flat(cols[k % 6], 0.5); k += 1
	Prefs.apply(w, get_viewport())
	for z in 6: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://hole0.png"); get_tree().quit()
