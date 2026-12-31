extends Node3D
# Front and back wheel of every car in one row of a sheet: as it is, straight on with rings at 0.60 0.65 0.70 0.75 0.80 of the tyre, and from the inside with the pieces that should stand still in red. OUT= folder. Args: ids…
const S := 300
func _ready() -> void:
	Prefs.save_off = true; DisplayServer.window_set_size(Vector2i(S * 2, S * 2)); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.5, 0.55, 0.6); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.9
	var w := WorldEnvironment.new(); w.environment = e; add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-35, -60, 0); add_child(s); var c := Camera3D.new(); add_child(c); c.fov = 24
	var ids := Array(OS.get_cmdline_user_args()).filter(func(a): return Garage.SPECS.has(a)); if ids.is_empty(): ids = Garage.SPECS.keys()
	var rings := MeshInstance3D.new(); add_child(rings); rings.mesh = ringmesh(); var red := StandardMaterial3D.new(); red.albedo_color = Color.RED; red.shading_mode = 0; red.cull_mode = 2; var sheet: Image; var row := 0; var no := 0
	for id: String in ids:
		var n: Node3D = Car.model(id, Color(0.05, 0.12, 0.35), 0.0, true).node; add_child(n)
		if row == 0: sheet = Image.create(S * 6, S * 4, false, Image.FORMAT_RGB8)
		for k in 2:
			var f := n.get_node(["FL", "RL"][k]) as MeshInstance3D; var p := f.global_position; var sd := signf(p.x); var mark := MeshInstance3D.new(); f.add_child(mark); mark.mesh = still(f.mesh, n.get_meta("wheels")[k * 2][1]); mark.material_override = red; mark.scale = Vector3.ONE * 1.004; mark.hide()
			f.show(); for v in 3:
				var body := v < 2; for q in n.get_children(): if q != f and q is Node3D: q.visible = body
				mark.visible = v == 2; rings.visible = v == 1; rings.position = Vector3(sd * 0.25, 0, 0) + p; rings.scale = Vector3.ONE * n.get_meta("wheels")[k * 2][1]
				c.projection = Camera3D.PROJECTION_ORTHOGONAL if v == 1 else Camera3D.PROJECTION_PERSPECTIVE; c.size = n.get_meta("wheels")[k * 2][1] * 2.15
				c.position = p + (Vector3(sd * 2.0, 0, 0) if v == 1 else Vector3(sd * (2.0 if body else -2.0), 0.15, -0.5)); c.look_at(p)
				for i in 3: await get_tree().process_frame
				await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(S, S, Image.INTERPOLATE_LANCZOS); sheet.blit_rect(im, Rect2i(0, 0, S, S), Vector2i((k * 3 + v) * S, row * S))
		print("ROW ", no, ".", row, " ", id); row += 1; n.queue_free()
		if row == 4 or id == ids[-1]: sheet.save_jpg("%s/sheet%02d.jpg" % [OS.get_environment("OUT"), no], 0.9); no += 1; row = 0
	print("DONE"); get_tree().quit()
static func still(mesh: Mesh, r: float) -> ArrayMesh:
	var C := preload("res://dev/wheel_check.gd"); var ps: Array = C.pieces(mesh); for p in ps: C.measure(p)
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var all := []; for j in mesh.get_surface_count(): all.append(mesh.surface_get_arrays(j))
	for i in ps.size():
		if not C.stands(ps, i, r): continue
		for q in ps[i].tri: var a: Array = all[q[0]]; for z in 3: t.add_vertex(a[0][a[Mesh.ARRAY_INDEX][q[1] + z]])
	return t.commit()
static func ringmesh() -> ImmediateMesh:
	var m := ImmediateMesh.new(); var k := 0
	for r in [0.60, 0.65, 0.70, 0.75, 0.80]:
		var mat := StandardMaterial3D.new(); mat.shading_mode = 0; mat.albedo_color = [Color.RED, Color.YELLOW, Color.GREEN, Color.CYAN, Color.MAGENTA][k]; m.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, mat); k += 1
		for i in 65: m.surface_add_vertex(Vector3(0, sin(TAU * i / 64.0) * r, cos(TAU * i / 64.0) * r))
		m.surface_end()
	return m
