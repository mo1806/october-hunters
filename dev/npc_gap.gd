extends Node3D
# Is there a distance at which a traffic car is not drawn at all, or two shapes at once? Every kind, all five levels, driven towards the eye and away from it. Headless.
func drawn(n: Npc, name_: String, d: float) -> bool:
	var m := n.body.get_node_or_null(name_) as MeshInstance3D
	return m != null and m.visible and d >= m.visibility_range_begin and (m.visibility_range_end <= 0.0 or d <= m.visibility_range_end)
func _ready() -> void:
	await get_tree().process_frame; Prefs.save_off = true; var bad := 0
	for g in 5:
		Prefs.set_grade(g); var holes := {}; var ends := {}
		for k: String in Garage.TRAFFIC:
			var n := Npc.new(); add_child(n); n.setup(k, Color.RED, 0); n.set_process(false); n.visible = true
			if not n.body.has_node("Far"): n.free(); continue
			ends[n.body.get_node("Far").visibility_range_end] = true
			for way in 2:
				for i in 250:
					var d := float(250 - i if way == 0 else i + 1); Npc.eyes = PackedVector3Array([n.global_position + Vector3(0, 0, d)]); n._process(0.016)
					if not drawn(n, "Body", d) and not drawn(n, "Far", d): var h: Array = holes.get_or_add(k, [d, d]); h[0] = minf(h[0], d); h[1] = maxf(h[1], d)
			n.free()
		bad += holes.size(); print("GRADE %d far shape ends at %s, not drawn at all: %s" % [g, ends.keys(), holes])
	print("DONE bad=", bad); get_tree().quit()
