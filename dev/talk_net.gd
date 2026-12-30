extends Node
# Three copies of the game on this computer talk to each other with a tone for a voice. Args: --host 3 | --join, --me A|B|C, --auto; with --code --server ws://… --by relay through the room server; --lag s loss.
# The cars are put where the check wants them; every copy prints what it heard in every part.
const Talk := preload("res://net/talk.gd")
const PARTS := [["shut", 0], ["near 50", 1], ["near 150", 1], ["all 150", 2], ["own: B all, C near, 150", 0], ["ride", 1]]
var m: Node
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var me: String = a[a.find("--me") + 1]; Talk.fake = true; var i := a.find("--lag")
	if i >= 0: Net.lag = float(a[i + 1]); Net.loss = float(a[i + 2])
	Prefs.read(); Prefs.d.name = me; Prefs.d.rivals = 0; Prefs.d.traffic = 3; Prefs.d.talk_rule = 0; Prefs.d.talk_hear = 1 if me == "B" else 0; Prefs.d.full = false; Prefs.save_off = true; Wallet.loaded = true
	if a.has("--by"): Link.only = a[a.find("--by") + 1]
	m = load("res://ui/main.tscn").instantiate(); add_child(m)
	Prefs.d.name = me; Prefs.d.talk_rule = 0; Prefs.d.talk_hear = 1 if me == "B" else 0   # an account on this computer brings its own
	if a.has("--code"):
		var fl := OS.get_cache_dir().path_join("oh_code_%d.txt" % Net.PORT)
		if me == "A": m.net.changed.connect(func(): if m.net.code.length() == 5: FileAccess.open(fl, FileAccess.WRITE).store_string(m.net.code))
		else:
			while not m.show_car: await get_tree().process_frame
			await get_tree().create_timer(4.0).timeout; m.net.join(FileAccess.get_file_as_string(fl)); m.lobby = true
	m.net.lost.connect(func(w): print(me, " LOST ", w))
	while m.net.people.size() < 3: await get_tree().process_frame
	var k: Node = m.net.talk
	if me != "B": await get_tree().create_timer(1.0).timeout; k.start(); 
	while not m.race: await get_tree().process_frame
	print(me, " LOBBY heard ", _by(k)); var r: Race = m.race
	while r.state != "go": await get_tree().process_frame
	if k.open: k.shut()
	var t0 := 2.0; var order: Array = r.racers.filter(func(q): return q.human); var own: Racer = order.filter(func(q): return q.local)[0]
	for part in PARTS.size():   # 3 seconds each, on the clock of the race, which is the same everywhere
		var far: float = [50.0, 50.0, 150.0, 150.0, 150.0, 150.0][part]
		if me == "A": Prefs.d.talk_rule = PARTS[part][1]; k.tell()
		if part == 1 and me == "A": k.start()
		if part == 5:   # C sits down beside A: from now on C is where A is. Only the seats are changed, for the check
			for p in m.net.people: if m.net.people[p].name == "C": m.net.people[p].ride = 1
		var before := {}; var s0: int = k.stats.sent
		while r.clock < t0 + 3.0:
			var n := {"A": 0, "B": 1, "C": 2}[me] as int; own.car.put(r.lane.frame(300.0 + far * n, own.off), 0.0)
			if before.is_empty() and r.clock > t0 + 1.2: before = _by(k); s0 = k.stats.sent; before["_"] = 0
			await get_tree().physics_frame
		var now := _by(k); var got := {}
		for n in now: got[n] = now[n] - before.get(n, 0)
		print("%s PART %s | sent %d heard %s gain %s names %s late %d" % [me, PARTS[part][0], k.stats.sent - s0, got, k.voices.values().map(func(v): return snappedf(v.gain, 0.01)), k.names(), k.stats.late]); t0 += 3.0
	await get_tree().create_timer(0.5).timeout; print(me, " DONE"); get_tree().quit()
func _by(k: Node) -> Dictionary:
	var d := {}
	for p in k.stats.got: d[m.net.people.get(p, {"name": "?"}).name] = k.stats.got[p]
	return d
