extends SceneTree
# Repairs of the inside a model came with, run once on assets/cars/*.scn (own_inside.gd must have made "Inside" and "Steer" first):
#   godot --headless -s tools/inside_fix.gd
# octrs: it had only grey blocks; the 2024 car's inside (the same body shell and dashboard) goes in, in the black of the RS. oct24: its two screens
# shone grey over their pictures. f30, f80 (grey, dials in front of the passenger), lacetti (a stripped racing shell), leon, formentor (grey blocks):
# removed, vehicles/cabin.gd builds a real one there.
func _init() -> void:
	for id in ["oct24", "octrs", "f30", "f80", "lacetti", "leon", "formentor"]:
		var path := "res://assets/cars/%s.scn" % id; var n: Node3D = (load(path) as PackedScene).instantiate()
		if n.has_meta("inside_fixed"): print(id, " done before"); n.free(); continue
		match id:
			"oct24": lit(n.get_node("Inside").mesh)
			"octrs":
				var o: Node3D = (load("res://assets/cars/oct24.scn") as PackedScene).instantiate(); var by: Vector3 = n.get_node("Steer").position - o.get_node("Steer").position; by.x = 0
				for k in ["Inside", "Steer"]:
					var old: Node = n.get_node(k); n.remove_child(old); old.free(); var c: MeshInstance3D = o.get_node(k); o.remove_child(c); c.owner = null; c.position += by; n.add_child(c); c.owner = n
				n.set_meta("hip", (o.get_meta("hip") as Vector3) + by); o.free()
				var m: Mesh = n.get_node("Inside").mesh
				for i in m.get_surface_count():
					var k: BaseMaterial3D = m.surface_get_material(i)
					if k.resource_name.contains("Cognac"): k = k.duplicate(); k.albedo_color = Color(0.030, 0.030, 0.033); m.surface_set_material(i, k)
			_:
				for k in ["Inside", "Steer"]: var old: Node = n.get_node(k); n.remove_child(old); old.free()
				var h: Vector3 = n.get_meta("hip"); h.x = 0.36 if not id.begins_with("f") or id == "formentor" else h.x
				if id == "lacetti": h.y = 0.42
				n.set_meta("hip", h)
		n.set_meta("inside_fixed", true); var p := PackedScene.new(); p.pack(n); print(id, " ", error_string(ResourceSaver.save(p, path, ResourceSaver.FLAG_COMPRESS))); n.free()
	quit()
func lit(m: Mesh) -> void:   # a screen shines with its own picture
	for i in m.get_surface_count():
		var k: BaseMaterial3D = m.surface_get_material(i)
		if k.resource_name.contains("Screen") and k.albedo_texture: k.emission_enabled = true; k.emission = Color.BLACK; k.emission_texture = k.albedo_texture; k.emission_operator = BaseMaterial3D.EMISSION_OP_ADD; k.emission_energy_multiplier = 0.9; k.albedo_color = Color(0.05, 0.05, 0.05)
