extends Node
# Where the glass of every car is, seen flat from its side, front and back: red = glass, blue = body, green = depth (0..1 of the span).
# Used by tools/cabin_trim.py. user://outline/<id>_<side|front|back>.png, 5 mm a pixel.
const PX := 0.005
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://outline"); var v := SubViewport.new(); v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.size = Vector2i(800, 280); v.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED; add_child(v)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color.BLACK; e.ambient_light_energy = 0; var we := WorldEnvironment.new(); we.environment = e; v.add_child(we); var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; v.add_child(c)
	var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, cull_disabled, fog_disabled; uniform float g; uniform float n; uniform float f; void fragment(){ float d = (-VERTEX.z - n) / (f - n); ALBEDO = vec3(g, clamp(d, 0.0, 1.0), 1.0 - g); }"
	var out := {}; var ids := Array(OS.get_cmdline_user_args()); if ids.is_empty(): ids = Garage.SPECS.keys()
	for id: String in ids:
		var n: Node3D = Car.model(id, Color(0.5, 0.5, 0.5), 0.0).node; v.add_child(n); var S := Car.seat_of(n, id); var W: Array = n.get_meta("wheels"); var z: Vector3 = n.get_meta("size"); var ms: Array = []
		var w: float = absf(W[0][0].x)
		for m in n.find_children("*", "MeshInstance3D", true, false):
			if m.name in ["Far", "Shade"] or m.name.begins_with("FL") or m.name.begins_with("FR") or m.name.begins_with("RL") or m.name.begins_with("RR"): m.visible = false; continue
			m.material_override = null
			for i in m.mesh.get_surface_count():
				var a: Material = m.get_active_material(i); var s := ShaderMaterial.new(); s.shader = sh; s.set_shader_parameter("g", 1.0 if a and a.get_meta("kind", "") == "glass" else 0.0); m.set_surface_override_material(i, s); ms.append(s)
		for k in 4:
			var near := 0.0; var far := 1.0
			match k:
				0: c.size = 280 * PX; c.transform = Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-2.0, S.y + 0.60, S.z + 0.40)); near = 2.0 - w - 0.12; far = 2.0
				1: c.transform = Transform3D(Basis(), Vector3(0, S.y + 0.60, S.z - 4.0)); c.transform.basis = Basis(Vector3.UP, PI); near = 2.4; far = 4.4
				2: c.transform = Transform3D(Basis(), Vector3(0, S.y + 0.60, S.z + 5.0)); near = 1.5; far = 5.5
				3: c.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, S.y + 2.0, S.z + 0.40)); near = 0.5; far = 1.7; c.size = 280 * PX * 2.5
			c.near = near; c.far = far + 0.001
			for s in ms: s.set_shader_parameter("n", near); s.set_shader_parameter("f", far)
			for q in 3: await RenderingServer.frame_post_draw
			v.get_texture().get_image().save_png("user://outline/%s_%s.png" % [id, ["side", "front", "back", "top"][k]])
		out[id] = {"S": [S.x, S.y, S.z], "w": w, "size": [z.x, z.y, z.z], "side_near": 2.0 - w - 0.12}; n.queue_free(); await get_tree().process_frame
	if OS.get_cmdline_user_args().size() and FileAccess.file_exists("user://outline/cars.json"): out.merge(JSON.parse_string(FileAccess.get_file_as_string("user://outline/cars.json")))
	var fa := FileAccess.open("user://outline/cars.json", FileAccess.WRITE); fa.store_string(JSON.stringify(out)); fa.close(); print("OUT ", out.size()); get_tree().quit()
