extends Node
# Every car by night with its lamps: from the front and from behind (brake on). OUT = folder. Arguments: ids, or part=0/2
const L := preload("res://visual/lamps.gd")
func _ready() -> void:
	var v := SubViewport.new(); v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.msaa_3d = Viewport.MSAA_4X; v.size = Vector2i(640, 400); add_child(v)
	var e := Environment.new(); e.sky = Sky.new(); var m := PanoramaSkyMaterial.new(); m.panorama = load("res://assets/sky/qwantani_late_afternoon_puresky.hdr"); m.energy_multiplier = 0.10; e.sky.sky_material = m; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.01, 0.012, 0.02); e.tonemap_exposure = 1.3; e.glow_enabled = true
	var w := WorldEnvironment.new(); w.environment = e; v.add_child(w); var p := PlaneMesh.new(); p.size = Vector2(80, 80); var g := MeshInstance3D.new(); g.mesh = p; g.material_override = Build.flat(Color(0.05, 0.05, 0.05), 0.9); v.add_child(g); var c := Camera3D.new(); c.fov = 26; v.add_child(c)
	RenderingServer.global_shader_parameter_set("night", 1.0)
	var ids: Array = []; var part := [0, 1]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="): part = Array(a.substr(5).split("/")).map(func(x): return int(x))
		else: ids.append(a)
	if ids.is_empty(): ids = Garage.SPECS.keys() + Garage.TRAFFIC.keys().filter(func(k): return not Garage.SPECS.has(k))
	for i in ids.size():
		if i % part[1] != part[0]: continue
		var id: String = ids[i]; var n: Node3D = Car.model(id, Color(0.10, 0.11, 0.13), 0.0, Garage.SPECS.has(id)).node; v.add_child(n); var z: Vector3 = n.get_meta("size"); n.add_child(L.beam(id, z)); var b := L.brake(id, z); n.add_child(b)
		for k in 2:
			b.visible = k == 1; var far := maxf(z.z, z.y * 2.6) / 4.5; c.position = Vector3(-2.6 if k == 0 else 2.6, 1.25, -7.6 if k == 0 else 7.6) * Vector3(far, 1.0, far) + Vector3(0, 0, 0); c.look_at(Vector3(0, z.y * 0.45, -z.z * 0.3 if k == 0 else z.z * 0.3))
			for j in 4:
				await get_tree().process_frame
				if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
			v.get_texture().get_image().save_webp("%s/ln_%s_%d.webp" % [OS.get_environment("OUT"), id, k], true, 0.92)
		n.queue_free(); await get_tree().process_frame
	print("DONE bad=0"); get_tree().quit()
