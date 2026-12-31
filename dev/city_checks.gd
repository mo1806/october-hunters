extends Node3D
# Fixed isolated views of the same distant blocks. Run with -- --phone --tag before
func _ready() -> void:
	Prefs.save_off = true
	Prefs.d.quality = 1
	var args := OS.get_cmdline_user_args()
	var tag := args[args.find("--tag")+1].get_file() if args.has("--tag") else "city"
	var piece := preload("res://world/corridor.gd").new()
	piece.world = preload("res://world/whole.gd").new()
	piece.world.hold = not args.has("--serial")
	piece.W = JSON.parse_string(FileAccess.get_file_as_string("res://data/w/p2.json"))
	piece.rng.seed = 40
	var warmup := Weather.warm(self)
	for frame in 5: await get_tree().process_frame
	warmup.free()
	var start := Time.get_ticks_usec()
	piece._town()
	var built := Time.get_ticks_usec()
	Merge.run(piece)
	var end := Time.get_ticks_usec()
	var signature := 0
	var triangles := 0
	for m in piece.get_children():
		var a: Array = m.mesh.surface_get_arrays(0)
		signature = hash([signature, m.position, m.visibility_range_end, a])
		triangles += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
	print("CITY houses=", piece.W.far.size(), " make_ms=", (built-start)/1000, " merge_ms=", (end-built)/1000, " triangles=", triangles, " signature=", signature, " seed=", piece.rng.state)
	piece.world.free()
	add_child(piece)
	piece.activate_skyline()
	get_viewport().use_occlusion_culling = not args.has("--no-cull")
	print("OCCLUSION panels=", piece.skyline.indices.size() / 6 if piece.skyline else 0)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-48, -34, 0)
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 4500
	var focus := piece.v3(piece.W.far[0], 8)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/check"))
	for night in 2:
		RenderingServer.global_shader_parameter_set("night", float(night))
		sun.light_energy = 0.08 if night else 1.0
		for i in 2:
			cam.position = focus + [Vector3(36, 27, 60), Vector3(-500, 80, 400)][i]
			cam.look_at(focus)
			for frame in 25: await get_tree().process_frame
			RenderingServer.force_draw(false)
			var img := get_viewport().get_texture().get_image()
			img.save_png("res://build/check/%s-%d-%d.png" % [tag, night, i])
			print("VIEW ",night," ",i," ",hash(img.get_data()))
	get_tree().quit()
