extends SceneTree
# Takes the half built inside out of the player cars (old seats, dashboards, a second steering wheel), so that Cabin's own does not fight with it.
# Run after build_cars. -- ids... [--dry]
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var dry := a.has("--dry"); a = Array(a).filter(func(x): return not x.begins_with("--"))
	for id in (Garage.SPECS.keys() if a.is_empty() else a):
		var path := "res://assets/cars/%s.scn" % id; var n: Node3D = (load(path) as PackedScene).instantiate(); var S := Car.seat_of(n, id); var W: Array = n.get_meta("wheels"); var w: float = minf(absf(W[0][0].x), absf(W[2][0].x)) - 0.03; var G := Cabin.screen(n, id, S); print("SCREEN %s bottom %s top %s middle %s seat %s" % [id, G[0].snappedf(0.01), G[1].snappedf(0.01), G[2].snappedf(0.01), S]); var cut := 0; var all := 0; var top := 0
		for m in n.get_children():
			if not (m is MeshInstance3D) or m.name in ["Far", "Shade"] or m.position.length() > 0.2: continue
			var im := ImporterMesh.new(); var hit := false
			for i in m.mesh.get_surface_count():
				var arr: Array = m.mesh.surface_get_arrays(i); var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]; var mt: Material = m.mesh.surface_get_material(i); var kind: String = mt.get_meta("kind", "") if mt else ""; var keep := PackedInt32Array(); all += ix.size() / 3
				if kind == "glass" or kind == "brake": keep = ix
				else:
					var inside := func(p: Vector3) -> bool:
						var y := p.y - S.y; var z := p.z - S.z; var x := absf(p.x)
						if z > 1.35 or p.y < 0.30: return false
						if y < 0.36: return x < w + 0.05 and z > (-0.80 if y > 0.15 else -1.05)
						return x < w - 0.10 and y < (0.62 if z < -0.15 else 0.76) and p.z > G[4] + G[3] * p.y + 0.05 and z < 1.10
					for t in range(0, ix.size() - 2, 3):
						var a1 := v[ix[t]]; var b1 := v[ix[t + 1]]; var c1 := v[ix[t + 2]]
						if inside.call((a1 + b1 + c1) / 3.0): cut += 1; hit = true
						else: keep.append_array([ix[t], ix[t + 1], ix[t + 2]])
				if keep.is_empty(): continue
				# only the corners still in use
				var map := {}; var from := PackedInt32Array(); var nx := PackedInt32Array()
				for q in keep:
					if not map.has(q): map[q] = from.size(); from.append(q)
					nx.append(map[q])
				var o := []; o.resize(Mesh.ARRAY_MAX); o[Mesh.ARRAY_INDEX] = nx
				for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
					if arr[k] == null or arr[k].size() == 0: continue
					var z: Variant = arr[k].duplicate(); z.resize(from.size())
					for q in from.size(): z[q] = arr[k][from[q]]
					o[k] = z
				if arr[Mesh.ARRAY_TANGENT] != null and arr[Mesh.ARRAY_TANGENT].size():
					var z := PackedFloat32Array(); z.resize(from.size() * 4)
					for q in from.size():
						for j in 4: z[q * 4 + j] = arr[Mesh.ARRAY_TANGENT][from[q] * 4 + j]
					o[Mesh.ARRAY_TANGENT] = z
				im.add_surface(Mesh.PRIMITIVE_TRIANGLES, o, [], {}, mt)
			if hit and not dry: im.generate_lods(60, 25, []); m.mesh = im.get_mesh()
		print("GUT %s removed %d of %d triangles" % [id, cut, all])
		if not dry and cut: var ps := PackedScene.new(); ps.pack(n); print("saved ", ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS))
		n.free()
	quit()
