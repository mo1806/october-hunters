extends Node3D
# 1. Several players: is the road as full side by side as far apart? 2. Online: who is over the line first stays first, also with slow clocks.
# Headless with --fixed-fps 60. Ends with "CROWD bad=0".
class Road extends Node3D:
	var shift := Vector2.ZERO
	var whole := preload("res://world/whole.gd")
	func road() -> Dictionary: return whole.road()
	func lane() -> Lane: return Lane.make(road().rt.map(func(x): return Vector2(x[0], x[1]) - shift), 4, 0.10, road().up)
class Wire extends Node:   # stands in for Net
	var host := true
	var id := 1
	var said := []
	func placed(i: int, t: float) -> void: said.append([i, t])
var bad := 0
func ok(n: String, b: bool, x: Variant = "") -> void:
	if not b: bad += 1
	print("ok    " if b else "WRONG ", n, "" if b else "  got: %s" % [x])
func _ready() -> void:
	await get_tree().process_frame; Npc.mild = 0; seed(5)
	order()
	var a := OS.get_cmdline_user_args()   # -- old | 6 | 850 | 3000 | four: only that part, so that they can run at the same time
	for old in [true, false]:
		for gap in [6.0, 850.0, 3000.0]: if a.is_empty() or old == a.has("old") and (a.has(str(int(gap))) or a[0] == "old" and a.size() == 1): await road(old, gap)
	if a.is_empty() or a.has("four"): await road(false, 3000.0, 4)
	print("CROWD bad=%d" % bad); get_tree().quit(1 if bad else 0)
func road(old: bool, gap: float, many := 2) -> void:
	var w := Road.new(); add_child(w); var L0 := Lane.make(w.road().rt, 4, 0.1); var o := L0.at(6000.0); w.shift = Vector2(o.x, o.z); var room := SubViewport.new(); room.own_world_3d = true; add_child(room)
	var host := Traffic.new(); add_child(host); host.setup(w, 120, 7, 1 if old else many); var guest := Traffic.new(); room.add_child(guest); guest.remote = true; guest.setup(w, 120, 7, 1 if old else many)
	var L := host.streams[0]; var s := []; var me: Array[Car] = []
	for i in many:
		s.append(1500.0 + gap * i); var c := Car.make("evo9", Color.RED, 0.1); add_child(c); c.freeze = true; c.process_mode = PROCESS_MODE_DISABLED; c.collision_layer = 0; c.global_transform = L.frame(s[i], 1.8); me.append(c)
		for q in [host, guest]: q.humans.append(c); q.racers.append(c); q.place[c] = [s[i], 1.8]
	host.begin(); var n := 0; var sum := []; var got := 0; var near := 1e9; var was := {}; var miss := 0; var all := 0; var size_ := 0; sum.resize(many); sum.fill(0.0)
	for i in host.cars.size(): was[i] = host.cars[i].live
	while n < 60 * 50:
		await get_tree().physics_frame; n += 1
		for i in many: s[i] += 32.0 / 60; me[i].global_transform = L.frame(s[i], 1.8); me[i].speed = 32.0
		if n % 2 == 0:
			var eye: Car = null if old else me[1]; var b := host.pack(n / 2 % host.parts(eye), eye)
			var sent := 0
			for packet in Traffic.packets(b):
				size_ = maxi(size_, packet.size())
				guest.unpack(packet, 0.05)
				sent += packet.size()
			if sent != b.size(): ok("all car records sent", false, sent)
		for i in host.cars.size():
			var h := host.cars[i]
			if h.live and not was[i]: for c in me: near = minf(near, c.global_position.distance_to(h.global_position))
			was[i] = h.live
		if n > 60 * 25 and n % 30 == 0:
			got += 1
			for i in many: sum[i] += host.cars.filter(func(h): return h.live and host._by(h.global_position, me[i])).size()
			for i in host.cars.size():
				var h := host.cars[i]
				if h.live and not h.loose and h.global_position.distance_to(me[1].global_position) < 250.0: all += 1; miss += int(not guest.cars[i].live or guest.cars[i].global_position.distance_to(h.global_position) > 6.0)
	var a := sum.map(func(x): return roundi(x / got))
	print("%s, %d players %4.0f m apart: around each one %s of pool %d, closest new car %.0f m, biggest message %d, guest misses %d of %d" % ["BEFORE" if old else "NOW   ", many, gap, a, host.cars.size(), near, size_, miss, all])
	if not old:
		var want := 96.0 if many == 2 else 55.0
		ok("everybody has a crowd", a.min() >= want * 0.8 and a.max() <= 120 * 1.1, a); ok("no car appears close", near > 300.0, near); ok("the guest sees what is near", miss <= all * 0.02, [miss, all]); ok("messages stay small", size_ < 1390, size_)
	for q in [host, room, w] + me: q.queue_free()
	await get_tree().process_frame
func order() -> void:
	var w := Wire.new(); add_child(w); var r := Race.new(); r.net = w; add_child(r); r.set_physics_process(false); r.set_process(false); r.state = "go"
	for n in 4: var q := Racer.new(); q.name = str(n); q.human = n < 3; q.car = Car.make("evo9", Color.RED, 0.1); r.add_child(q.car); r.racers.append(q)
	var a := r.racers
	r.clock = 100.0; r.arrived(a[0], 100.0); r._settle(); ok("no place in the first moment", not a[0].sure and w.said.is_empty())
	r.clock = 100.1; r.arrived(a[1], 99.9)   # was over the line before, its message took longer
	r.clock = 100.4; r._settle(); ok("the real first is first", a[1].place == 1 and a[0].place == 2 and a[1].sure and a[0].sure, [a[0].place, a[1].place])
	r.clock = 101.0; r.arrived(a[2], 95.0); r.clock = 101.5; ok("the race waits for the last place", not r.ending); r._settle()   # a hopelessly late message or a wrong clock
	ok("nobody takes a given place", a[1].place == 1 and a[0].place == 2 and a[2].place == 3, a.map(func(q): return q.place)); ok("all were told in order", w.said.map(func(q): return q[0]) == [1, 0, 2], w.said); ok("the end comes", r.ending)
	r._guess(); ok("who is still driving comes last", a[3].place == 4, a[3].place)
	# a guest whose own clock is slow: the host's time replaces its own
	var g := Race.new(); add_child(g); g.set_physics_process(false); g.set_process(false); g.net = Wire.new(); g.add_child(g.net); g.net.host = false; g.state = "go"; g.racers = a
	for q in a: q.time = 0.0; q.sure = false
	a[1].time = 80.0; g._placed(a[0], 100.0); g._placed(a[1], 101.0); ok("a slow clock wins nothing", a[0].place == 1 and a[1].place == 2 and a[1].time == 101.0)
	r.queue_free(); g.queue_free()
