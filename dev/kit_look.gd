extends Node3D
# Parts on cars, close up. Args: "id key=n,key=n view"… (view: front rear roof side wheel). OUT = folder. Also lists the car's surfaces with "list id…".
const C := preload("res://visual/custom.gd")
func _ready() -> void:
	Prefs.save_off = true; Prefs.d.quality = 2; Prefs.d.full = false; var a := OS.get_cmdline_user_args()
	if a.size() and a[0] == "list":
		for id in a.slice(1):
			var c := Car.make(id, Garage.PAINTS[1], 0.0); add_child(c); c.freeze = true; print("CAR ", id, " ", c.size)
			for n in c.body.find_children("*", "MeshInstance3D", true, false):
				if n.mesh: for s in n.mesh.get_surface_count(): var m = n.get_active_material(s); print("  %s/%s v%d %s kind=%s on=%s" % [c.body.get_path_to(n), n.mesh.surface_get_name(s) if n.mesh is ArrayMesh else "", n.mesh.surface_get_arrays(s)[0].size(), n.mesh.surface_get_arrays(s)[0].size() and AABB(n.mesh.surface_get_arrays(s)[0][0], Vector3.ZERO).position, m.get_meta("kind", "-") if m else "none", m.get_shader_parameter("paint_on") if m is ShaderMaterial else m.albedo_color if m else ""])
			c.queue_free()
		get_tree().quit(); return
	if a.size() and a[0].begins_with("*"):   # "*0/2 wing=2 lid": every second car
		var p := a[0].split(" "); var i := 0; var o := PackedStringArray(); var f := p[0].substr(1).split("/")
		for id in Garage.SPECS:
			if i % int(f[1]) == int(f[0]): o.append(id + " " + p[1] + " " + p[2]); print("PIC ", o.size() - 1, " ", id)
			i += 1
		a = o
	var v := SubViewport.new(); v.size = Vector2i(800, 500); v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; var sky := Sky.new(); var pm := ProceduralSkyMaterial.new(); sky.sky_material = pm; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var w := WorldEnvironment.new(); w.environment = e; v.add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-45, 150, 0); s.shadow_enabled = true; v.add_child(s); var cam := Camera3D.new(); cam.fov = 32; v.add_child(cam)
	var g := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(40, 40); g.mesh = pl; g.material_override = Build.flat(Color(0.25, 0.25, 0.26), 0.9); v.add_child(g); var k := 0
	for q in a:
		var p: PackedStringArray = q.split(" "); var kit := {}; var paint := 0
		for z in p[1].split(","): if "=" in z: kit[z.split("=")[0]] = int(z.split("=")[1])
		var c := Car.make(p[0], Garage.PAINTS[paint], 0.0); v.add_child(c); c.freeze = true; c.set_physics_process(false); c.suit(Garage.trim({"kit": kit, "low": kit.get("sl", 0), "rim": kit.get("sr", 0)}))
		if c.air > 0.0: c.air_y = c.air; c._stand(); c._show(0.0); c.position.y = -c.air
		var h: float = c.size.z * 0.5; var at: Vector3 = {"front": Vector3(-2.6, 1.3, -h - 2.7), "rear": Vector3(2.2, 1.2, h + 2.9), "roof": Vector3(-2.6, 4.4, h + 1.2), "side": Vector3(-7.4, 1.2, 0), "wheel": Vector3(-2.7, 0.55, -h * 0.60 - 0.5), "tail": Vector3(0.7, 0.75, h + 1.9), "low": Vector3(0.5, 0.35, h + 1.5), "top": Vector3(0.0, 4.2, h * 0.9), "nose": Vector3(-0.9, 0.42, -h - 1.7), "lid": Vector3(1.1, 1.75, h + 1.4), "eye": Vector3(-1.25, 0.85, -h - 1.0), "red": Vector3(1.2, 0.95, h + 1.0), "arch": Vector3(-2.4, 1.0, -h - 0.9), "pipe": Vector3(0.33, 0.42, h + 0.75), "pipe2": Vector3(0.75, 0.5, h + 0.6), "pipel": Vector3(-0.75, 0.5, h + 0.6), "pipes": Vector3(0.0, 0.5, h + 1.2)}[p[2]]
		var to: Vector3 = {"front": Vector3(0, 0.55, -h * 0.5), "rear": Vector3(0, 0.6, h * 0.5), "roof": Vector3(0, 1.1, 0), "side": Vector3(0, 0.65, 0), "wheel": Vector3(-c.size.x * 0.5, 0.33, -h * 0.60), "tail": Vector3(0, 0.45, h), "low": Vector3(0.1, 0.32, h), "top": Vector3(0, 1.3, h * 0.1), "nose": Vector3(0, 0.33, -h), "lid": Vector3(0, 0.95, h - 0.2), "eye": Vector3(-0.45, 0.62, -h + 0.2), "red": Vector3(0.45, 0.82, h - 0.1), "arch": Vector3(-0.75, 0.42, -h * 0.62), "pipe": Vector3(0.33, 0.31, h), "pipe2": Vector3(0.33, 0.31, h), "pipel": Vector3(-0.33, 0.31, h), "pipes": Vector3(0, 0.31, h)}[p[2]]
		cam.look_at_from_position(at, to); for i in 8: await get_tree().process_frame; RenderingServer.force_draw(false)
		v.get_texture().get_image().save_jpg("%s/kit_%02d.jpg" % [OS.get_environment("OUT"), k], 0.9); k += 1; c.queue_free(); await get_tree().process_frame
	print("DONE ", k); get_tree().quit()
