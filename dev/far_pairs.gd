extends Node3D
# Every traffic car as seen from near and, right of it, its far shape: does the far one lack doors, wheels, a roof? Writes user://far_pairs.png
func _ready() -> void:
	get_window().size = Vector2i(1800, 1250); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.5, 0.55, 0.6); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_energy = 0.7; add_child(e)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.8, 0.6, 0); add_child(l); var i := 0; var ids: Array = load("res://vehicles/garage.gd").TRAFFIC.keys()
	for id: String in ids:
		for far in 2:
			var n: Node3D = load("res://assets/cars/%s.scn" % id).instantiate(); add_child(n); var p := "res://assets/light/%s_far.res" % id
			for c in n.get_children(): if c is MeshInstance3D:
				c.visibility_range_begin = 0; c.visibility_range_end = 0; c.visible = (c.name == "Far") == (far == 1) and c.name != "Shade"
				if c.name == "Far" and ResourceLoader.exists(p): var mt: Material = c.mesh.surface_get_material(0); c.mesh = load(p); c.material_override = mt
			var col := i % 4; var row := i / 4; n.position = Vector3(col * 12.5 + far * 6.0 - 21.7, 13.0 - row * 3.9, 0); n.rotation.y = 2.4; n.scale = Vector3.ONE * minf(1.0, 4.6 / n.get_node("Far").mesh.get_aabb().size.z)
		var t := Label3D.new(); t.text = id; t.font_size = 90; t.position = Vector3((i % 4) * 12.5 - 18.7, 14.9 - (i / 4) * 3.9, 1); add_child(t); i += 1
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 33; c.position = Vector3(0, 0.4, 30); add_child(c)
	for k in 20: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("user://far_pairs.png"); get_tree().quit()
