extends Node3D
# Fixed parking and streetlight views. Run with -- --phone --tag before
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
	piece._parked()
	var count := piece.get_child_count()
	Ads.mats()
	Ads.pick(7)
	piece.W.gantries = []
	piece._furniture()
	print("PARKED ",count," FURNITURE ",piece.get_child_count()-count)
	for child in piece.get_children():
		if child.has_meta("big") or not child is MultiMeshInstance3D or child.material_override is ShaderMaterial:
			child.free()
	piece.world.free()
	add_child(piece)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-48, -34, 0)
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 4500
	var focus := piece.v3(piece.W.slots[0], 1)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/check"))
	for night in 2:
		RenderingServer.global_shader_parameter_set("night", float(night))
		sun.light_energy = 0.08 if night else 1.0
		for i in 2:
			focus = piece.v3(piece.W.lamps[0], 11) if i else piece.v3(piece.W.slots[0], 1)
			cam.position = focus + [Vector3(6, 8, 15), Vector3(-4, 2, 9)][i]
			cam.look_at(focus)
			for frame in 25: await get_tree().process_frame
			RenderingServer.force_draw(false)
			var img := get_viewport().get_texture().get_image()
			img.save_png("res://build/check/%s-%d-%d.png" % [tag, night, i])
			print("VIEW ",night," ",i," ",hash(img.get_data()))
	get_tree().quit()
