extends Node
# The sliding plate: comes once, is touched, gives the present, warns in the last two hours, keeps out of races. Pictures in $OUT
var m: Node; var bad := 0
func ok(n: String, v: bool, x: Variant = "") -> void: bad += int(not v); print("ok   " if v else "FAIL ", n, " ", "" if v else x)
func rest(t: float) -> void: await get_tree().create_timer(t, true).timeout
func shot(n: String) -> void:
	for i in 3: await get_tree().process_frame
	RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_webp(OS.get_environment("OUT") + "/notice_%s.webp" % n, true, 0.85)
func at(hour: float, day: int) -> void: Account.clock = (floorf(Time.get_unix_time_from_system() / 86400.0) + day) * 86400.0 + hour * 3600.0 - 7200.0 - Time.get_ticks_msec() / 1000.0
func words() -> String: return m.notice.plate.text if m.notice.plate else ""
func wait(t: float) -> void:   # until a plate is there
	var e := Time.get_ticks_msec() + int(t * 1000)
	while not m.notice.plate and Time.get_ticks_msec() < e: await get_tree().process_frame
	await rest(0.6)
func _ready() -> void:
	m = load("res://ui/main.tscn").instantiate(); Prefs.save_off = true; Wallet.loaded = true; add_child(m); Prefs.d.full = false
	while not m.show_car: await get_tree().process_frame
	Account.title = ""; Account.token = ""; m._menu(); await wait(5.0); ok("nothing for a guest", words() == "", words())
	Wallet.coins = 1000; at(12, 0); Account.title = "صقر 42"; Account.token = "x"; m.acc.first = false; Account.start = Account.today() - 1; Account.mask = 1; m._garage(m._menu)
	await rest(0.5); var had := get_viewport().gui_get_focus_owner(); await wait(6.0); ok("the present is told on another page", words().contains("300"), words()); ok("the selection stays", get_viewport().gui_get_focus_owner() == had and had != null, [had, get_viewport().gui_get_focus_owner()]); await shot("garage")
	var r: Rect2 = m.notice.plate.get_global_rect(); ok("inside the picture", get_viewport().get_visible_rect().encloses(r), r); var page: Control = m.page
	for down in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = get_viewport().get_screen_transform() * r.get_center(); e.global_position = e.position; Input.parse_input_event(e); await rest(0.1)
	ok("a click takes it", Wallet.coins == 1300 and not Account.gift_ready(), Wallet.coins); ok("the coins on the page follow", m.purse.text.contains("1,300"), m.purse.text); ok("the page stays", m.page == page and m.page_name == "garage"); await rest(0.5); await wait(3.0); ok("says what came", words().contains("أخدت 300") and words().contains("400"), words())
	await rest(8.5); ok("goes by itself", words() == "", words()); await rest(3.0); ok("does not come again", words() == "", words())
	at(12, 1); m._menu(); await wait(5.0); ok("next day: next present", words().contains("400"), words()); await shot("main"); m._gift(); await rest(1.6); ok("the button says it on the same plate", words().contains("أخدت 400"), words()); await shot("took"); await rest(8.5)
	at(22.5, 2); await wait(5.0); ok("last two hours", words().contains("هتروح") and words().contains("500"), words()); await shot("late"); await rest(8.5); ok("once", words() == "", words())
	at(12, 3); m._go("solo"); await rest(6.0); ok("not in a race", words() == "" and m.race != null, words())
	print("DONE bad=", bad); get_tree().quit()
