extends Node
# The lamps of some cars from close by, at night: headlight, tail lamp, tail lamp with the brake on. OUT = folder. Arguments: ids
const L := preload("res://visual/lamps.gd")
func _ready() -> void:
	var v := SubViewport.new(); v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.msaa_3d = Viewport.MSAA_4X; v.size = Vector2i(520, 340); add_child(v)
	var e := Environment.new(); e.sky = Sky.new(); var m := PanoramaSkyMaterial.new(); m.panorama = load("res://assets/sky/qwantani_late_afternoon_puresky.hdr"); m.energy_multiplier = 0.12; e.sky.sky_material = m; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.01, 0.012, 0.02); e.tonemap_exposure = 1.3; e.glow_enabled = true
	var w := WorldEnvironment.new(); w.environment = e; v.add_child(w); var c := Camera3D.new(); c.fov = 24; v.add_child(c); RenderingServer.global_shader_parameter_set("night", 1.0)
	var ids := OS.get_cmdline_user_args()
	for id in ids:
		var made := Car.model(id, Color(0.10, 0.11, 0.13), 0.0, Garage.SPECS.has(id)); var n: Node3D = made.node; v.add_child(n); var z: Vector3 = n.get_meta("size"); n.add_child(L.beam(id, z)); var b := L.brake(id, z); n.add_child(b); var a := L.at(id, z)
		for k in 3:
			b.visible = k == 2; var f: Array = a.f[0]; var at := Vector3(f[0] - 0.05, f[1], f[2]) if k == 0 else Vector3(a.r[5] + a.r[0], a.r[1], a.r[2]); c.position = at + Vector3(0.45, 0.22, -2.3 if k == 0 else 2.0); c.look_at(at)
			for j in 4: await RenderingServer.frame_post_draw
			v.get_texture().get_image().save_webp("%s/lc_%s_%d.webp" % [OS.get_environment("OUT"), id, k], true, 0.94)
		n.queue_free(); await get_tree().process_frame
	print("DONE bad=0"); get_tree().quit()
