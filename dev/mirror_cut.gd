extends SceneTree
# Where the mirrors and the bumpers of every car begin, for vehicles/loss.gd. Writes data/parts.json. Run: godot --headless --script res://dev/mirror_cut.gd
func _init() -> void:
	var out := {}
	for f in DirAccess.get_files_at("res://assets/cars"):
		if not f.ends_with(".scn"): continue
		var id := f.get_basename()
		if id == "elantrahd": continue
		var n: Node3D = (load("res://assets/cars/" + f) as PackedScene).instantiate(); var z: Vector3 = n.get_meta("size"); var W: Array = n.get_meta("wheels"); var vs := PackedVector3Array()
		var b: MeshInstance3D = n.get_node_or_null("Body")
		if not b: n.free(); continue
		for i in b.mesh.get_surface_count(): vs.append_array(b.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
		var hz := z.z * 0.5; var body := 0.0; var lo := z.y * 0.52; var hi := z.y * 0.90
		for v in vs: if v.y > lo and v.y < hi and v.z > -0.02 * hz and v.z < 0.55 * hz: body = maxf(body, absf(v.x))   # the doors behind the mirrors
		var a := Vector2(9, -9); var top := Vector2(9, -9); var far := 0.0; var k := 0
		for v in vs:
			if v.y > lo and v.y < hi and absf(v.x) > body + 0.025 and v.z > -0.62 * hz and v.z <= -0.02 * hz: a = Vector2(minf(a.x, v.z), maxf(a.y, v.z)); top = Vector2(minf(top.x, v.y), maxf(top.y, v.y)); far = maxf(far, absf(v.x)); k += 1
		var front := absf((W[0][0] as Vector3).z) + (W[0][1] as float) + 0.10; var rear := absf((W[2][0] as Vector3).z) + (W[2][1] as float) + 0.10
		out[id] = {"front": snappedf(maxf(front, hz - 0.62), 0.001), "back": snappedf(maxf(rear, hz - 0.55), 0.001), "top": snappedf(clampf(z.y * 0.385, 0.50, 0.80), 0.001)}
		if k > 20 and far - body > 0.05 and a.y - a.x < 0.6: out[id]["mirror"] = [snappedf(body + 0.012, 0.001), snappedf(a.x - 0.03, 0.001), snappedf(a.y + 0.03, 0.001), snappedf(top.x - 0.02, 0.001)]
		print(id, " ", z, " body ", snappedf(body, 0.01), " far ", snappedf(far, 0.01), " ", k, " ", out[id]); n.free()
	var w := FileAccess.open("res://data/parts.json", FileAccess.WRITE); w.store_string(JSON.stringify(out)); w.close(); quit()
