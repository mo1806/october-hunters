extends Node
# The rules can be set in every mode and changed in the middle of the game. Args: roam | career | solo (one run each). Pictures into OUT.
var m: Node; var bad := 0
func ok(w: String, y: bool) -> void:
	if not y: bad += 1
	print("ok    " if y else "WRONG ", w)
func wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		if not DisplayServer.window_can_draw() and DisplayServer.get_name() != "headless": RenderingServer.force_draw(false)
func shot(n: String) -> void:
	await wait(12); if DisplayServer.get_name() == "headless": return
	get_viewport().get_texture().get_image().save_webp(OS.get_environment("OUT") + "/rules_%s.webp" % n, true, 0.88)
func row(t: String) -> Node:
	for x in m.page.find_children("*", "PanelContainer", true, false): if x.has_method("to") and x.name_l.text.begins_with(t): return x
	return null
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; get_tree().create_timer(110.0).timeout.connect(func(): print("RULES out of time"); get_tree().quit()); var how: String = OS.get_cmdline_user_args()[0]
	Prefs.read(); Prefs.save_off = true; Wallet.loaded = true; m = load("res://ui/main.tscn").instantiate(); add_child(m); DisplayServer.window_set_size(Vector2i(1280, 720)); Prefs.d.full = false; Prefs.d.quality = 1; Prefs.d.traffic = 1; Prefs.d.sky = 0; Prefs.d.handling = 0; Prefs.d.damage = true; Prefs.d.radar = false; Prefs.d.throws = false; Prefs.d.bump = 0; Prefs.d.kind = 0; Prefs.d.rivals = 2; Prefs.d.stage = 0
	Prefs.d.tips = 2; while not m.show_car: await get_tree().process_frame
	if how != "solo": await m.club.home()
	m._ready_to(how); await shot(how + "_page")
	if how == "career": row("المنافسين").to(4); row("طول").to(2); row("مستواهم").to(3)
	elif how == "roam": row("عربيات").to(3); row("تبدأ").to(2)
	var want: int = {"career": 5, "roam": 4, "solo": 3}[how]
	if how == "solo": m._go("solo")
	else: m.club.launch(how == "career")
	while not m.race or m.race.clock < 1.5: await get_tree().process_frame
	var r: Race = m.race; ok("cars in the race %d" % r.racers.size(), r.racers.size() == want); ok("traffic 120", r.traffic.cars.size() == 120)
	if how == "career": ok("length", is_equal_approx(r.FINISH - r.START, 2000.0) and r.cfg.level == 2)
	if how == "roam": ok("place", absf(r.racers[0].s - 6210.0) < 200.0)
	m._pause(); await wait(4); m._pause_rules(); await shot(how + "_live")
	for q in [["الزحمة", 2], ["الجو", 1], ["رادارات", 0], ["رمي", 0], ["السواقة", 1], ["العربية اللي", 1]]: row(q[0]).to(q[1])
	ok("traffic 170", r.traffic.cars.size() == 170); ok("radar", r.rad != null); ok("throwing", Items.on and r.items.boxes.size() > 0); ok("breaks and realistic", not r.tough and not r.racers[0].car.easy); ok("mild", Npc.mild == 1 and r.traffic.cars[5].mass > r.traffic.cars[5].info.mass * 30)
	ok("boxes on this road", r.items.boxes.all(func(b): return b.s > r.START and b.s < r.FINISH)); ok("night lamps", Weather.night > 0 and r.racers[0].car.has_meta("beams") and r.traffic.cars[3].glow != null)
	m._resume(); await get_tree().create_timer(5.0).timeout; await shot(how + "_night"); ok("still running", m.race == r and r.clock > 5.0)
	m._pause(); m._pause_rules()
	for q in [["الزحمة", 3], ["الجو", 0], ["رادارات", 1], ["رمي", 1], ["السواقة", 0], ["العربية اللي", 0]]: row(q[0]).to(q[1])
	await wait(3); ok("empty road", r.traffic.cars.is_empty()); ok("no radar, no throwing", r.rad == null and not Items.on); ok("arcade, tough", r.tough and r.racers[0].car.easy); ok("day lamps off", not r.racers[0].car.get_meta("beams")[0].visible)
	m._resume(); await get_tree().create_timer(4.0).timeout; await shot(how + "_empty")
	m._pause(); m._pause_rules()
	for b in m.page.find_children("*", "Button", true, false): if b.text.begins_with("غيّر الباقي"): b.pressed.emit(); break
	var t := Time.get_ticks_msec()
	while (m.race or m.page_name != "solo") and Time.get_ticks_msec() - t < 20000: await get_tree().process_frame
	await wait(6); ok("back at the rules of " + how, m.page_name == "solo" and m.rules_for == how and m.race == null)
	print("RULES ", how, " bad=", bad); get_tree().quit()
