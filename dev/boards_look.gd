extends Node
# The leaderboards. Args: width height [--server ws://… for the real way there and back]. Pictures user://boards_*.png
var m: Node; var bad := 0
func ok(n: String, v: bool, x: Variant = "") -> void: bad += int(not v); print("BRD ", "ok   " if v else "FAIL ", n, " ", "" if v else x)
func shot(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://boards_%s.png" % n)
func rest(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; m = load("res://ui/main.tscn").instantiate(); add_child(m); get_window().size = Vector2i(int(a[0]), int(a[1]))
	while not m.show_car: await get_tree().process_frame
	get_window().size = Vector2i(int(a[0]), int(a[1])); var R = m.recs.get_script(); var tag := a[0]
	m.recs.boards = R.clean(JSON.parse_string(FileAccess.get_file_as_string("res://data/boards.json"))); m.recs.wait = []; Account.title = ""; Account.token = ""; m._menu(); await rest(2.0); var b = m.board
	ok("ten reactions, best first", b.list[0][0] == "react" and b.list[0][4].size() == 10 and b.list[0][4][0][1] == 0.002 and b.list[0][4][9][1] == 0.034, b.list[0]); ok("a row for each", b.many() >= 10, b.many()); await shot(tag + "_react")
	b.turn(1); await rest(0.16); await shot(tag + "_moving"); await rest(1.5); await shot(tag + "_empty")
	var was: int = b.at; await rest(b.STAY); ok("moves by itself", b.at != was)
	var e := InputEventKey.new(); e.keycode = KEY_TAB; e.physical_keycode = KEY_TAB; e.pressed = true; was = b.at; Input.parse_input_event(e); await rest(0.1); ok("Tab", b.at == posmod(was + 1, b.list.size()), [was, b.at])
	m.recs.add("drag402", 11.0, "e36"); ok("a guest has no place", m.recs.wait.is_empty())
	Account.title = "Mo-ADMIN"; for q in [["drag402", 12.337, "f80"], ["drag402", 11.913, "f80"], ["speed", 241.4, "f80"], ["race:0", 143.21, "evo9"], ["combo", 14, "e36"]]: m.recs.add(q[0], q[1], q[2])
	ok("only the best of a player", R.shown("drag402").size() == 1 and R.shown("drag402")[0][1] == 11.913, R.shown("drag402")); var i := 0
	i = b.list.map(func(q): return q[0]).find("drag402"); b.turn(i - b.at); await rest(1.8); await shot(tag + "_drag"); m.recs.add("race:3", 200.0, "e36"); ok("stays on the same one when others arrive", b.list[b.at][0] == "drag402", b.list[b.at])
	# what a finished race writes down
	m.recs.wait = []; var r := Racer.new(); r.human = true; r.info = {"car": "e36"}; r.time = 140.0; r.s = 6000.0; r.best = 7; m.race = Race.new(); m.race.FINISH = 5790.0; m.race.racers.append(r); m.last = {"cfg": {"mode": "solo", "stage": 2}}
	m._note(); ok("race and combo", m.recs.wait.map(func(q): return q.board) == ["combo", "race:2"], m.recs.wait); m.recs.wait = []; r.s = 5000.0; r.best = 0; m._note(); ok("an estimated time does not count", m.recs.wait.is_empty()); r.s = 6000.0; m.last.cfg.chase = true; m._note(); ok("nor a chase", m.recs.wait.is_empty()); m.race.free(); m.race = null
	if a.has("--server") and not a.has("--alone"):
		Account.title = ""; Account.dir = "user://boards_test/"; DirAccess.make_dir_recursive_absolute(Account.dir); var n := "try " + str(randi() % 1000000); var why: String = await m.acc.enter(true, n, "secret1"); ok("account", why == "", why); await rest(1.0)
		m.recs.add("drag201", 7.5, "e36"); m.recs.add("react", 0.0015, "e36"); await rest(2.0); ok("sent, nothing waits", m.recs.wait.is_empty(), m.recs.wait); m.recs.asked = -1e9; await m.recs.ask()
		ok("the server has them", m.recs.boards.get("drag201", []).any(func(q): return q[0] == n and q[1] == 7.5), m.recs.boards); ok("the server has the ten by hand", m.recs.boards.get("react", []).any(func(q): return q[1] == 0.01), m.recs.boards.get("react")); print("BRD boards ", m.recs.boards.keys())
	print("BRD bad ", bad); get_tree().quit()
