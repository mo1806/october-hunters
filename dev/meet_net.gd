extends Node
# Friends meet: a host, a guest, and one who comes late. Args: --as host | guest | late, all with --port N. Headless copies may run side by side.
var m: Node
var bad := 0
var me := ""
func until(f: Callable, s := 20.0) -> bool:
	var t := Time.get_ticks_msec()
	while not f.call():
		if Time.get_ticks_msec() - t > s * 1000: return false
		await get_tree().process_frame
	return true
func ok(w: String, y: bool) -> void: print("ok   " if y else "FAIL ", me, ": ", w); bad += int(not y); if not y and OS.get_cmdline_user_args().has("--strict"): OS.kill(OS.get_process_id())
func rest(s: float) -> void: await get_tree().create_timer(s).timeout
func meet() -> bool: return m.race != null and m.race.cfg.has("meet") and m.race.glass != null
func press(k: Key, down: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e)
func quiet() -> int: return m.world.parts().filter(func(n): return (n.has_meta("folk") or n.has_meta("parked")) and n.visible).size()
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); me = a[a.find("--as") + 1]; Prefs.read(); Prefs.save_off = true; Prefs.d.full = false;
	if ResourceLoader.exists("res://net/talk.gd"): load("res://net/talk.gd").fake = true
	m = load("res://ui/main.tscn").instantiate(); add_child(m); Wallet.loaded = true
	while not m.show_car: await get_tree().process_frame
	Prefs.d.name = {"host": "أحمد", "guest": "سارة", "late": "كريم"}[me]; Prefs.d.car = {"host": "evo9", "guest": "corolla22", "late": "e36"}[me]; Prefs.d.meet_at = 0; Prefs.d.meet_sky = 1; Prefs.d.rivals = 1; Prefs.d.stage = 0; Prefs.d.kind = 0; Prefs.d.traffic = 0
	print(me, " ready ", Time.get_ticks_msec()); await call(me); print("DONE ", me, " bad=", bad); OS.kill(OS.get_process_id())
func enter() -> void:
	m._choose("net"); m.lobby = true; m._lobby()
	while not m.net.on or m.net.people.is_empty(): m.net.join("127.0.0.1"); await until(func(): return not m.net.people.is_empty(), 3)
func host() -> void:
	var n: Net = m.net; m._gather(); ok("page to open a room", m.page_name == "lobby"); n.open(); await get_tree().process_frame; ok("room is for meeting", n.meet == {"at": 0, "sky": 1})
	ok("guest came", await until(func(): return n.people.size() >= 2, 60)); m.Gather.choose(m, 2, 1); await rest(0.5); var before := quiet(); m.Gather.set_out(m); ok("host in the place", await until(meet)); var r = m.race
	ok("crowd and parked cars were there, now gone: %d -> %d" % [before, quiet()], before > 0 and quiet() == 0); ok("no traffic", r.traffic.cars.is_empty())
	ok("two cars", r.here() == 2); ok("mic signs over both", await until(func(): return r.get_children().filter(func(x): return x is Sprite3D and x.is_now >= 2).size() == 2, 8)); n.talk.shut(); ok("late one came in", await until(func(): return r.here() == 3, 60)); ok("three names", r.racers.map(func(q): return q.name) == ["أحمد", "سارة", "كريم"])
	# the guest walks; we see it
	ok("guest got out here too", await until(func(): return r.walkers.size() > 0 and r.walkers.has(r.racers[1]), 30))
	var w = r.walkers.get(r.racers[1]); if w: var p: Vector3 = w.global_position; await rest(2.0); ok("guest walks: %.1f m" % p.distance_to(w.global_position), p.distance_to(w.global_position) > 1.5); ok("driver's seat empty", not r.racers[1].car.pilot.visible)
	# drive
	var c = r.me.car; var s0: Vector3 = c.global_position; press(KEY_W, true); await rest(1.6); press(KEY_W, false); ok("own car drives: %.1f m" % s0.distance_to(c.global_position), s0.distance_to(c.global_position) > 2.0); press(KEY_S, true); await rest(1.2); press(KEY_S, false)
	# into the wall as fast as it goes: nobody leaves the place
	c.put(r.yard.global_transform * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(20, 0.05, 0)), 45.0); await rest(2.0); ok("stays inside", r.yard.holds(c.global_position)); ok("not broken", c.health > 0.99); r.reset(r.me); await rest(0.4)
	# another place for everybody
	for k in [3, 4, 0]:
		n.meet_to(k, 0 if k == 4 else 1); await rest(1.3); ok("all moved to %s" % r.Yard.LIST[k].id, r.racers.all(func(q): return r.yard.holds(q.car.global_position)) and r.walkers.is_empty()); ok("rest on the ground there", r.racers.all(func(q): return absf(q.car.linear_velocity.y) < 0.6 and q.car.global_basis.y.y > 0.98))
	# picture
	ok("a closed microphone stays closed", not n.talk.open); r.photo(); await get_tree().process_frame; ok("picture booth", r.shooting and m.page_name == "photo"); r.next_target(); r.timer(); await rest(0.5); m._back(); await get_tree().process_frame; ok("Esc leaves the booth, not the place", not r.shooting and m.race == r and m.page == null)
	m._pause(); ok("pause page", m.page != null); await rest(0.3); m._back(); ok("and back", m.page == null)
	# a race from here
	n.race_key(); ok("clock runs", n.call_.get("in") == [1]); ok("guest joins the race", await until(func(): return n.call_.get("in", []).size() == 2, 15)); n.call_.left = 2.5; n.race_called.rpc(n.call_, "")
	ok("race began", await until(func(): return m.race != null and not m.race.cfg.has("meet") and m.race.state == "go", 40)); r = m.race; ok("two drive and one rival", r.racers.size() == 3 and r.racers.filter(func(q): return q.human).size() == 2); await rest(1.5); ok("crowd is back on the road", quiet() > 0); ok("world runs again", not m.world.showcase)
	for q in r.racers: q.time = 0.0
	r._end_soon(); ok("results", await until(func(): return r.state == "done" and m.page != null, 10)); var b: Array = m.page.find_children("*", "Button", true, false).filter(func(x): return x.text == "رجوع للتجمّع"); ok("button back to the place", b.size() == 1); if b: b[0].pressed.emit()
	ok("together again", await until(func(): return meet() and m.race.here() == 3, 40)); ok("late one leaves", await until(func(): return m.race.here() == 2, 30)); ok("guest leaves", await until(func(): return m.race.here() == 1, 30)); ok("still here alone", meet()); m._quit_race(); await rest(0.5); ok("menu, all as before", m.race == null and quiet() > 0 and not n.on)
func guest() -> void:
	var n: Net = m.net; await enter(); ok("sees that it is a meeting", await until(func(): return m.Gather.called(m) and m.page_name == "lobby")); ok("sees the place change", await until(func(): return n.people.get(1, {}).get("meet", {}).get("at") == 2)); ok("in", await until(meet, 60)); var r = m.race; ok("the late one appears", await until(func(): return r.here() == 3, 60))
	ok("microphone opens by itself", n.talk.open); ok("hears the others", await until(func(): return n.people.keys().any(func(p): return p != n.id and n.talk.speaking(p)), 8)); r.step(); await rest(0.3); ok("on foot", r.foot() != null); r.turn.x = 0.0; press(KEY_W, true); await rest(3.5); press(KEY_W, false); r.pose_(2); ok("stands with hands on the hips", r.foot() and r.foot().pose() == 2)
	ok("moved to the garage, back in the car", await until(func(): return r.cfg.meet == 3 and r.foot() == null, 40)); ok("garage light", r.cams[r.me].environment != null); ok("and out of it", await until(func(): return r.cfg.meet == 0 and r.cams[r.me].environment == null, 30))
	ok("called to a race", await until(func(): return not n.call_.is_empty(), 30)); n.race_key(); ok("is in", await until(func(): return n.call_.get("in", []).has(n.id), 5)); ok("drives", await until(func(): return m.race and not m.race.cfg.has("meet") and m.race.state == "go", 50)); ok("small sign over the host: closed", await until(func(): return m.race.get_children().any(func(x): return x is Sprite3D and not x.big and x.is_now == 1 and x.r.peer == 1), 5)); ok("own car", m.race.racers.any(func(q): return q.local and q.human and q.brain is Driver))
	ok("back in the place", await until(func(): return meet(), 60)); ok("others leave", await until(func(): return m.race.here() == 2, 30)); await rest(1.0); m._quit_race(); await rest(0.6)
func late() -> void:
	var n: Net = m.net; await rest(6.0); await enter(); ok("walks straight in", await until(meet, 60)); var r = m.race; ok("everybody is here", r.here() == 3); ok("knows itself", r.me.name == "كريم"); ok("sees the walker", await until(func(): return r.walkers.size() == 1, 20)); ok("night too", Weather.kind == 1)
	ok("looks on at the race", await until(func(): return m.race and not m.race.cfg.has("meet") and m.race.state == "go", 90)); ok("without a car", not m.race.racers.any(func(q): return q.local and q.human)); ok("back again", await until(func(): return meet(), 60)); await rest(1.5); m._quit_race(); await rest(0.6)
