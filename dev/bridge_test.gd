extends Node3D
# Traffic on the bridge as the other players see it: one computer sends, a second one follows, with late and lost messages between them.
# Also: does a new car ever appear close to a player? Two players drive 550 m apart. Run headless with --fixed-fps 60.   -- [secs]
class Road extends Node3D:
	var shift := Vector2.ZERO
	var whole := preload("res://world/whole.gd")
	func road() -> Dictionary: return whole.road()
	func lane() -> Lane: return Lane.make(road().rt.map(func(x): return Vector2(x[0], x[1]) - shift), 4, 0.10, road().up)
var bad := 0
func ok(n: String, b: bool) -> void:
	if not b: bad += 1
	print("   ", "ok    " if b else "WRONG ", n)
func _ready() -> void:
	await get_tree().process_frame
	var secs := 90.0; var a := OS.get_cmdline_user_args()
	if a.size() and a[0].is_valid_float(): secs = float(a[0])
	var ran := 0; var only := a[1] if a.size() > 1 else ""
	for q in [["level road", 7000.0, 0.05, 0.0, 0.0], ["bridge, good line", 17000.0, 0.05, 0.0, 0.0], ["bridge, bad line", 17000.0, 0.15, 0.05, 0.7], ["bridge, bad line 2", 23000.0, 0.15, 0.05, 0.7]]: if only == "" or only in q[0]: ran += 1; await run(q[0], q[1], q[2], q[3], q[4], secs)
	print("BRIDGE ", "ALL GOOD" if bad == 0 and ran > 0 else "%d WRONG" % bad); get_tree().quit(1 if bad else 0)
func run(title: String, s0: float, lag: float, loss: float, hole: float, secs: float) -> void:
	Npc.mild = 0; seed(5); var w := Road.new(); add_child(w); var r0: Array = w.road().rt[0]
	var L0 := Lane.make(w.road().rt, 4, 0.1); var o := L0.at(s0 + 1500.0); w.shift = Vector2(o.x, o.z)
	var room := SubViewport.new(); room.own_world_3d = true; add_child(room)
	var host := Traffic.new(); add_child(host); host.setup(w, 120, 7)
	var guest := Traffic.new(); room.add_child(guest); guest.remote = true; guest.setup(w, 120, 7)
	var L := host.streams[0]; var s := [s0, s0 + 550.0]; var me: Array[Car] = []
	for i in 2:
		var c := Car.make("evo9", Color.RED, 0.1); add_child(c); c.freeze = true; c.process_mode = PROCESS_MODE_DISABLED; c.collision_layer = 0; me.append(c); c.global_transform = L.frame(s[i], 1.8)
		host.humans.append(c); guest.humans.append(c); host.racers.append(c); guest.racers.append(c); host.place[c] = [s[i], 1.8]
	host.begin()
	var post := []; var t := 0.0; var n := 0; var rn := RandomNumberGenerator.new(); rn.seed = 3; var was := {}; var born := {}; var near := 1e9; var births := 0
	var high := 0.0; var sum := 0.0; var many := 0; var sunk := 0; var far := 0.0; var jumps := 0; var cost := 0
	for i in host.cars.size(): born[i] = host.cars[i].live
	while t < secs:
		await get_tree().physics_frame
		t += 1.0 / 60; n += 1
		for i in 2: s[i] += 24.0 / 60; me[i].global_transform = L.frame(s[i], 1.8); me[i].speed = 24.0
		if n % 2 == 0:
			var k := n / 2; var of := host.parts(); var p := -1
			if of > 2: p = k % of
			elif k % 2 == 0: p = k / 2 % 2
			if p >= 0 and rn.randf() >= loss:
				var at := t + lag
				if hole > 0.0 and fmod(t, 6.0) < hole: at = t - fmod(t, 6.0) + hole + lag   # everything of that time comes at once
				post.append([at, host.pack(p), t])
		while post.size() and post[0][0] <= t: var q: Array = post.pop_front(); guest.call("unpack", q[1]) if guest.get_method_argument_count("unpack") == 1 else guest.call("unpack", q[1], lag)
		if n % 60 == 0: var u := Time.get_ticks_usec(); guest._follow(0.0, n / 60 % 2); cost += Time.get_ticks_usec() - u
		for i in host.cars.size():
			var h := host.cars[i]; var g := guest.cars[i]
			if h.live and not born[i]:
				births += 1
				for c in me: near = minf(near, c.global_position.distance_to(h.global_position))
			born[i] = h.live
			if g.live and h.live and not g.loose and not h.loose and t > 2.0:
				var f := g.path.find(g.global_position, g.s); var e := absf(g.global_position.y - g.path.y - g.path.rise(f.x)); high = maxf(high, e); sum += e; many += 1; sunk += int(e > 0.25)
				if h.global_position.distance_to(g.global_position) < 60: far = maxf(far, h.global_position.distance_to(g.global_position))
				if was.has(i) and was[i].distance_to(g.global_position) > 2.0 and was[i].distance_to(g.global_position) < 60.0 and guest._sees(g.global_position) < 150.0: jumps += 1   # further away it may be put right at once
				was[i] = g.global_position
			else: was.erase(i)
	print("%s: height wrong by %.2f m at worst, %.3f on average, %.1f%% of the time more than 25 cm; place wrong by %.1f m at worst; %d jumps near a player; %d new cars, the closest %.0f m from a player; following costs %.2f ms" % [title, high, sum / maxi(1, many), 100.0 * sunk / maxi(1, many), far, jumps, births, near, cost / 1000.0 / (n / 60)])
	ok("on the road", high < 0.25); ok("no jumps", jumps == 0); ok("new cars are far away", near > 300.0 and births > 5)
	host.queue_free(); room.queue_free(); w.queue_free()
	for c in me: c.queue_free()
	await get_tree().process_frame
