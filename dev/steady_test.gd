extends Node
# How ui/steady.gd treats phones of different strength. The phone is made up: card time grows with the size of the picture, the processor has its own. Headless, --phone.
# Args: --script FILE another steady.gd to try. Ends with "STEADY bad=0".
var bad := 0
func ok(w: String, y: bool, x: Variant = "") -> void:
	if not y: bad += 1
	print("ok    " if y else "WRONG ", w, "  ", x)
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.save_off = true; Wallet.loaded = true; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m)
	for k in {"rivals": 1, "traffic": 0, "stage": 0, "kind": 0, "steady": true, "sharp": 0}: Prefs.d[k] = {"rivals": 1, "traffic": 0, "stage": 0, "kind": 0, "steady": true, "sharp": 0}[k]
	Prefs.set_grade(0)
	Prefs.d.dmode = 0 # A saved desktop upscaling mode must not pin the simulated phone.
	while not m.show_car: await get_tree().process_frame
	m._go("solo")
	while not m.race or m.race.state != "go": await get_tree().process_frame
	var r: Race = m.race; r.process_mode = PROCESS_MODE_DISABLED; for c in r.get_children(): if c.get_script() == Steady: r.remove_child(c); c.queue_free()
	var a := OS.get_cmdline_user_args(); var of: GDScript = load(a[a.find("--script") + 1]) if a.has("--script") else Steady
	print("STEADY focused ", DisplayServer.window_is_focused(), " phone ", Prefs.phone_like())
	var full := Prefs.scale; var v := get_viewport()
	for q in [["fast", 11.0, 9.0], ["card a little slow", 30.0, 12.0], ["card slow", 48.0, 16.0], ["card very slow", 75.0, 22.0], ["card far too slow", 130.0, 25.0], ["processor slow", 14.0, 27.0]]:
		Engine.max_fps = 60; v.scaling_3d_scale = full; var s: Node = of.new(); r.add_child(s); s.set_process(false); var t := 0.0; var tail := 0.0; var n := 0; var lo := 9.0; var hi := 0.0
		while t < 90.0:
			var k := v.scaling_3d_scale / full; var ms := maxf(maxf(q[1] * k * k, q[2]), 1000.0 / Engine.max_fps); s._process(ms / 1000.0); t += ms / 1000.0
			if t > 60.0: tail += ms; n += 1; lo = minf(lo, k); hi = maxf(hi, k)
		var fps := 1000.0 * n / tail; var best := 1000.0 / maxf(q[1] * 0.63 * 0.63, q[2])   # what this phone could do with the smallest picture
		ok(q[0], fps >= minf(best, 30.0) * 0.93, "%.1f fps, size %.2f to %.2f, possible %.0f" % [fps, lo, hi, best]); r.remove_child(s); s.free()
	Engine.max_fps = 60; v.scaling_3d_scale = full; var s: Node = of.new(); r.add_child(s); s.set_process(false)
	for i in 600: s._process(0.4 if i % 200 == 100 else 1.0 / 60)
	ok("one long frame now and then changes nothing", s.at == 0, s.at); print("STEADY bad=", bad); get_tree().quit()
