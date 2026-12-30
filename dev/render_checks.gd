extends SceneTree
# Run headless with --script res://dev/render_checks.gd.
const Tiles := preload("res://ui/tiles.gd")
var bad := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		bad += 1
		push_error(label)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	for i in 120:
		var j := i % 3
		v.append([Vector3.ZERO, Vector3.RIGHT, Vector3.UP][j])
		n.append(Vector3.BACK if i != 3 else Vector3.FORWARD)
		t.append_array([1.0, 0.0, 0.0, -1.0 if i == 6 else 1.0])
		c.append(Color.RED if i == 9 else Color.BLUE)
		u.append(Vector2(j, 2 if i == 12 else 1))
		u2.append(Vector2(j, 3 if i == 15 else 0))
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TANGENT] = t
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_TEX_UV2] = u2
	var b := Merge.indexed(a)
	var ids: PackedInt32Array = b[Mesh.ARRAY_INDEX]
	check(ids.size() == 120 and b[Mesh.ARRAY_VERTEX].size() == 8, "vertex seams")
	for slot in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		check(Merge._deal(b[slot], ids) == a[slot], "attribute %d" % slot)
	check(Merge._deal4(b[Mesh.ARRAY_TANGENT], ids) == t, "tangent handedness")
	var cells := []
	for i in 96:
		var second := u2.duplicate()
		second[0] = Vector2(-140.0 if i % 2 else 139.99, 0)
		cells.append({"o": Vector3(i, 0, 0), "V": v, "N": n, "C": c, "U": u, "U2": second, "T": t})
	var parallel := cells.duplicate(true)
	Merge.prepare(cells, false)
	Merge.prepare(parallel, true)
	for i in cells.size():
		check(cells[i].arrays == parallel[i].arrays, "parallel cell %d" % i)
		check(cells[i].arrays[Mesh.ARRAY_VERTEX][0] == Vector3(-i, 0, 0), "cell origin")
		var expected := 0 if i % 2 else int(Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		check(cells[i].flags == expected and parallel[i].flags == expected, "UV precision")
	for i in v.size(): v[i] = Vector3(i, 0, 0)
	a[Mesh.ARRAY_VERTEX] = v
	check(Merge.indexed(a)[Mesh.ARRAY_INDEX] == null, "skip unprofitable indexing")

	Prefs.save_off = true
	Prefs.d.quality = 1
	var shared := 0
	var painted := 0
	for kind in ["sunny16", "cerato"]:
		var x := Npc.new()
		var y := Npc.new()
		root.add_child(x)
		root.add_child(y)
		x.setup(kind, Color.RED, 0)
		y.setup(kind, Color.BLUE, 1)
		for m: MeshInstance3D in x.body.get_children():
			var other := y.body.get_node(NodePath(m.name)) as MeshInstance3D
			for k in m.mesh.get_surface_count():
				var src := m.mesh.surface_get_material(k) as ShaderMaterial
				if not src: continue
				var first := m.get_surface_override_material(k) as ShaderMaterial
				var second := other.get_surface_override_material(k) as ShaderMaterial
				if src.get_meta("kind", "") in ["paint", "far"]:
					check(first.get_shader_parameter("paint") == Color.RED and second.get_shader_parameter("paint") == Color.BLUE, "paint")
					painted += 1
				else:
					check(first == second, "shared surface")
					shared += 1
		Npc.looks.clear()
		Npc.opened.clear()
		Npc.hulls.clear()
		x.dent(Vector3.RIGHT, Vector3.RIGHT * 5.0)
		check(not x.mats.is_empty() and y.mats.is_empty(), "private damage")
		for mat in x.mats:
			var body := y.body.get_node("Body") as MeshInstance3D
			for k in body.mesh.get_surface_count(): check(mat != body.get_surface_override_material(k), "damage isolation")
		x.free()
		y.free()
	check(shared > 0 and painted > 0, "material coverage")
	for small in [true, false]:
		var key := Tiles.file("arcade", small)
		Tiles.warm(small)
		Tiles.warm(small)
		Tiles.release()
		Tiles.request(key)
		for frame in 600:
			Tiles.collect()
			if Tiles.pending.is_empty(): break
			await process_frame
		check(Tiles.pending.is_empty() and Tiles.kept.keys() == [key], "menu interruption")
		check(ResourceLoader.load_threaded_get_status(key) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "unmatched request")
		Tiles.release()
		check(Tiles.kept.is_empty(), "menu release")
	print("RENDER CHECKS shared=", shared, " tinted=", painted, " bad=", bad)
	quit(int(bad != 0))
