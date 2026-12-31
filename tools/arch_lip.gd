extends Node
# Wheel arches that are torn (Cerato, all four) or have a piece missing (the wide Lancer, behind): a pressed lip in the colour of the car goes over each, following the metal round it -> assets/cabin/<id>_arch.res. Args: ids…
const RINGS := [1.035, 1.040, 1.065, 1.12, 1.17, 1.22, 1.27, 1.32]
const UP := [-0.070, 0.004, 0.012, 0.013, 0.012, 0.009, 0.004, -0.006]
const N := 60
func _ready() -> void:
	Prefs.save_off = true; Prefs.d.quality = 2
	for id: String in OS.get_cmdline_user_args(): make(id)
	get_tree().quit()
func make(id: String) -> void:
	var n: Node3D = Car.model(id, Color.WHITE).node; add_child(n); var b: MeshInstance3D = n.get_node("Body"); var top := 0; var si := 1
	for i in b.mesh.get_surface_count(): if b.mesh.surface_get_material(i).get_meta("kind", "") == "paint" and b.mesh.surface_get_array_len(i) > top: top = b.mesh.surface_get_array_len(i); si = i
	var a: Array = b.mesh.surface_get_arrays(si); var v: PackedVector3Array = a[0]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var W: Array = n.get_meta("wheels"); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var base := 0; var tex: Texture2D = b.get_active_material(si).get_shader_parameter("alb"); var pic: Image = tex.get_image() if tex else null
	if pic: pic.decompress()
	for w: int in ([0, 1, 2, 3] if id == "cerato" else [2, 3]):
		var c: Vector3 = W[w][0]; var R: float = W[w][1]; var s := signf(c.x); var skin := []; var near := PackedInt32Array()
		for t in range(0, ix.size(), 3):
			var m := (v[ix[t]] + v[ix[t + 1]] + v[ix[t + 2]]) / 3.0
			if m.x * s > absf(c.x) - 0.12 and absf(Vector2(m.y - c.y, m.z - c.z).length() / R - 1.19) < 0.30: near.append(t)
		var seen := []
		for r: float in RINGS:
			var row := PackedFloat32Array()
			for i in N + 1:
				var ang := lerpf(-0.30, PI + 0.30, float(i) / N); var from := Vector3(s * 1.4, c.y + sin(ang) * r * R, c.z + cos(ang) * r * R); var x := 0.0
				for t in near:
					var h: Variant = Geometry3D.ray_intersects_triangle(from, Vector3(-s, 0, 0), v[ix[t]], v[ix[t + 1]], v[ix[t + 2]])
					if h != null and h.x * s > x:
						x = h.x * s
						if r > 1.26: seen.append(a[Mesh.ARRAY_TEX_UV][ix[t]])
				row.append(x)
			skin.append(row)
		# one smooth surface: what is missing comes from the ring outside it, single spikes go
		for q in range(RINGS.size() - 1, -1, -1):
			var row: PackedFloat32Array = skin[q]; var o := row.duplicate()
			for i in N + 1:
				var l := []; for k in range(maxi(i - 4, 0), mini(i + 4, N) + 1): if row[k] > absf(c.x) - 0.03: l.append(row[k])
				l.sort(); o[i] = l[l.size() / 2] if l.size() > 2 else skin[q + 1][i] if q + 1 < RINGS.size() else absf(c.x) + 0.04
			for z in 3:
				var p := o.duplicate(); for i in range(1, N): o[i] = (p[i - 1] + p[i] * 2.0 + p[i + 1]) * 0.25
			if q + 1 < RINGS.size(): for i in N + 1: o[i] = clampf(o[i], skin[q + 1][i] - 0.012, skin[q + 1][i] + 0.012)
			skin[q] = o
		var look := func(p: Vector2) -> Color: return pic.get_pixelv(Vector2i(p.posmod(1.0) * Vector2(pic.get_size() - Vector2i.ONE)))
		if pic: seen = seen.filter(func(p: Vector2) -> bool: return look.call(p).a > 0.85)
		if pic: seen.sort_custom(func(p: Vector2, q: Vector2) -> bool: return look.call(p).g < look.call(q).g)   # full of the colour of the car, and as light as most of it
		var uv: Vector2 = seen[seen.size() / 2]; print("uv ", seen.size()); var P := []
		for q in RINGS.size():
			var row := []
			for i in N + 1: var ang := lerpf(-0.30, PI + 0.30, float(i) / N); row.append(Vector3(s * (skin[q][i] + UP[q]), maxf(c.y + sin(ang) * RINGS[q] * R, 0.20), c.z + cos(ang) * RINGS[q] * R))
			P.append(row)
		for q in RINGS.size():
			for i in N + 1:
				var e: Vector3 = P[mini(q + 1, RINGS.size() - 1)][i] - P[maxi(q - 1, 0)][i]; var f: Vector3 = P[q][mini(i + 1, N)] - P[q][maxi(i - 1, 0)]; var no := e.cross(f).normalized(); no = no if no.x * s > 0.0 else -no
				st.set_normal(no); st.set_uv(uv); st.add_vertex(P[q][i])
				if q and i:
					var k := base + q * (N + 1) + i; var d := [k, k - 1, k - N - 2, k - N - 1]
					for h: int in ([0, 1, 2, 0, 2, 3] if s < 0 else [0, 2, 1, 0, 3, 2]): st.add_index(d[h])
		base += RINGS.size() * (N + 1); print("ARCH ", w, " near ", near.size(), " ", skin[3][10], " ", skin[3][30], " ", skin[3][50])
	st.generate_tangents(); var out := st.commit(); out.set_meta("of", ["Body", si]); print("SAVED ", ResourceSaver.save(out, "res://assets/cabin/%s_arch.res" % id, ResourceSaver.FLAG_COMPRESS)); n.free()
