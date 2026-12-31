extends Node
# Measures how high the roof of every car is where the siren stands -> data/roofs.json. Headless. Run it after a new car.
func _ready() -> void:
	var o := {}
	for id: String in Garage.SPECS:
		var c := Car.make(id, Color.WHITE); add_child(c); c.freeze = true; var tops := {}
		for m: MeshInstance3D in c.body.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or not m.visible: continue
			var t := m.mesh.generate_triangle_mesh()
			if t == null: continue
			var x := c.global_transform.affine_inverse() * m.global_transform; var y := x.affine_inverse()
			for px in [-0.26, -0.13, 0.0, 0.13, 0.26]:
				for pz in [0.0, 0.1, 0.2]:
					var h := t.intersect_ray(y * Vector3(px * c.size.x, 4.0, pz), (y.basis * Vector3.DOWN).normalized())
					if h: tops[[px, pz]] = maxf(tops.get([px, pz], 0.0), (x * (h.position as Vector3)).y)
		var all := tops.values(); all.sort(); var top: float = all[all.size() / 2] if all.size() else c.size.y   # the middle one: an aerial or a stray piece does not count
		o[id] = snappedf(top, 0.001); print("%s roof %.3f size %.3f" % [id, top, c.size.y]); c.queue_free()
	FileAccess.open("res://data/roofs.json", FileAccess.WRITE).store_string(JSON.stringify(o, "", false)); print("ROOFS ", o.size()); get_tree().quit()
