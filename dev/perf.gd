extends Node
# Turns one thing off at a time to see what costs the most.
func ms(n: int) -> float:
	for i in 12: await get_tree().process_frame
	var a := Time.get_ticks_usec()
	for i in n: await get_tree().process_frame
	return (Time.get_ticks_usec() - a) / 1000.0 / n
func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	get_viewport().use_taa = true
	var w: Node3D = load("res://world/stretch.tscn").instantiate()
	add_child(w)
	w._view("chase")
	for i in 50: await get_tree().process_frame
	var base: float = await ms(20)
	print("all on: %.1f ms" % base)
	var e: Environment = (w.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	for p in ["sdfgi_enabled", "ssr_enabled", "ssao_enabled", "ssil_enabled", "glow_enabled", "fog_enabled"]:
		e.set(p, false); print("%-16s saves %.1f ms" % [p, base - await ms(12)]); e.set(p, true)
	var sun: DirectionalLight3D = w.find_children("*", "DirectionalLight3D", true, false)[0]
	sun.shadow_enabled = false; print("shadows          saves %.1f ms" % (base - await ms(12))); sun.shadow_enabled = true
	get_viewport().scaling_3d_scale = 0.5; print("half resolution  saves %.1f ms" % (base - await ms(12))); get_viewport().scaling_3d_scale = 1.0
	var tot := {}
	for n in w.find_children("*", "MultiMeshInstance3D", true, false):
		var t := 0
		for s in n.multimesh.mesh.get_surface_count():
			var ar: Array = n.multimesh.mesh.surface_get_arrays(s)
			t += (ar[Mesh.ARRAY_INDEX].size() if ar[Mesh.ARRAY_INDEX] else ar[Mesh.ARRAY_VERTEX].size()) / 3
		tot[n] = t * n.multimesh.instance_count
	var ks := tot.keys(); ks.sort_custom(func(a, b): return tot[a] > tot[b])
	for n in ks.slice(0, 9):
		n.visible = false
		print("%6.2fM tris  x%d  %s  saves %.1f ms" % [tot[n] / 1e6, n.multimesh.instance_count, n.multimesh.mesh.resource_path.get_file(), base - await ms(8)])
		n.visible = true
	get_tree().quit()
