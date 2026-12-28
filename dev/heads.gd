extends Node
# Do heads stay under the roof? Every car from the front above, people in both seats. user://heads.jpg
func _ready() -> void:
	var W := 480; var H := 270; var v := SubViewport.new(); v.size = Vector2i(W, H); v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.3, 0.5, 0.35); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; var w := WorldEnvironment.new(); w.environment = e; v.add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-50, 30, 0); v.add_child(s)
	var c := Camera3D.new(); v.add_child(c); c.fov = 22; var ids := Garage.SPECS.keys(); var out := Image.create(W * 5, H * 5, false, Image.FORMAT_RGB8)
	for i in ids.size():
		var n: Node3D = Car.model(ids[i], Color(0.7, 0.7, 0.72), 0.03).node; v.add_child(n); Car.people(n, ids[i], "hoodie", "hoodie"); var big: Vector3 = n.get_meta("size"); var seat := Car.seat_of(n, ids[i])
		c.position = Vector3(-3.4, big.y + 1.3, seat.z - 4.2); c.look_at(Vector3(0, big.y - 0.12, seat.z))
		for q in 5: await RenderingServer.frame_post_draw
		var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); out.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(i % 5 * W, i / 5 * H)); print("H ", i, " ", ids[i]); n.queue_free(); await get_tree().process_frame
	out.save_jpg("user://heads.jpg", 0.9); get_tree().quit()
