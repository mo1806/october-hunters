extends Node
# What each part of the game's own thinking costs, in microseconds a frame: every part is called by hand 60 times in the middle of a race.
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.save_off = true; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); var a := OS.get_cmdline_user_args(); Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.view = 0; Prefs.d.quality = 1; Prefs.d.rivals = 5; Prefs.d.traffic = 1; Prefs.d.kind = 0
	while not m.show_car: await get_tree().process_frame
	m._go("solo", true)
	while not m.race: await get_tree().process_frame
	if a.has("--hitch"): await hitch(m)
	if a.has("--trace"): await trace(m); get_tree().quit(); return
	while m.race.clock < 12: await get_tree().process_frame
	var r: Race = m.race; var q := {}
	q["race physics"] = [r._physics_process]; q["traffic physics"] = [r.traffic._physics_process]; q["items physics"] = [r.items._physics_process]; q["cars physics"] = r.racers.map(func(x): return x.car._physics_process); q["brains physics"] = r.racers.map(func(x): return x.brain._physics_process)
	q["race process"] = [r._process]; q["items process"] = [r.items._process]; q["people"] = []; q["npc process"] = r.traffic.cars.filter(func(n): return n.live).map(func(n): return n._process); q["voices"] = r.voices.values().map(func(v): return v._process); q["hud"] = [r.huds.values()[0]._process]; q["camera"] = [r.cams.values()[0]._process]
	for x in r.racers:
		for p in [x.car.pilot, x.car.mate]:
			if p: q.people.append(p._process)
	for w in m.world.find_children("*", "", true, false):
		if w.has_method("_process") and w.get_script(): q["world " + w.name.left(18)] = [w._process]
		if w.has_method("_physics_process") and w.get_script(): q["world ph " + w.name.left(18)] = [w._physics_process]
	for w in r.get_children():
		if w is Rear: q["mirror"] = [w._process]
		if w is Steady: q["steady"] = [w._process]
	for k in q:
		await get_tree().physics_frame; var sum := 0
		for i in 20:
			await get_tree().process_frame; var t := Time.get_ticks_usec()
			for f: Callable in q[k]: f.call(1.0 / 60)
			sum += Time.get_ticks_usec() - t
		print("COST %-22s %6d us  (%d)" % [k, sum / 20, q[k].size()])
	get_tree().quit()
func hitch(m: Node) -> void:   # what was going on in every slow frame
	var last := Time.get_ticks_usec()
	while m.race.clock < 1: await get_tree().process_frame
	while m.race.clock < 60 and m.race.state != "done":
		await get_tree().process_frame; var n := Time.get_ticks_usec(); var ms := (n - last) / 1000.0; last = n
		if ms > 40: print("HITCH %.0f ms at %.2f s%.0f  ph %.1f  lines %s  boxes %s fx %s shots %d slicks %d pipelines %s" % [ms, m.race.clock, m.race.racers[0].s, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, m.race.huds.values()[0].lines.map(func(l): return l[0]), m.race.racers.map(func(r): return r.item), m.race.racers.map(func(r): return r.fx.keys()), m.race.items.shots.size(), m.race.items.slicks.size(), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)])

func trace(m: Node) -> void:   # every slow frame of 40 s with what each side of the engine spent in it (one line a frame)
	var w: Node = m.world; var last := Time.get_ticks_usec()
	while m.race.clock < 3: await get_tree().process_frame
	var before_ := []; var marks := []; add_child(Mark.new(marks, "<", -100000)); add_child(Mark.new(marks, ">", 100000)); RenderingServer.frame_pre_draw.connect(func(): marks.append(["draw<", Time.get_ticks_usec()])); RenderingServer.frame_post_draw.connect(func(): marks.append(["draw>", Time.get_ticks_usec()]))
	get_tree().node_added.connect(func(x): marks.append(["+" + x.get_class() + ":" + str(x.name).left(14) + "<" + str(x.get_parent().name).left(14) + (" " + x.stream.resource_path.get_file() if "stream" in x and x.stream else "") + (" " + x.mesh.resource_path.get_file() if x is MeshInstance3D and x.mesh else ""), Time.get_ticks_usec()]))
	for q in m.race.racers: q.car.crashed.connect(func(sp, _a, o, _d): marks.append(["+HIT%.1f:%s" % [sp, o.name if o else "-"], Time.get_ticks_usec()]))
	last = Time.get_ticks_usec(); var pf := Engine.get_physics_frames(); var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT); var all := []; var end: float = m.race.clock + 40.0; var old := []; var mem := OS.get_static_memory_usage(); var live := 0
	while m.race.clock < end:
		await get_tree().process_frame; var n := Time.get_ticks_usec(); var ms := (n - last) / 1000.0; last = n; all.append(ms)
		var ph := Engine.get_physics_frames(); var nc := Performance.get_monitor(Performance.OBJECT_NODE_COUNT); var me := OS.get_static_memory_usage()
		var line := "%.2f s%.0f %5.1f ms  steps %d ph %.1f proc %.1f  nodes %+d mem %+.1fMB making %s adding %d going %d pieces %s" % [m.race.clock, m.race.racers[0].s, ms, ph - pf, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PROCESS) * 1000, nc - nodes, (me - mem) / 1e6, w.making != null, w.adding.size(), w.going.size(), w.pieces.keys()]
		pf = ph; nodes = nc; mem = me; old.append(line)
		if ms > 33:
			var o := n - int(ms * 1000); var s := ""
			for q in before_ + marks: s += " %s%.1f" % [q[0], (q[1] - o) / 1000.0]
			print("SLOW ", line.left(75), line.substr(line.find("nodes")), "\n     ", s)
		before_ = marks.filter(func(q): return q[0][0] == "+"); marks.clear()
	all.sort(); print("FRAMES %d  mean %.1f  median %.1f  p95 %.1f  p99 %.1f  worst %.1f  over33 %d" % [all.size(), all.reduce(func(x, y): return x + y) / all.size(), all[all.size() / 2], all[int(all.size() * 0.95)], all[int(all.size() * 0.99)], all[-1], all.filter(func(x): return x > 33).size()])
class Mark extends Node:   # first and last node of every tick: when scripts begin and end
	var log_: Array; var tag := ""
	func _init(l: Array, t: String, p: int) -> void: log_ = l; tag = t; process_priority = p; process_physics_priority = p; process_mode = PROCESS_MODE_ALWAYS
	func _physics_process(_d: float) -> void: log_.append(["ph" + tag, Time.get_ticks_usec()])
	func _process(_d: float) -> void: log_.append(["pr" + tag, Time.get_ticks_usec()])
