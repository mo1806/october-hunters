extends Node
# Closes holes in the roofs of two models: a patch over each, following the roof around it -> assets/cabin/<id>_roof.res
const BOX := {"cerato": [[-0.36, 0.38, 0.09, 0.57], [-0.12, 0.12, 0.96, 1.14]], "sportage": [[-0.32, 0.32, -0.42, -0.12]]}
func _ready() -> void:
	for id in ["cerato", "sportage"]:
		var n: Node3D = Car.model(id, Color.WHITE).node; add_child(n); var big: Vector3 = n.get_meta("size"); var top := {}
		var keys := {}
		for m in n.get_children():
			if not (m is MeshInstance3D) or not m.mesh or m.name.begins_with("Plate") or m.name in ["Under", "Roof"]: continue
			for i in m.mesh.get_surface_count():
				var mt: Material = m.get_active_material(i); var a: Array = m.mesh.surface_get_arrays(i); var v: PackedVector3Array = a[0]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size())); var k: String = "%s" % (mt.get_meta("kind", "?") if mt else "none")
				if not keys.has(k): keys[k] = "ABCDEFGHIJKLMNOP"[keys.size()]
				for t in range(0, ix.size() - 2, 3):
					var p: Vector3 = m.transform * v[ix[t]]; var q: Vector3 = m.transform * v[ix[t + 1]]; var r: Vector3 = m.transform * v[ix[t + 2]]
					if maxf(p.y, maxf(q.y, r.y)) < big.y * 0.8: continue
					var x0 := ceili((minf(p.x, minf(q.x, r.x))) / 0.02); var x1 := floori((maxf(p.x, maxf(q.x, r.x))) / 0.02); var z0 := ceili((minf(p.z, minf(q.z, r.z))) / 0.03); var z1 := floori((maxf(p.z, maxf(q.z, r.z))) / 0.03)
					for x in range(x0, x1 + 1):
						for z in range(z0, z1 + 1):
							var h: Variant = Geometry3D.ray_intersects_triangle(Vector3(x * 0.02, 9, z * 0.03), Vector3.DOWN, p, q, r)
							if h != null and (not top.has(Vector2i(x, z)) or h.y > top[Vector2i(x, z)][0]): top[Vector2i(x, z)] = [h.y, keys[k], m.name, i, ix[t]]
		print("== ", id, " size ", big, " ", keys)
		var good: String = keys.paint if id == "cerato" else keys.solid; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var from: Array = []; var base := 0
		for b: Array in BOX[id]:
			var x0 := roundi(b[0] / 0.02); var x1 := roundi(b[1] / 0.02); var z0 := roundi(b[2] / 0.03); var z1 := roundi(b[3] / 0.03); var h := {}; var open := []
			var ok := func(k: Vector2i) -> bool: return top.has(k) and (top[k][1] == good or (id == "cerato" and top[k][1] == keys.far))
			for x in range(x0, x1 + 1):
				for z in range(z0, z1 + 1):
					var k := Vector2i(x, z); var fine: bool = ok.call(k)
					for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: fine = fine and ok.call(k + d)   # beside a hole counts as hole
					if not fine and x > x0 and x < x1 and z > z0 and z < z1: open.append(k); h[k] = top.get(Vector2i(x0, z), [big.y])[0]
					elif top.has(k): h[k] = top[k][0]; from = top[k] if from.is_empty() and fine else from
					else: h[k] = top[Vector2i(x0, z)][0]
			for r in 600:
				for k: Vector2i in open: h[k] = (h[k + Vector2i(1, 0)] + h[k + Vector2i(-1, 0)] + h[k + Vector2i(0, 1)] + h[k + Vector2i(0, -1)]) * 0.25
			var dist := {}   # only near the hole, and its edge dips under the real roof
			for k in open: dist[k] = 0
			for r in 2:
				for k in dist.keys():
					for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if not dist.has(k + d) and h.has(k + d): dist[k + d] = r + 1
			var m: MeshInstance3D = n.get_node(NodePath(from[2])); var a: Array = m.mesh.surface_get_arrays(from[3]); var no := {}
			for k: Vector2i in dist:
				var e := func(q: Vector2i, w: Vector2i) -> float: return h.get(k + q, h[k]) - h.get(k + w, h[k])
				st.set_normal(Vector3(-e.call(Vector2i(1, 0), Vector2i(-1, 0)) / (0.04 if id == "cerato" else 0.12), 1, -e.call(Vector2i(0, 1), Vector2i(0, -1)) / (0.06 if id == "cerato" else 0.12)).normalized())
				if a[Mesh.ARRAY_TEX_UV]: st.set_uv(a[Mesh.ARRAY_TEX_UV][from[4]])
				if a[Mesh.ARRAY_COLOR]: st.set_color(a[Mesh.ARRAY_COLOR][from[4]])
				no[k] = base; base += 1; st.add_vertex(Vector3(k.x * 0.02, h[k] + ([0.012, 0.007, -0.004] if id == "cerato" else [0.0025, 0.0015, -0.004])[dist[k]], k.y * 0.03))
			for k: Vector2i in no:
				var q := [k, k + Vector2i(1, 0), k + Vector2i(1, 1), k + Vector2i(0, 1)]
				if no.has(q[1]) and no.has(q[2]) and no.has(q[3]): for w in [0, 1, 2, 0, 2, 3]: st.add_index(no[q[w]])
			print("open ", open.size(), " corners ", no.size())
		st.generate_tangents(); var out := st.commit(); out.set_meta("of", [String(from[2]), from[3]]); print(ResourceSaver.save(out, "res://assets/cabin/%s_roof.res" % id, ResourceSaver.FLAG_COMPRESS), " ", from)
	get_tree().quit()
