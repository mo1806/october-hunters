extends Node
# Phone buttons with real touches (run with --phone): gas, steering, horn, camera, pause and back. Picture user://touch.png
var m: Node; var bad := 0
func ok(w: String, y: bool) -> void: print("ok   " if y else "FAIL ", w); bad += int(not y)
func tap(i: int, p: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = down; Input.parse_input_event(e)
func rest(t: float) -> void: await get_tree().create_timer(t, true).timeout
func _ready() -> void:
	m = load("res://ui/main.tscn").instantiate(); Prefs.save_off = true; Wallet.loaded = true; add_child(m); DisplayServer.window_set_size(Vector2i(1920, 864)); Prefs.d.full = false; Prefs.d.touch_way = 0
	while not m.show_car and not m.race: await get_tree().process_frame
	while not m.race or m.race.state != "go": await get_tree().process_frame
	var s: Dictionary = m.pads.spots(); var c = m.race.racers[0].car; var z := get_viewport().get_visible_rect().size; print("TT screen ", z, " pads ", m.pads.size)
	tap(0, s.up[0], true); await rest(2.5); ok("gas", c.speed > 5 and c.throttle > 0.9)
	var a := Vector2(z.y * 0.28, z.y * 0.78); tap(1, a, true); await rest(0.1); var d := InputEventScreenDrag.new(); d.index = 1; d.position = a + Vector2(z.y * 0.1, 0); Input.parse_input_event(d); await rest(0.2); ok("steer right while on the gas", c.steer > 0.4 and c.throttle > 0.9)
	get_viewport().get_texture().get_image().save_png("user://touch.png"); tap(1, a, false); await rest(0.1); ok("wheel let go", absf(c.steer) < 0.05)
	var v: int = m.race.racers[0].brain.view; tap(2, s.cam[0], true); await rest(0.15); tap(2, s.cam[0], false); await rest(0.1); ok("camera", m.race.racers[0].brain.view != v)
	tap(2, s.stop[0], true); await rest(0.2); tap(2, s.stop[0], false); ok("pause", get_tree().paused and m.page != null); await rest(0.2)
	m.notification(NOTIFICATION_WM_GO_BACK_REQUEST); await rest(0.2); ok("back key goes on", not get_tree().paused and m.race != null)
	tap(3, s.down[0], true); await rest(1.0); ok("brake", c.brake > 0.9)
	tap(3, s.down[0], false); await rest(0.1); await ways(c, z); print("TOUCH bad ", bad); get_tree().quit()
func shot(n: String) -> void: get_viewport().get_texture().get_image().save_png("user://touch_%s.png" % n)
func drag(i: int, p: Vector2) -> void: var d := InputEventScreenDrag.new(); d.index = i; d.position = p; Input.parse_input_event(d)
func apart() -> bool:   # no two buttons on top of each other, all on the glass
	var s: Dictionary = m.pads.spots(); var k := s.keys(); var good := true
	for i in k.size():
		var a: Array = s[k[i]]; if a[0].x - a[1] < 0 or a[0].x + a[1] > m.pads.size.x or a[0].y + a[1] > m.pads.size.y: print("OFF ", k[i], " ", Prefs.d.touch_way, " size ", Prefs.d.touch_size); good = false
		if Prefs.d.touch_way == 2 and k[i] != "horn" and a[0].distance_to(m.pads.hub()) < a[1] + m.pads.rim() * 1.08: print("ON WHEEL ", k[i], " size ", Prefs.d.touch_size); good = false
		for j in range(i + 1, k.size()): if a[0].distance_to(s[k[j]][0]) < a[1] + s[k[j]][1]: print("OVER ", k[i], " ", k[j], " way ", Prefs.d.touch_way, " size ", Prefs.d.touch_size, " gas ", Prefs.d.touch_gas); good = false
	return good
func ways(c, z: Vector2) -> void:
	for w in 4:
		for g in 2:
			for q in 3:
				for f in 2: Prefs.d.touch_way = w; Prefs.d.touch_gas = g == 1; Prefs.d.touch_size = q; Prefs.d.touch_flip = f == 1; ok("room way %d gas %d size %d flip %d" % [w, g, q, f], apart())
	Prefs.d.touch_size = 1; Prefs.d.touch_flip = false; Prefs.d.touch_gas = false; m.pads.clear(); Prefs.d.touch_way = 1
	var s: Dictionary = m.pads.spots(); tap(0, s.left[0], true); await rest(0.2); ok("arrow left", c.steer < -0.9); shot("1"); tap(0, s.left[0], false); tap(0, s.right[0], true); await rest(0.2); ok("arrow right", c.steer > 0.9); tap(0, s.right[0], false); await rest(0.1); ok("arrows let go", absf(c.steer) < 0.05)
	Prefs.d.touch_way = 2; m.pads.clear(); var o: Vector2 = m.pads.hub(); var r: float = m.pads.rim(); tap(0, o + Vector2(0, -r), true)
	for i in 10: drag(0, o + Vector2(0, -r).rotated(1.2 * (i + 1) / 10.0)); await rest(0.02)
	await rest(0.1); ok("wheel turned right", c.steer > 0.6); shot("2"); tap(1, m.pads.spots().up[0], true); await rest(0.2); ok("gas while the wheel is held", c.throttle > 0.9 and c.steer > 0.6); tap(1, m.pads.spots().up[0], false); tap(0, o, false); await rest(0.9); ok("wheel comes back", absf(c.steer) < 0.05)
	Prefs.d.touch_way = 3; Prefs.d.touch_gas = true; m.pads.clear(); Touch.lean = Vector3(5.0, -8.0, -2.5); await rest(0.3); ok("lean right, gas by itself", c.steer > 0.7 and c.throttle > 0.9); shot("3"); Touch.lean = Vector3(-5.0, -8.0, -2.5); await rest(0.2); ok("lean left", c.steer < -0.7); Touch.lean = Vector3(0.1, -6.0, -7.0); await rest(0.2); ok("level", absf(c.steer) < 0.05)
	tap(0, m.pads.spots().down[0], true); await rest(0.2); ok("brake beats own gas", c.brake > 0.9 and c.throttle < 0.1); tap(0, m.pads.spots().down[0], false); Touch.lean = Vector3.INF; Prefs.d.touch_way = 0; Prefs.d.touch_gas = false; Prefs.d.touch_flip = true; m.pads.clear(); m.pads.queue_redraw()
	await rest(0.1); shot("0"); var p := Vector2(z.x - z.y * 0.28, z.y * 0.78); tap(0, p, true); await rest(0.05); drag(0, p + Vector2(z.y * 0.1, 0)); await rest(0.2); ok("other hand steers right", c.steer > 0.4); tap(0, p, false)
	Prefs.d.touch_flip = false; m._pause(); await rest(0.1); m._pause_touch(); await rest(0.4); shot("page"); ok("controls page while racing", m.page.find_children("*", "PanelContainer", true, false).size() > 5)

