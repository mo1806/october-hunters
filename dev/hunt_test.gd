extends Node
# The hunt, rule by rule, in three parts that can run at once: -- 1 | 2 | 3. Headless, --fixed-fps 60, with a HOME of its own. Ends with "HUNT bad=0".
const Hunt := preload("res://game/hunt.gd")
var bad := 0
var m: Node
func ok(w: String, y: bool, x: Variant = "") -> void:
	if not y: bad += 1
	print("ok    " if y else "WRONG ", w, "" if y else "  got: %s" % [x])
func wait(n: int) -> void: for i in n: await get_tree().physics_frame
func start(turn: int) -> Race:   # odd: the computer hunts, even: we do
	Hunt.round_ = turn - 1; m._go("solo")
	while not m.race or m.race.state != "go": await get_tree().process_frame
	for r in m.race.racers: r.brain.set_physics_process(false); r.car.throttle = 0.0
	return m.race
func at(r: Race, q: Racer, s: float, off := 0.0, v := 0.0) -> void: q.s = s; q.car.put(r.lane.frame(s, off), v)
func hold(r: Race, a: Racer, b: Racer, gap: float, n: int, v := 0.0) -> void:   # b stays this far from a for n ticks, both at speed v
	for i in n:
		if a.cop: return
		at(r, a, a.s, -1.7, v); at(r, b, a.s - gap, 1.7, v); await wait(1)
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.save_off = true; Wallet.loaded = true; m = load("res://ui/main.tscn").instantiate(); add_child(m)
	for k in {"rivals": 3, "traffic": 3, "stage": 0, "kind": 5, "handling": 0, "radar": false, "tips": 2, "sky": 5}: Prefs.d[k] = {"rivals": 3, "traffic": 3, "stage": 0, "kind": 5, "handling": 0, "radar": false, "tips": 2, "sky": 5}[k]
	while not m.show_car: await get_tree().process_frame
	var part := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else "1"
	if part == "1": await one()
	elif part == "2": await two()
	else: await three()
	print("HUNT bad=", bad); get_tree().quit()
func one() -> void:
	# ---- who hunts, with friends
	Hunt.had = {}; var list := [{"human": true, "peer": 1}, {"human": true, "peer": 7}, {"human": true, "peer": 9}, {"human": false}]; var seen := {}
	for i in 3: Hunt.choose(list, false); var h := list.filter(func(q): return q.get("cop", false)); ok("one hunter, a person", h.size() == 1 and h[0].human); seen[h[0].peer] = true
	ok("everybody had a turn", seen.size() == 3, seen)
	# ---- the computer hunts us
	var r := await start(1); var me: Racer = r.racers[0]; var cop: Racer = r.hunt.hunters()[0]; var run: Array = r.racers.filter(func(q): return not q.cop)
	ok("four cars, one hunter, behind", r.racers.size() == 4 and r.hunt.hunters().size() == 1 and cop.s < me.s - 40, [cop.s, me.s]); ok("we run", not me.cop)
	while r.clock < 10.5: await wait(1)
	for i in run.size(): at(r, run[i], 7500.0 + i * 120)
	at(r, cop, 7300); await wait(5); ok("nobody near: nothing", me.held == 0.0)
	await hold(r, me, cop, 3.0, 90, 20.0); ok("the count runs", me.held > 1.2 and me.held < 1.8 and not me.cop, me.held); r.reset(me); ok("no way out by reset", me.resets == 0)
	at(r, cop, me.s - 100); await wait(60); ok("and falls again", me.held < 0.5, me.held)
	me.add("egg", 3); await hold(r, me, cop, 3.0, 205, 20.0); ok("not yet", not me.cop, me.held)
	await hold(r, me, cop, 3.0, 70, 20.0); ok("caught: police now", me.cop and me.caught and me.caught_at > 10 and me.item == "", [me.held]); ok("still driving", me.time == 0 and r.state == "go" and me.brain is Driver); ok("with a siren", me.car.has_node("Siren")); ok("counted", cop.catches == 1 and me.caught_by == cop.name)
	ok("hunters do not harm each other", r.mates(me, cop) and r.items.target(me, 1.0, 5000.0) != cop); me.immune = 0; r.items.hurt(me, "oil", cop); ok("oil of a mate passes", not me.fx.has("oil"))
	var b: Racer = r.hunt.running()[0]; b.immune = 0; r.items.hurt(b, "oil", me); ok("but not for a runner", b.fx.has("oil")); b.car.put(b.car.global_transform); b.fx.clear()
	for n in r.traffic.cars: n.live = n.live
	var t0 := r.clock; await hold(r, b, me, 3.0, 130, 0.0); ok("standing is twice as quick", b.cop and r.clock - t0 < 2.4, [b.held, r.clock - t0]); ok("the computer turned over", b.brain is Cop); b.brain.set_physics_process(false)
	# a hunter over the line comes back, a runner escapes
	var last_: Racer = r.hunt.running()[0]; at(r, last_, 9000.0); at(r, me, r.FINISH + 5); await wait(3); ok("hunter over the line comes back", me.time == 0 and me.s < last_.s and me.s > last_.s - 120, me.s)
	at(r, me, last_.s - 900); await wait(60); ok("far away, not at once", me.s < last_.s - 800, me.s); await wait(150); ok("far away for long: back", me.s > last_.s - 150, [me.s, last_.s])
	at(r, last_, r.FINISH + 3, 0, 10); await wait(4); ok("the last one escapes", last_.time > 0 and last_.place == 1 and not last_.cop, [last_.time, last_.place]); ok("it is over", r.ending)
	var order: Array = r.racers.duplicate(); order.sort_custom(func(x, y): return x.place < y.place); ok("order: fled, longest, shorter, hunter", order == [last_, b, me, cop], order.map(func(q): return q.name))
	var had := Wallet.coins; while m.page == null or r.state != "done": await wait(1)
	ok("paid", Wallet.coins > had and Wallet.coins - had <= Wallet.HUNT_MOST, Wallet.coins - had); m._quit_race(); await wait(5)
func two() -> void:   # we hunt; the only hunter leaves; all caught
	var r := await start(2); var me: Racer = r.racers[0]; ok("our turn", me.cop and me.first and me.brain is Driver); ok("our own siren is low", me.car.get_node("Siren").volume_db < -15)
	while r.clock < 10.5: await wait(1)
	var run: Array = r.hunt.running(); for i in 3: at(r, run[i], 7500.0 + i * 120)
	at(r, me, 7200); await wait(3); ok("a push from behind", me.car.get_meta("boost", 1.0) > 1.3, me.car.get_meta("boost", 1.0))
	r.leave(me); me.time = 9999.0; await wait(3); ok("somebody else hunts", r.hunt.hunters().size() == 1 and r.hunt.running().size() == 2); var h2: Racer = r.hunt.hunters()[0]; h2.brain.set_physics_process(false)
	for q in r.hunt.running(): await hold(r, q, h2, 3.0, 300, 0.0); if q.brain: q.brain.set_physics_process(false)
	ok("all caught ends it", r.ending and r.hunt.running().is_empty()); await wait(200); m._quit_race(); await wait(5)
func three() -> void:   # the others are as before
	Prefs.d.kind = 3; m._go("solo")
	while not m.race or m.race.state != "go": await get_tree().process_frame
	var r: Race = m.race; ok("the old chase has no hunt", r.hunt == null and r.racers.filter(func(q): return q.cop).size() > 0); var me: Racer = r.racers[0]; for q in r.racers: q.brain.set_physics_process(false)
	while r.clock < 6.2: await wait(1)
	var c2: Racer = r.racers.filter(func(q): return q.cop)[0]; for i in 200: at(r, me, 7000, -1.7); at(r, c2, 6998, 1.7); await wait(1)
	ok("and still arrests", me.caught and me.time == 9998.0 and not me.cop, [me.held, me.time])
