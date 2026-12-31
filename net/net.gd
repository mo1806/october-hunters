class_name Net extends Node
# Playing together. Every computer drives its own car; the host runs traffic and computer rivals and is the referee.
# Same Wi-Fi: rooms announce themselves by broadcast. Internet: the host opens a port on its router (UPnP) and shares a room code.
signal changed
signal launch(cfg: Dictionary, list: Array)
signal lost(why: String)
signal race_time                # host: the time to join is over, the race may begin
static var PORT := (int(OS.get_cmdline_user_args()[OS.get_cmdline_user_args().find("--port") + 1]) if OS.get_cmdline_user_args().has("--port") else 27026) if testing() else 26026    # checks use their own ports, so they can never walk into a real room on this computer
static var SHOUT := PORT + 1
static func testing() -> bool: return OS.get_cmdline_user_args().has("--dev") or "res://dev/" in " ".join(OS.get_cmdline_args())
const VERSION := 16            # 16: drag race (14) and hunt (15) in one version. 13: friends meet in one place. 12: voices. 9 was the branch physics alone, 10 was 0.6 before it came in
var on := false
var host := false
var id := 1
var ok := false                 # we said we are ready
var ride := 0                   # peer whose passenger we are
var people := {}                # peer -> {name, car, paint, ride}
var rooms := {}                 # address -> {name, n, t}
var code := ""
var code_note := ""
var race: Race
var place: Variant:              # the same one, while friends meet in it (game/meet.gd)
	get: return race
var meet := {}                  # the host chose to meet instead of racing: {"at": place, "sky": weather}. Everybody reads it from the names
var late_ones := []             # who came into the place while we were still loading it: [number, what]
var call_ := {}                 # a race was called in the place: {left, of: seconds, in: [peers]}
var duel := {}                  # two of them race on the strip of the place, game/duel.gd says what is in it
var duels := 0                  # how many there were
var racing_ := []               # who drives in it. Empty: everybody, as in a room for races
var bound := []                 # who was in the room when the race was called: only for them the start waits
var spoken := false             # our microphone was opened once in this room. Who closes it keeps it closed
static var lag := 0.0           # tests only: pretend the line is slow and drops packets
static var loss := 0.0
var ready_ := {}
var playing := false            # a race has been called and is still loading here
var udp := PacketPeerUDP.new()
var ear := PacketPeerUDP.new()
var t := 0.0
var shouts := []                # broadcast addresses of the networks this computer is on
var up: Thread
var link: Link               # the way over the internet
var upnp: UPNP
var talk := preload("res://net/talk.gd").new()   # the voices
func _ready() -> void:
	talk.name = "Talk"; add_child(talk)
	multiplayer.peer_connected.connect(_came); multiplayer.peer_disconnected.connect(_left); multiplayer.connected_to_server.connect(func(): id = multiplayer.get_unique_id(); hello.rpc_id(1, _me(), VERSION))
	multiplayer.connection_failed.connect(func(): stop(); lost.emit("مش عارف أوصل للأوضة")); multiplayer.server_disconnected.connect(func(): stop(); lost.emit("صاحب الأوضة قفل"))
func _me() -> Dictionary: var tr := Prefs.trim(Prefs.d.car); tr.plate = Prefs.d.plate; return {"name": Prefs.d.name, "car": Prefs.d.car, "paint": Prefs.d.paint, "trim": tr, "ride": ride, "look": Prefs.d.look, "ok": ok or host}.merged({"rules": rules, "meet": meet} if host else {})
func listen() -> void:
	if not ear.is_bound(): ear.bind(SHOUT)
func open() -> bool:
	stop(); var p := ENetMultiplayerPeer.new()
	if p.create_server(PORT, 11) != OK: lost.emit("البورت مشغول"); return false
	multiplayer.multiplayer_peer = p; on = true; host = true; id = 1; ride = 0; people = {1: _me()}; udp.set_broadcast_enabled(true); shouts = []
	for i in IP.get_local_interfaces():
		for q in i.addresses:
			if q.count(".") == 3 and not q.begins_with("127.") and not q.begins_with("169.254."): shouts.append(q.substr(0, q.rfind(".")) + ".255")
	code = ""; code_note = "بفتح كود للأونلاين..."; link = Link.start(self, true, PORT)
	link.room.connect(func(c): code = c; code_note = "ابعت الكود لأصحابك. شغال من أي مكان، من غير Tailscale"; changed.emit(); _find_router())
	link.failed.connect(func(_w): if code == "": code_note = "السيرفر مش بيرد. بجرب طريقة تانية..."; changed.emit(); _find_router())
	changed.emit(); return true
func _find_router() -> void:   # a router that opens a door gives the fastest way, and is the only way when our server is down
	if up or upnp or testing(): return
	up = Thread.new(); up.start(_router.bind(link.port() if code != "" else PORT))
func _router(PORT_: int) -> void:
	var u := UPNP.new(); var ok := u.discover(2500) == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() and u.get_gateway().is_valid_gateway(); var ip := ""
	if ok and u.add_port_mapping(PORT_, PORT_, "October Hunters", "UDP", 0) == UPNP.UPNP_RESULT_SUCCESS: ip = u.query_external_address()
	_routed.call_deferred(ip, u, PORT_)
func _routed(ip: String, u: UPNP, PORT_: int) -> void:
	if up: up.wait_to_finish(); up = null
	if not on or not host or PORT_ != (link.port() if link and code.length() == 5 else PORT):   # the room was closed meanwhile
		if ip != "": u.delete_port_mapping(PORT_, "UDP")
		if on and host and (code != "" or not link): _find_router()   # a new room was opened while this search ran
		return
	upnp = u if ip != "" else null
	if code.length() == 5:
		if ip != "" and not inside(ip) and link: link.add("%s:%d" % [ip, link.port()])
		return
	var vpn := ""   # a shared private network such as Tailscale also reaches friends anywhere
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and shared(a): vpn = a
	if vpn != "": code = encode(vpn); code_note = "كود Tailscale (لأصحابك اللي على نفس الشبكة)"
	elif ip == "" or inside(ip): code_note = "الراوتر أو شركة النت مش سامحين بأونلاين مباشر. شغّل Tailscale عندك وعند أصحابك وافتح الأوضة تاني."
	else: code = encode(ip); code_note = "كود الأونلاين"
	changed.emit()
static func shared(ip: String) -> bool: return ip.begins_with("100.") and int(ip.get_slice(".", 1)) >= 64 and int(ip.get_slice(".", 1)) < 128
static func inside(ip: String) -> bool: return shared(ip) or ip.begins_with("10.") or ip.begins_with("192.168.") or ip.begins_with("127.") or ip.begins_with("172.") and int(ip.get_slice(".", 1)) >= 16 and int(ip.get_slice(".", 1)) < 32
static func encode(ip: String) -> String:
	var p := ip.split("."); var n := 0
	if p.size() != 4: return ""
	for q in p: n = n * 256 + int(q)
	n = n ^ 0x5A3C96E1; var a := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; var s := ""
	for i in 7: s += a[n & 31]; n >>= 5
	return s
static func decode(c: String) -> String:
	c = c.strip_edges().to_upper()
	if c.count(".") == 3 or c == "LOCALHOST": return c.to_lower()
	var a := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; var n := 0
	if c.length() != 7: return ""
	for i in range(6, -1, -1):
		var k := a.find(c[i])
		if k < 0: return ""
		n = n << 5 | k
	n = n ^ 0x5A3C96E1; return "%d.%d.%d.%d" % [n >> 24 & 255, n >> 16 & 255, n >> 8 & 255, n & 255]
func join(where: String) -> bool:
	stop(); where = where.strip_edges().to_upper()
	if where.length() == 5 and not "." in where:   # a room on our server
		on = true; host = false; ride = 0; link = Link.start(self, false, 0, where); changed.emit()
		link.failed.connect(func(w): stop(); lost.emit("مفيش أوضة بالكود ده. اتأكد من صاحبك" if w == "none" else "السيرفر مش بيرد. اتأكد من النت"))
		link.door.connect(func(prt): var e := ENetMultiplayerPeer.new(); e.create_client("127.0.0.1", prt); multiplayer.multiplayer_peer = e)
		return true
	var ip := decode(where)
	if ip == "": lost.emit("الكود مش مظبوط"); return false
	var p := ENetMultiplayerPeer.new()
	if p.create_client(ip, PORT, 0, 0, 0) != OK: lost.emit("العنوان مش مظبوط"); return false
	multiplayer.multiplayer_peer = p; on = true; host = false; ride = 0; changed.emit(); return true
func stop() -> void:
	talk.reset()
	if upnp: upnp.delete_port_mapping(link.port() if link and code.length() == 5 else PORT, "UDP"); upnp = null
	if on and multiplayer.multiplayer_peer: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null; on = false; host = false; people.clear(); race = null; meet = {}; late_ones = []; call_ = {}; duel = {}; racing_ = []; spoken = false; code = ""; ride = 0; ok = false; playing = false
	if link: link.queue_free(); link = null
func _exit_tree() -> void:
	if up: up.wait_to_finish(); up = null
	stop()
func _process(d: float) -> void:
	t += d
	if not call_.is_empty(): _call_runs(d)
	if not duel.is_empty(): _duel_runs(d)
	if on and host and (race == null or race.cfg.has("meet")) and t > 1.0:
		t = 0.0; var say := JSON.stringify({"oh": VERSION, "name": Prefs.d.name, "n": people.size(), "meet": not meet.is_empty()}).to_utf8_buffer()
		for ip in shouts: udp.set_dest_address(ip, SHOUT); udp.put_packet(say)
	while ear.is_bound() and ear.get_available_packet_count() > 0:
		var b := ear.get_packet(); var ip := ear.get_packet_ip()
		if b.size() > 400: continue
		var j = JSON.parse_string(b.get_string_from_utf8())
		if j is Dictionary and j.get("oh") == VERSION: rooms[ip] = {"name": str(j.get("name", "?")).left(20), "n": int(j.get("n", 1)), "t": Time.get_ticks_msec(), "meet": bool(j.get("meet", false))}
	for k in rooms.keys():
		if Time.get_ticks_msec() - rooms[k].t > 4000: rooms.erase(k)
func _came(_p: int) -> void: pass
func _left(p: int) -> void:
	people.erase(p); ready_.erase(p); changed.emit()
	if host and not call_.is_empty() and call_["in"].has(p): _in(p, false)
	if host and not duel.is_empty() and p in [duel.by, duel.to]:
		if duel.st == "ask": _duel_say({})
		elif duel.st == "run": duel.res[p] = [0.0, 9999.0, 0.0, false]; _judge()
	if race:
		_drop(p)
		if host: _try_go()
	if host: _tell()
func _drop(p: int) -> void:   # takes the car of someone who left out of the race
	for r in race.racers:
		if not r.human or r.peer != p or r.gone: continue
		race.leave(r)
		if r.time == 0: r.human = false; r.time = 9999.0; race._check_over()
@rpc("any_peer", "reliable") func hello(me: Dictionary, v: int) -> void:
	var p := multiplayer.get_remote_sender_id()
	if not host: return
	if v == VERSION and people.has(p) and (playing or (race != null and race.state != "done")):   # one of us, whose last choice crossed the start on its way: too late for this race, but no reason to be sent away
		people[p].ok = bool(me.get("ok", false)); roster.rpc_id(p, people); return
	var open_door: bool = not meet.is_empty() and v == VERSION   # friends may come to the place at any time
	if v != VERSION or not open_door and (playing or (race != null and race.state != "done")):
		refused.rpc_id(p, "محتاجين كلكم نفس النسخة من اللعبة" if v != VERSION else "السباق بدأ. ادخل لما يخلص"); await get_tree().create_timer(0.6).timeout
		if on and multiplayer.get_peers().has(p): multiplayer.multiplayer_peer.disconnect_peer(p)
		return
	var want := int(me.get("ride", 0))
	if taken(want, p): want = 0
	people[p] = {"name": str(me.get("name", "لاعب")).left(16), "car": me.car if Garage.SPECS.has(me.get("car")) else "evo9", "paint": clampi(int(me.get("paint", 0)), 0, Garage.PAINTS.size() - 1), "trim": Garage.trim(me.get("trim")), "ride": want, "look": me.look if Person.LOOKS.has(me.get("look")) else "sport", "ok": bool(me.get("ok", false))}; _tell()
	if race and race.cfg.has("meet"): _admit(p)
@rpc("authority", "reliable") func refused(why: String) -> void: stop(); lost.emit(why)
var rules := []                 # of the host, in words: [[what, how]...]. Rides along with the names, so older versions simply do not see it
func tell_rules(now: Array) -> void:
	if not on or not host or now == rules: return
	rules = now
	if people.has(1): people[1]["rules"] = rules
	if people.size() > 1: roster.rpc(people)
func update() -> void:   # our own choice changed
	if not on: return
	if host:
		if taken(ride, 1): ride = 0
		people[1] = _me(); _tell()
	elif multiplayer.multiplayer_peer and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED: hello.rpc_id(1, _me(), VERSION)
func taken(q: int, by: int) -> bool: return q != 0 and people.keys().any(func(p): return p != by and people[p].ride == q)   # one passenger in a car
func _tell() -> void:
	for p in people:   # nobody can ride with a passenger or with someone who left
		var q: int = people[p].ride
		if q and (not people.has(q) or people[q].ride != 0 or q == p): people[p].ride = 0
	roster.rpc(people); changed.emit()
@rpc("authority", "reliable") func roster(a: Dictionary) -> void:
	people = a; ride = a.get(id, {"ride": 0}).ride; changed.emit()
# ---------- meeting in one place ----------
func call_meet(now: Dictionary) -> void:   # host: where and when
	if not on or not host or now == meet: return
	meet = now
	if people.has(1): people[1]["meet"] = meet
	if people.size() > 1: roster.rpc(people)
func entry(p: int, list: Array) -> Dictionary:
	var q: Dictionary = people[p]; var nm: String = q.name; var tw := 2
	while list.any(func(x): return x.name == nm and not x.get("gone", false)): nm = "%s %d" % [q.name, tw]; tw += 1
	return {"name": nm, "car": q.car, "paint": q.paint, "trim": q.get("trim", {}), "human": true, "peer": p, "mate": false, "look": q.look}
func gather(cfg: Dictionary) -> void:   # host only: everybody goes there, each in their own car
	var list := []
	for p in people: list.append(entry(p, list))
	meet = {"at": cfg.meet, "sky": cfg.sky}; people[1]["meet"] = meet; roster.rpc(people); call_ = {}; duel = {}; racing_ = []
	ready_.clear(); late_ones = []; playing = true; go_race.rpc(cfg, list); go_race(cfg, list)
func _admit(p: int) -> void:   # host: one more, while the others are already there
	if race.racers.any(func(r): return r.peer == p and not r.gone): return
	var list: Array = place.guests(); var i := list.size(); var q := entry(p, list)
	for k in list.size(): if list[k].get("gone", false): i = k; break
	if i == list.size(): list.append(q)
	else: list[i] = q
	for o in people: if o != 1 and o != p: joined.rpc_id(o, i, q)
	place.admit(i, q); go_race.rpc_id(p, race.cfg, list)
	if not duel.is_empty(): duel_told.rpc_id(p, duel)
@rpc("authority", "reliable") func joined(i: int, q: Dictionary) -> void:
	if race and race.cfg.has("meet"): place.admit(i, q)
	else: late_ones.append([i, q])
func foot(i: int, a: Array) -> void: on_foot.rpc(i, a)
@rpc("any_peer", "unreliable_ordered", "call_remote", 5) func on_foot(i: int, a: Array) -> void:   # 4 is the voices'
	var r := _who(i)
	if randf() >= loss and _owns(r) and race.cfg.has("meet"): place.walks(r, a)
func meet_to(at: int, sky: int) -> void:
	if not duel.is_empty() and race and race.cfg.has("meet") and at != race.cfg.meet: _duel_say({})
	moved.rpc(at, sky); moved(at, sky)
@rpc("authority", "reliable") func moved(at: int, sky: int) -> void:
	if race and race.cfg.has("meet"): place.move(at, sky)
	else: late_ones.append([-1, {"at": at, "sky": sky}])
# somebody wants to race: a clock runs for everybody, who is in when it ends drives, the others look on, and all come back here
const CALL := 20.0
func race_key() -> void:
	if not race or not race.cfg.has("meet"): return
	if host: _race_key(1)
	else: race_asked.rpc_id(1)
@rpc("any_peer", "reliable") func race_asked() -> void: _race_key(multiplayer.get_remote_sender_id())
func _race_key(p: int) -> void:   # host
	if not host or not people.has(p) or not race or not race.cfg.has("meet") or not duel.is_empty(): return
	if call_.is_empty(): call_ = {"left": CALL, "of": CALL, "in": [p]}; race_called.rpc(call_, people[p].name); place.called(people[p].name)
	else: _in(p, not call_["in"].has(p))
func _in(p: int, yes: bool) -> void:   # host
	if yes: call_["in"].append(p)
	else: call_["in"].erase(p)
	if call_["in"].is_empty(): call_ = {}   # nobody wants to any more
	race_called.rpc(call_, "")
@rpc("authority", "reliable") func race_called(c: Dictionary, by: String) -> void:
	call_ = c
	if by != "" and race and race.cfg.has("meet"): place.called(by)
func _call_runs(d: float) -> void:
	var was := ceili(call_.left); call_.left -= d
	if race and race.cfg.has("meet") and ceili(call_.left) != was and was <= 6 and call_.left > 0.0: race.snd("beep")
	if host and call_.left <= 0.0: racing_ = call_["in"].duplicate(); call_ = {}; race_called.rpc({}, ""); race_time.emit()
# two of them race right here: one asks, the other says yes, both tell their time, the host says who won
func duel_ask(to: int, m: float) -> void:
	if host: _duel_ask(1, to, m)
	else: duel_wanted.rpc_id(1, to, m)
@rpc("any_peer", "reliable") func duel_wanted(to: int, m: float) -> void: _duel_ask(multiplayer.get_remote_sender_id(), to, m)
func _duel_ask(p: int, to: int, m: float) -> void:   # host
	if not host or p == to or not people.has(p) or not people.has(to) or not race or not race.cfg.has("meet") or not call_.is_empty() or not duel.is_empty() or not m in [402.0, 201.0]: return
	if [p, to].any(func(x): return not race.racers.any(func(r): return r.peer == x and not r.gone)): return   # still loading
	var names := {}; for r in race.racers: if not r.gone and r.peer in [p, to]: names[r.peer] = r.name
	duels += 1; _duel_say({"n": duels, "st": "ask", "by": p, "to": to, "names": names, "len": m, "left": 15.0, "t": 0.0, "go": 4.0 + randf() * 1.3, "res": {}, "win": 0})
func duel_answer(yes: bool) -> void:
	if host: _duel_answer(1, yes)
	else: duel_said.rpc_id(1, yes)
@rpc("any_peer", "reliable") func duel_said(yes: bool) -> void: _duel_answer(multiplayer.get_remote_sender_id(), yes)
func _duel_answer(p: int, yes: bool) -> void:   # host
	if not host or duel.get("st", "") != "ask": return
	if yes and p == duel.to: _duel_say(duel.merged({"st": "run", "t": 0.0}, true))
	elif not yes and p in [duel.to, duel.by]: _duel_say({})
func duel_done(a: Array) -> void:
	if host: _duel_done(1, a)
	else: duel_timed.rpc_id(1, a)
@rpc("any_peer", "reliable") func duel_timed(a: Array) -> void: _duel_done(multiplayer.get_remote_sender_id(), a)
func _duel_done(p: int, a: Array) -> void:   # host
	if not host or duel.get("st", "") != "run" or not p in [duel.by, duel.to] or duel.res.has(p) or a.size() != 4 or not (a[0] is float and a[1] is float and a[2] is float and a[3] is bool) or not (is_finite(a[0]) and is_finite(a[1]) and is_finite(a[2])): return
	duel.res[p] = a; _judge()
func _judge() -> void:   # host
	if not (duel.res.has(duel.by) and duel.res.has(duel.to)): _duel_say(duel); return
	var a: Array = duel.res[duel.by]; var b: Array = duel.res[duel.to]; var w := 0
	if a[3] and b[3]: w = duel.by if a[0] > b[0] else duel.to   # both too early: the first of them has lost
	elif a[3] != b[3]: w = duel.to if a[3] else duel.by
	elif minf(a[1], b[1]) < 9000.0 and a[1] != b[1]: w = duel.by if a[1] < b[1] else duel.to
	_duel_say(duel.merged({"st": "end", "t": 0.0, "win": w}, true))
func _duel_say(q: Dictionary) -> void: duel = q; duel_told.rpc(q)   # host
@rpc("authority", "reliable") func duel_told(q: Dictionary) -> void:
	var t_: float = duel.get("t", 0.0); var same: bool = q.get("st", "") == "run" and duel.get("st", "") == "run"; duel = q
	if q.is_empty(): return
	q.t = t_ if same else q.t + late(1)   # our clock runs already: it must not jump under a car on its way
func _duel_runs(d: float) -> void:
	duel.t += d
	if duel.st == "ask": duel.left -= d
	if not host: return
	match duel.st:
		"ask": if duel.left <= 0.0: _duel_say({})
		"run":
			if duel.t > duel.go + 44.0:
				for p in [duel.by, duel.to]: if not duel.res.has(p): duel.res[p] = [0.0, 9999.0, 0.0, false]
				_judge()
		"end": if duel.t > 7.0: _duel_say({})
func meet_shot() -> void: posing.rpc()
@rpc("any_peer", "reliable") func posing() -> void:   # somebody takes the group picture in three seconds
	var p := multiplayer.get_remote_sender_id()
	if race and race.cfg.has("meet") and people.has(p): place.posing(people[p].name)
func begin(cfg: Dictionary, bots: Array) -> void:   # host only
	var list := []
	for p in people:
		if people[p].ride and racing_.is_empty() or racing_.size() and not racing_.has(p): continue
		var nm: String = people[p].name; var tw := 2   # two people with one name would share their cup points
		while list.any(func(q): return q.name == nm): nm = "%s %d" % [people[p].name, tw]; tw += 1
		var one := {"name": nm, "car": people[p].car, "paint": people[p].paint, "trim": people[p].get("trim", {}), "human": true, "peer": p, "mate": false, "look": people[p].look}
		for q in people:
			if people[q].ride == p: one["mate_look"] = people[q].look
		list.append(one)
	list.append_array(bots); unique(list); if cfg.get("hunt", false): preload("res://game/hunt.gd").choose(list, false)
	ready_.clear(); playing = true; bound = people.keys()
	if not meet.is_empty(): cfg["from_meet"] = true; meet = meet.merged({"racing": true}, true); people[1]["meet"] = meet; roster.rpc(people)   # who comes now waits in the room
	go_race.rpc(cfg, list); go_race(cfg, list)
@rpc("authority", "reliable") func go_race(cfg: Dictionary, list: Array) -> void: launch.emit(cfg, list)
static func unique(list: Array) -> void:   # cup points go by name: a computer rival gives way to a player with the same one
	var had := {}
	for human in [true, false]:
		for q in list:
			if q.human != human: continue
			var n: String = q.name; var i := 2
			while had.has(n): n = "%s %d" % [q.name, i]; i += 1
			q.name = n; had[n] = true
func loaded(r: Race) -> void:
	race = r; playing = false
	if race.cfg.has("meet"):   # nobody waits for anybody
		for q in late_ones:
			if q[0] < 0: place.move(q[1].at, q[1].sky)
			else: place.admit(q[0], q[1])
		late_ones = []
		if host: for p in people.keys(): _admit(p)
		if get("talk") and not spoken and (not testing() or get("talk").fake): spoken = true; if not get("talk").open: get("talk").start()   # friends who meet want to talk
	for q in race.racers: if q.human and not people.has(q.peer): _drop(q.peer)   # gone while the road was loading
	if race.cfg.has("meet"): return
	if host: ready_[1] = true; _try_go()
	else: im_ready.rpc_id(1)
@rpc("any_peer", "reliable") func im_ready() -> void: ready_[multiplayer.get_remote_sender_id()] = true; _try_go()
func _try_go() -> void:
	if race and not race.cfg.has("meet") and race.state == "wait" and bound.all(func(p): return ready_.has(p) or not people.has(p)): count.rpc(); count()
@rpc("authority", "reliable") func count() -> void:
	if race: race.start()
@rpc("authority", "reliable") func back() -> void:
	race = null; playing = false; call_ = {}; duel = {}; racing_ = []
	if host and meet.get("racing", false): call_meet({"at": meet.at, "sky": meet.sky})
	launch.emit({}, [])
# ---------- voices ----------
@rpc("any_peer", "reliable") func talk_state(open_: bool, hear: int, rule: int) -> void: talk.state(multiplayer.get_remote_sender_id(), open_, hear, rule)
@rpc("any_peer", "unreliable_ordered", "call_remote", 4) func spoke(b: PackedByteArray) -> void:
	var from := multiplayer.get_remote_sender_id()
	if randf() < loss: return
	if lag > 0: await get_tree().create_timer(lag).timeout
	talk.got(from, b)
# ---------- during the race ----------
func late(from: int) -> float:   # how old a message from this computer is when it arrives
	var p := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if not p: return 0.05
	var q := p.get_peer(from if host else 1); return clampf(lag + 0.02 + (q.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME) * 0.0005 * (1.0 if host or from == 1 else 2.0) if q else 0.0), 0.02, 0.3)
func send(r: Race, n: int) -> void:
	var a := []
	for i in r.racers.size():
		var q := r.racers[i]
		if q.local: a.append([i, q.car.pack(), q.score, q.pack_bag()])
	if a.size(): cars.rpc(a)
	if host and not r.cfg.has("meet"):
		for p in multiplayer.get_peers():   # to each one the cars around the car they sit in
			if not people.has(p) or not bound.has(p): continue
			var eye := _eye(r, p); var of := r.traffic.parts(eye)
			if of == 2 and n % 2 != 0: continue
			var part := n % of if of > 2 else n / 2 % 2
			for packet in Traffic.packets(r.traffic.pack(part, eye)):
				crowd.rpc_id(p, packet)
func _eye(r: Race, p: int) -> Car:   # null = everything: one player only, or somebody whose driver left and who watches another
	if r.traffic.each == 0: return null
	var at: int = people[p].ride if people[p].ride else p
	for q in r.racers: if q.human and not q.gone and q.peer == at: return q.car
	return null
func _who(i: int) -> Racer: return race.racers[i] if race and i >= 0 and i < race.racers.size() else null
func _owns(r: Racer) -> bool: var p := multiplayer.get_remote_sender_id(); return r != null and (r.peer == p if r.human else p == 1)
@rpc("any_peer", "unreliable_ordered", "call_remote", 1) func cars(a: Array) -> void:
	var from := multiplayer.get_remote_sender_id()
	if randf() < loss: return
	if lag > 0: await get_tree().create_timer(lag).timeout
	for q in a:
		var r := _who(q[0])
		if r and not r.local and (r.peer == from if r.human else from == 1): r.car.unpack(q[1], late(from)); r.score = q[2]; r.load_bag(q[3])
@rpc("authority", "unreliable_ordered", "call_remote", 2) func crowd(b: PackedByteArray) -> void:
	if randf() < loss: return
	if lag > 0: await get_tree().create_timer(lag).timeout
	if race and not host: race.traffic.unpack(b, late(1))
@rpc("any_peer", "reliable") func bumped(i: int, dv: Vector3, at: Vector3) -> void:
	if host and race and i < race.traffic.cars.size(): race.traffic.cars[i].knock(dv.limit_length(22), at)
func bump(i: int, dv: Vector3, at: Vector3) -> void: bumped.rpc_id(1, i, dv, at)
func throw(i: int, k: String, from: Vector3, v: Vector3) -> void: thrown.rpc(i, k, from, v)
@rpc("any_peer", "reliable") func thrown(i: int, k: String, from: Vector3, v: Vector3) -> void:
	var r := _who(i)
	if _owns(r) and Items.ALL.has(k): race.items.launch(r, k, from, v)
func item(i: int, a: Array) -> void: got.rpc(i, a)
@rpc("any_peer", "reliable") func got(i: int, a: Array) -> void:
	var r := _who(i)
	if _owns(r): r.load_bag(a)
func ask_throw(i: int, dir: float, aim: Vector3) -> void:   # a passenger throws from somebody else's car
	var r := _who(i)
	if r and r.item != "" and r.wait <= 0: r.wait = 0.4; asked.rpc_id(r.peer, i, dir, aim)
@rpc("any_peer", "reliable") func asked(i: int, dir: float, aim: Vector3) -> void:
	var r := _who(i); var p := multiplayer.get_remote_sender_id()
	if r and r.local and people.get(p, {"ride": 0}).ride == r.peer: race.items.throw(r, dir, aim.limit_length(1.0)); race.net_item(r)
func _beside(r: Racer, p: int) -> bool: return r != null and r.human and people.has(p) and people[p].ride == r.peer
func ask_next(i: int, way: int) -> void:   # a passenger wants another tool in the hand
	var r := _who(i)
	if r: asked_next.rpc_id(r.peer, i, way)
@rpc("any_peer", "reliable") func asked_next(i: int, way: int) -> void:
	var r := _who(i)
	if r and r.local and _beside(r, multiplayer.get_remote_sender_id()): race.next_tool(r, way)
func pose(i: int, out: bool, look: Vector2) -> void: posed.rpc(i, out, look)   # what a passenger does, ten times a second
@rpc("any_peer", "unreliable_ordered", "call_remote", 3) func posed(i: int, out: bool, look: Vector2) -> void:
	var r := _who(i)
	if _beside(r, multiplayer.get_remote_sender_id()) and look.is_finite(): r.lean = out; r.gaze = look; r.gaze_t = 1.0
func swap_ask(i: int) -> bool:   # the driver asks the first passenger, a passenger asks the driver
	var r := _who(i); var to := 0
	if r.peer != id: to = r.peer
	else:
		for p in people:
			if people[p].ride == id: to = p; break
	if to: swap_asked.rpc_id(to, i)
	return to != 0
@rpc("any_peer", "reliable") func swap_asked(i: int) -> void:
	var r := _who(i); var p := multiplayer.get_remote_sender_id()
	if r and people.has(p) and (r.peer == p and ride == p or r.peer == id and people[p].ride == id): asker = p; race.offered(r)
var asker := 0
func swap_yes(i: int) -> void:
	var r := _who(i)
	if not r or not people.has(asker): return
	if r.peer == id: _give(r, i, asker)
	else: swap_agreed.rpc_id(r.peer, i)
@rpc("any_peer", "reliable") func swap_agreed(i: int) -> void:   # only the one who drives may hand over the wheel
	var r := _who(i); var p := multiplayer.get_remote_sender_id()
	if r and r.peer == id and people.has(p) and people[p].ride == id: _give(r, i, p)
func _give(r: Racer, i: int, to: int) -> void: var st := race.hand_over(r); swapped.rpc(i, to, st); _swap(i, id, to, st)   # nitro, shield, fines and all go with the wheel
@rpc("any_peer", "reliable") func swapped(i: int, now: int, st: Dictionary) -> void:
	var r := _who(i); var p := multiplayer.get_remote_sender_id()
	if r and r.human and r.peer == p and people.has(now) and people[now].ride == p: _swap(i, p, now, st)
func _swap(i: int, old: int, now: int, st: Dictionary) -> void:
	for p in people:
		if people[p].ride == old: people[p].ride = now
	people[now].ride = 0; people[old].ride = now; ride = people[id].ride; race.seats(_who(i), now, st)
func box(i: int) -> void: boxed.rpc(i)
@rpc("any_peer", "reliable") func boxed(i: int) -> void:
	if race and i >= 0 and i < race.items.boxes.size(): race.items.collected(i)
func stain(i: int, k: String, way: float) -> void: stained.rpc(i, k, way)
@rpc("any_peer", "reliable") func stained(i: int, k: String, way: float) -> void:
	var r := _who(i)
	if _owns(r) and k == "horn": race.honk(r); return
	if _owns(r) and k.begins_with("dent "): race.dented(r, k.substr(5).split_floats(" ", false)); return   # travels as a stain: older versions just pass over it
	if not _owns(r) or not Items.EFFECT.has(k): return
	if k == "shield":
		r.car.shell(way, way == 0.0); r.fx.erase("shield")
		if way > 0: r.fx["shield"] = 999.0
	elif not k in Items.BLINDS: Trip.hit(r.car, k, way); race.tripped(r, k, way)
	elif race.huds.has(r): race.huds[r].stain(k)
func scored(by: int, who: int) -> void:
	var r := _who(by)
	if r: hit.rpc_id(r.peer, by, who)
@rpc("any_peer", "reliable") func hit(by: int, who: int) -> void:
	var a := _who(by); var b := _who(who)
	if a and b and a.local: a.score += 250; a.car.nitro = minf(1, a.car.nitro + 0.15); race.say(a, "إصابة! " + b.name, Color(0.5, 1, 0.5))
func finished(i: int, time: float) -> void: done.rpc(i, time)   # caught by the police
@rpc("any_peer", "reliable") func done(i: int, time: float) -> void:
	var r := _who(i)
	if _owns(r) and time >= 9000.0: r.time = time; race._order(); race._check_over()
func cross(i: int) -> void: crossed.rpc_id(1, i)
@rpc("any_peer", "reliable") func crossed(i: int) -> void:   # to the host: this car is over the line
	var r := _who(i)
	if host and _owns(r) and r.human and r.time == 0 and not r.cop and race.state == "go": race.arrived(r, race.clock - late(multiplayer.get_remote_sender_id()))
func tag(i: int, by: int, time: float) -> void: tagged.rpc(i, by, time)
@rpc("authority", "reliable") func tagged(i: int, by: int, time: float) -> void:   # the hunt: only the host says who is caught
	if race and race.hunt: race.hunt.tag(i, by, time)
func placed(i: int, time: float) -> void: given.rpc(i, time)
@rpc("authority", "reliable") func given(i: int, time: float) -> void:
	var r := _who(i)
	if r: race._placed(r, time)
