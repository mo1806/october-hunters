extends Node
# Phone buttons with real touches (run with --phone): gas, steering, horn, camera, pause and back. Picture user://touch.png
var m: Node; var bad := 0
func ok(w: String, y: bool) -> void: print("ok   " if y else "FAIL ", w); bad += int(not y)
func tap(i: int, p: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = down; Input.parse_input_event(e)
func rest(t: float) -> void: await get_tree().create_timer(t, true).timeout
func _ready() -> void:
	m = load("res://ui/main.tscn").instantiate(); Prefs.save_off = true; Wallet.loaded = true; add_child(m); DisplayServer.window_set_size(Vector2i(1920, 864)); Prefs.d.full = false
	while not m.show_car and not m.race: await get_tree().process_frame
	while not m.race or m.race.state != "go": await get_tree().process_frame
	var s: Dictionary = m.pads.spots(); var c = m.race.racers[0].car; var z := get_viewport().get_visible_rect().size; print("TT screen ", z, " pads ", m.pads.size)
	tap(0, s.up[0], true); await rest(2.5); ok("gas", c.speed > 5 and c.throttle > 0.9)
	var a := Vector2(z.y * 0.28, z.y * 0.78); tap(1, a, true); await rest(0.1); var d := InputEventScreenDrag.new(); d.index = 1; d.position = a + Vector2(z.y * 0.1, 0); Input.parse_input_event(d); await rest(0.2); ok("steer right while on the gas", c.steer > 0.4 and c.throttle > 0.9)
	get_viewport().get_texture().get_image().save_png("user://touch.png"); tap(1, a, false); await rest(0.1); ok("wheel let go", absf(c.steer) < 0.05)
	var v: int = m.race.racers[0].brain.view; tap(2, s.cam[0], true); await rest(0.15); tap(2, s.cam[0], false); await rest(0.1); ok("camera", m.race.racers[0].brain.view != v)
	tap(2, s.stop[0], true); await rest(0.2); tap(2, s.stop[0], false); ok("pause", get_tree().paused and m.page != null); await rest(0.2)
	m.notification(NOTIFICATION_WM_GO_BACK_REQUEST); await rest(0.2); ok("back key goes on", not get_tree().paused and m.race != null)
	tap(3, s.down[0], true); await rest(1.0); ok("brake", c.brake > 0.9); print("TOUCH bad ", bad); get_tree().quit()
