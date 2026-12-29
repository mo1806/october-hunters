extends Node3D
# What appears out of nothing while driving, and how big it is at that moment (dots high at 1080p). Things that hand over to a lighter shape are left out. Headless.
func _ready() -> void:
	Prefs.save_off = true; var w: Node3D = load("res://world/whole.gd").new(); add_child(w); while w.hold or w.pieces.is_empty(): await get_tree().process_frame
	for g in [1, 3]:
		Prefs.set_grade(g); Prefs.dress(w.parts()); var o := {}
		for n in w.parts():
			var gi := n as GeometryInstance3D
			if not gi or gi.visibility_range_end <= 0.0 or gi.has_meta("near") or gi.visibility_parent != NodePath(): continue
			var tall := 0.0; var what := ""; var half := 0.0
			if gi is MultiMeshInstance3D and gi.multimesh and gi.multimesh.mesh: tall = gi.multimesh.mesh.get_aabb().size.length() * 0.7; what = "many " + str(gi.multimesh.mesh.resource_path.get_file()); half = gi.get_aabb().size.length() * 0.5
			elif gi is MeshInstance3D and gi.mesh: var s: Vector3 = gi.mesh.get_aabb().size; tall = minf(s.y, 60.0); what = "mesh"; half = Vector2(s.x, s.z).length() * 0.5
			else: continue
			var m: Material = gi.material_override if gi.material_override else (gi.multimesh.mesh.surface_get_material(0) if gi is MultiMeshInstance3D and gi.multimesh.mesh.get_surface_count() else gi.mesh.surface_get_material(0) if gi is MeshInstance3D and gi.mesh.get_surface_count() else null)
			var from := maxf(20.0, gi.visibility_range_end - half); var dots := tall / from * 930.0; var k := "%s %s end %.0f" % [what, (m.shader.resource_path.get_file() if m is ShaderMaterial and m.shader else m.resource_path.get_file() if m else "-"), gi.visibility_range_end]
			var r: Array = o.get_or_add(k, [0, 0.0, 0.0, 1e9]); r[0] += 1; r[1] = maxf(r[1], dots); r[2] = maxf(r[2], tall); r[3] = minf(r[3], from)
		var ks := o.keys(); ks.sort_custom(func(x, y): return o[x][1] > o[y][1]); print("GRADE ", g)
		for k in ks.slice(0, 26): print("POP %-60s n %d  dots %.0f  height %.1f  nearest %.0f m" % [k, o[k][0], o[k][1], o[k][2], o[k][3]])
	print("DONE bad=0"); get_tree().quit()
