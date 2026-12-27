extends Node
# Pictures of a hard crash into traffic, an egg on the glass, split screen. Args: crash | split | wall
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://look_%s.png" % n)
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.rivals = 3; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); DisplayServer.window_set_size(Vector2i(1920, 1080))
	while not m.race: await get_tree().process_frame
	var r: Race = m.race; var me := r.racers[0]
	while r.clock < (9.0 if a.has("--split") else 2.5): await get_tree().process_frame
	if a.has("--split"): await snap("split"); get_tree().quit(); return
	var c := me.car; me.brain.set_physics_process(false); var n: Npc
	for q in r.traffic.cars:
		if q.live and q.stream == 0 and q.size.y < 1.8 and (n == null or q.s < n.s) and q.s > me.s + 40: n = q
	c.put(Transform3D(n.global_basis, n.global_position + n.global_basis.z * 11 + n.global_basis.x * 0.5 + Vector3.UP * 0.02), n.v + 24.0); c.throttle = 0.5
	var cam := Camera3D.new(); add_child(cam); cam.fov = 45; cam.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; cam.make_current(); var t := 0.0; var k := 0; var hit := [-1.0]; c.crashed.connect(func(s, _a, o, _d): print("blow %.1f with %s" % [s, o.name]); if hit[0] < 0: hit[0] = c.get_meta("t", 0.0))
	while k < 3 and t < 9:
		await get_tree().process_frame; t += get_process_delta_time(); var o := (c.global_position + n.global_position) * 0.5; cam.global_position = o + n.global_basis.x * -6.5 + n.global_basis.z * -3.5 + Vector3.UP * 2.4; cam.look_at(o + Vector3.UP * 0.5)
		c.set_meta("t", t)
		if hit[0] >= 0 and t - hit[0] > [0.05, 0.6, 3.0][k]: await snap("crash%d" % k); k += 1; c.throttle = 0; c.brake = 1.0
	print("mine ", c.dents, "\nother ", n.dents, " size ", n.size)
	print("health %.2f dents %d, other car dents %d loose %s" % [c.health, c.dents.size(), n.dents.size(), n.loose])
	cam.global_position = c.global_position - c.global_basis.z * 4.6 + c.global_basis.x * 2.8 + Vector3.UP * 1.6; cam.look_at(c.global_position + Vector3.UP * 0.6); await get_tree().process_frame; await snap("crash3"); cam.global_position = n.global_position + n.global_basis.z * 4.6 + n.global_basis.x * 2.8 + Vector3.UP * 1.6; cam.look_at(n.global_position + Vector3.UP * 0.6); await get_tree().process_frame; await snap("crash4")
	r.cams[me].make_current(); r.items.hurt(me, "egg", null); r.items.stain(c, c.to_global(Vector3(0.3, 0.8, c.size.z * 0.48)), c.global_basis.z, "egg"); r.items.lay("oil", c.global_position - c.global_basis.z * 9, Vector2(me.s + 9, me.off), null); r.items.lay("nails", c.global_position - c.global_basis.z * 6 + c.global_basis.x * 3, Vector2(me.s + 6, me.off), null)
	for i in 6: await get_tree().process_frame
	await snap("egg"); get_tree().quit()
