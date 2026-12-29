extends Node3D
# What is in a downloaded car file: outside, from behind, and from the driver's eye both ways. Args: file... Pictures go to $OUT, one sheet a car.
func _ready() -> void:
	var vp := SubViewport.new(); vp.size = Vector2i(800, 500); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.55, 0.6, 0.68); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.75; we.environment = e; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 35, 0); sun.light_energy = 1.1; vp.add_child(sun); var cam := Camera3D.new(); cam.near = 0.03; cam.far = 200; vp.add_child(cam); cam.make_current()
	for f in OS.get_cmdline_user_args():
		var d := GLTFDocument.new(); var st := GLTFState.new(); var name_ := f.get_file().get_basename()
		if d.append_from_file(f, st) != OK: print("GLB BAD ", name_); continue
		var root: Node3D = d.generate_scene(st); vp.add_child(root); await get_tree().process_frame
		var box := AABB(); var first := true; var tris := 0; var mats := {}; var names := []
		for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var b := m.global_transform * m.get_aabb(); box = b if first else box.merge(b); first = false; names.append(str(m.name).left(22))
			for s in m.mesh.get_surface_count():
				var a := m.mesh.surface_get_arrays(s); var n: int = (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3; tris += n; var mt := m.mesh.surface_get_material(s); var k := mt.resource_name if mt else "-"; mats[k] = mats.get(k, 0) + n
		var long := 2 if box.size.z > box.size.x else 0; var L: float = box.size[long]; var k := 4.5 / L; root.scale *= k; await get_tree().process_frame
		var c := box.get_center() * k; var h: float = box.size.y * k; var low: float = box.position.y * k; var fw := Vector3.BACK if long == 2 else Vector3.RIGHT; var side := fw.cross(Vector3.UP)
		print("GLB %s size %s tris %d parts %d\n  mats %s\n  parts %s" % [name_, box.size, tris, names.size(), str(mats).left(1500), str(names).left(500)])
		var views := []; var mid := Vector3(c.x, low, c.z)
		for q in [[fw * 4.6 + side * 3.4 + Vector3.UP * 1.9, Vector3.UP * 0.6, 42.0], [-fw * 4.6 - side * 3.4 + Vector3.UP * 1.9, Vector3.UP * 0.6, 42.0], [Vector3.UP * h * 0.80 - fw * 0.35, fw * 1.2 + Vector3.UP * h * 0.56, 92.0], [Vector3.UP * h * 0.80 + fw * 0.35, -fw * 1.2 + Vector3.UP * h * 0.56, 92.0]]:
			cam.fov = q[2]; cam.look_at_from_position(mid + q[0], mid + q[1])
			for i in 4: await get_tree().process_frame; RenderingServer.force_draw(false)
			views.append(vp.get_texture().get_image())
		var sheet := Image.create(1600, 1000, false, views[0].get_format())
		for i in 4: sheet.blit_rect(views[i], Rect2i(0, 0, 800, 500), Vector2i(i % 2 * 800, i / 2 * 500))
		sheet.save_jpg(OS.get_environment("OUT") + "/glb_%s.jpg" % name_, 0.88); root.queue_free(); await get_tree().process_frame
	print("DONE bad=0"); get_tree().quit()
