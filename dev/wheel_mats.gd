extends Node
# Parts of the finished cars whose normals are missing (they shine white).
func _ready() -> void:
	for id: String in Garage.SPECS.keys() + Garage.TRAFFIC.keys():
		var n: Node3D = load("res://assets/cars/%s.scn" % id).instantiate()
		for m: MeshInstance3D in n.get_children():
			for i in m.mesh.get_surface_count():
				var a: PackedVector3Array = m.mesh.surface_get_arrays(i)[Mesh.ARRAY_NORMAL]; var bad := 0
				for q in a: bad += int(not (q.length() > 0.5))
				if bad > a.size() / 50: print("BAD ", id, " ", m.name, " ", i, " ", bad, "/", a.size())
	get_tree().quit()
