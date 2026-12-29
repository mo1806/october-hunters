extends Node
# Every car straight from the front and straight from behind, without perspective: 480 dots are one metre, the ground is
# 1.4 m (work vehicles 2.0 m) under the top edge. Used to read off where the lamps are (data/lamps.json). OUT = folder for the pictures.
func _ready() -> void:
	var v := SubViewport.new(); v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.msaa_3d = Viewport.MSAA_4X; add_child(v)
	var e := Environment.new(); e.sky = Sky.new(); var m := PanoramaSkyMaterial.new(); m.panorama = load("res://assets/sky/qwantani_late_afternoon_puresky.hdr"); e.sky.sky_material = m; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.2, 0.3, 0.4); e.tonemap_exposure = 1.3
	var w := WorldEnvironment.new(); w.environment = e; v.add_child(w); var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.near = 0.05; c.far = 40.0; v.add_child(c)
	var ids := OS.get_cmdline_user_args(); if ids.is_empty(): ids = PackedStringArray(Garage.SPECS.keys()); for k in Garage.TRAFFIC.keys() + Garage.WORK.keys(): if not ids.has(k): ids.append(k)
	for id in ids:
		var n: Node3D = Car.model(id, Color(0.45, 0.46, 0.48), 0.0, Garage.SPECS.has(id)).node; v.add_child(n); var z: Vector3 = n.get_meta("size"); var big := z.x > 2.05 or z.y > 2.1; var wide := 2.8 if big else 2.1; var tall := 2.0 if big else 1.4
		v.size = Vector2i(roundi(wide * 480), roundi(tall * 480)); c.size = tall
		for k in 2:
			c.position = Vector3(0, tall * 0.5, -15.0 if k == 0 else 15.0); c.rotation = Vector3(0, PI if k == 0 else 0.0, 0)
			for i in 4:
				await get_tree().process_frame
				if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
			v.get_texture().get_image().save_webp("%s/lr_%s_%d.webp" % [OS.get_environment("OUT"), id, k], true, 0.92)
		print("RULER ", id, " ", z); n.queue_free(); await get_tree().process_frame
	print("DONE bad=0"); get_tree().quit()
