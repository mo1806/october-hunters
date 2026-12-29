extends SceneTree
# the loose BMW parts (assets/cars/src/bmw_kit/*.glb, laid out by tools/bmw_*.py) as light meshes with levels of detail: assets/cars/kit/<part>.res
func _init() -> void:
	for f in DirAccess.get_files_at("res://assets/cars/src/bmw_kit"):
		if not f.ends_with(".glb"): continue
		var d := GLTFDocument.new(); var st := GLTFState.new(); d.append_from_file("res://assets/cars/src/bmw_kit/" + f, st); var root := d.generate_scene(st); var im := ImporterMesh.new(); var by := {}
		for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			for s in m.mesh.get_surface_count(): var n: String = m.mesh.surface_get_material(s).resource_name; by.get_or_add(n, []).append(m.mesh.surface_get_arrays(s))
		for n in by:
			var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
			for a in by[n]:
				var one := ArrayMesh.new(); one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); t.append_from(one, 0, Transform3D.IDENTITY)
			t.index(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, t.commit_to_arrays(), [], {}, null, n)
		im.generate_lods(60, 25, []); var out := im.get_mesh(); ResourceSaver.save(out, "res://assets/cars/kit/bmw_%s.res" % f.get_basename(), ResourceSaver.FLAG_COMPRESS); print(f, " ", out.get_faces().size() / 3); root.free()
	quit()
