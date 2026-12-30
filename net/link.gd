class_name Link extends Node
# The way between two computers that cannot see each other. The game's own network (ENet) talks to a small socket on this
# computer; from there a thread carries its packets, straight to the friend when the routers allow it, through the room on
# our server when they do not. It starts through the server at once and moves over by itself as soon as the straight way answers.
signal room(code: String)        # host: the room is open
signal door(port: int)           # guest: let ENet connect to this port of our own computer
signal failed(why: String)       # "none" no such room, "server" cannot be reached
static func server() -> String:
	var a := OS.get_cmdline_user_args(); return a[a.find("--server") + 1] if a.has("--server") else "wss://game.october-hunters.workers.dev"
const PROBE := 0; const ACK := 1; const DATA := 2
var host := false
var game := 0                    # port of the game itself (host)
var code := ""
var th: Thread
var quit := false
var lock := Mutex.new()
var more := PackedStringArray()  # addresses found later (router)
var pub := PacketPeerUDP.new()   # faces the internet
var ws: WebSocketPeer
var mine := PackedStringArray()  # where we can be reached
var peers := {}                  # number -> {k: key, loop: socket, at: [ip, port] or empty, cand: {}, born, heard, epoch, n}
var epoch := 0
var told := false
static var only := ""            # tests: "relay" or "direct"
static var cut := false          # tests: the straight way dies
var pack := PackedByteArray()    # packets waiting to go through the server together: it counts messages, not bytes
var pack_at := 0
# A line slower than what the game sends fills up unseen (router, system, our own buffer) and everybody sees the cars seconds late.
# So the server is asked "ping" twice a second, in the same queue as the cars: when its answer comes late, a part of the packets is left out. The game's network sends again what must arrive.
static var easy := true          # tests: off = as it was before 0.6.1
var asked := 0                   # when the ping still under way was sent, 0 = none
var asked_last := 0
var best := 0                    # the quickest answer: how far the server is. 0 = it never answered, nothing is left out
var part := 1.0                  # how much of the packets goes out
var due := 0.0
const FULL := 7000               # the room server throws away a message over 8192 bytes, with everybody's packets in it
var stats := {"direct": 0, "relay": 0, "ws": 0, "left_out": 0}
static func start(owner_: Node, as_host: bool, port: int, code_ := "") -> Link:
	var l := Link.new(); l.host = as_host; l.game = port; l.code = code_; owner_.add_child(l); l.th = Thread.new(); l.th.start(l._run); return l
func _exit_tree() -> void:
	quit = true
	if th: th.wait_to_finish(); th = null
func add(where: String) -> void: lock.lock(); more.append(where); lock.unlock()
func port() -> int: return pub.get_local_port()
func way() -> String:            # for the screen: how the friends are connected
	var a := 0; var b := 0
	for p in peers.values(): a += int(p.at.size() > 0); b += int(p.at.is_empty())
	return "" if a + b == 0 else "مباشر" if b == 0 else "عن طريق السيرفر" if a == 0 else "مباشر والسيرفر"
func _run() -> void:
	pub.bind(0, "0.0.0.0"); _stun(); var last := Time.get_ticks_msec()
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254.") and mine.size() < 7: mine.append("%s:%d" % [a, pub.get_local_port()])
	_dial(); var dialled := last; var keep := last; var tick := 0
	while not quit:
		var now := Time.get_ticks_msec(); var busy := false
		if ws: busy = _socket(now)
		elif now - dialled > 3000 and host: _dial(); dialled = now   # the room was lost: open another, the friends who are in stay
		while pub.get_available_packet_count() > 0: busy = true; var b := pub.get_packet(); _from_outside(b, pub.get_packet_ip(), pub.get_packet_port(), now)
		for i in peers.keys(): busy = _from_game(i, peers[i], now) or busy
		if now - tick > 180: tick = now; _knock(now)
		if now - keep > 20000:
			keep = now
			if ws and ws.get_ready_state() == WebSocketPeer.STATE_OPEN and asked == 0: _ask(now)
		if not more.is_empty(): lock.lock(); mine.append_array(more); more.clear(); lock.unlock(); _tell_all()
		if not pack.is_empty() and (now - pack_at >= 15 or pack.size() > 2500): _send_pack(now)
		if not busy: OS.delay_usec(1000)
	if ws: ws.close(); ws.poll()
	pub.close()
func _dial() -> void:
	ws = WebSocketPeer.new(); ws.inbound_buffer_size = 1 << 19; ws.outbound_buffer_size = 1 << 19; ws.max_queued_packets = 4096; told = false; epoch += 1; asked = 0; best = 0; part = 1.0; due = 0.0
	if ws.connect_to_url(server() + ("/room/new" if host else "/room/" + code)) != OK: ws = null; _fail("server")
func _fail(why: String) -> void:
	if not told: told = true; failed.emit.call_deferred(why)
func _socket(now: int) -> bool:
	ws.poll(); var s := ws.get_ready_state(); var any := false
	if s == WebSocketPeer.STATE_OPEN: ws.set_no_delay(true)
	while ws.get_available_packet_count() > 0:
		any = true; var b := ws.get_packet()
		if ws.was_string_packet(): _word(b.get_string_from_utf8(), now)
		elif host:
			var p = peers.get(epoch * 32 + b[0]) if b.size() > 3 else null; var i := 1; stats.ws += 1
			while p and i + 2 <= b.size(): var n := b.decode_u16(i); p.loop.put_packet(b.slice(i + 2, i + 2 + n)); i += 2 + n
		elif peers.has(0): _to_game(peers[0], b); stats.ws += 1
	if s == WebSocketPeer.STATE_CLOSED:
		_fail("none" if ws.get_close_code() == 4004 else "server"); ws = null; pack.clear()
	return any
func _word(s: String, now: int) -> void:
	if s == "pong": _answer(now); return
	var j = JSON.parse_string(s)
	if not j is Dictionary: return
	match j.get("t"):
		"none": _fail("none")
		"room": told = true; code = str(j.code); room.emit.call_deferred(code)
		"in":   # the room took us in: our ENet can start, by way of the server
			told = true; var p := _peer(randi() & 0x7FFFFFFF, now); p.loop.bind(0, "127.0.0.1"); peers[0] = p; _tell(0); door.emit.call_deferred(p.loop.get_local_port())
		"guest":
			var i: int = epoch * 32 + int(j.n); var at = j.get("at")
			if not at is Dictionary: return
			if not peers.has(i): var p := _peer(int(at.get("k", 0)), now); p.loop.connect_to_host("127.0.0.1", game); peers[i] = p
			_places(peers[i], at.get("a"), now); _tell(i)
		"host": if peers.has(0) and j.get("at") is Dictionary: _places(peers[0], j.at.get("a"), now)
		"left": var i: int = epoch * 32 + int(j.n); if peers.has(i) and peers[i].at.is_empty(): peers[i].loop.close(); peers.erase(i)
func _peer(k: int, now: int) -> Dictionary: return {"k": k, "loop": PacketPeerUDP.new(), "at": [], "cand": {}, "born": now, "heard": now, "enet": 0}
func _places(p: Dictionary, a: Variant, now: int) -> void:
	p.born = now
	if not a is Array: return
	for q in a.slice(0, 10):
		var s := str(q); var c := s.rfind(":")
		if c > 0 and s.left(c).is_valid_ip_address() and s.left(c).count(".") == 3 and int(s.substr(c + 1)) in range(1, 65536): p.cand[s] = [s.left(c), int(s.substr(c + 1))]
func _tell_all() -> void: for i in peers: _tell(i)
func _tell(i: int) -> void:
	if not ws or ws.get_ready_state() != WebSocketPeer.STATE_OPEN or (host and i / 32 != epoch): return
	ws.send_text(JSON.stringify({"to": i % 32, "at": {"a": Array(mine).slice(0, 10)}} if host else {"at": {"a": Array(mine).slice(0, 10), "k": peers[i].k}}))
# "are you there" to every address the other side may have. Often for 8 seconds, then now and then, so a way that dies is noticed.
func _knock(now: int) -> void:
	if only == "relay": return
	for i in peers:
		var p: Dictionary = peers[i]
		if not p.at.is_empty():
			if now - p.heard > 2500: p.at = []; p.born = now   # the straight way went quiet: back through the server
			elif now - p.get("asked", 0) > 700: p.asked = now; _out(p, PROBE, p.at)
		elif now - p.born < 8000 or now - p.get("asked", 0) > 5000: p.asked = now; for c in p.cand.values(): _out(p, PROBE, c)
func _out(p: Dictionary, kind: int, to: Array, data := PackedByteArray()) -> void:
	if cut: return
	var b := PackedByteArray([kind, 0, 0, 0, 0]); b.encode_u32(1, p.k); b.append_array(data); pub.set_dest_address(to[0], to[1]); pub.put_packet(b)
func _from_outside(b: PackedByteArray, ip: String, prt: int, now: int) -> void:
	if b.size() < 5 or only == "relay" or cut: return
	var k := b.decode_u32(1)
	for p in peers.values():
		if p.k != k: continue
		match b[0]:
			PROBE:
				_out(p, ACK, [ip, prt])
				if p.cand.size() < 16: p.cand["%s:%d" % [ip, prt]] = [ip, prt]   # some routers show another door than the one they told us
			ACK:
				p.heard = now
				if p.at.is_empty(): p.at = [ip, prt]
			DATA: stats.direct += 1; _to_game(p, b.slice(5))
		return
func _to_game(p: Dictionary, b: PackedByteArray) -> void:
	if host: p.loop.put_packet(b)
	elif p.enet: p.loop.set_dest_address("127.0.0.1", p.enet); p.loop.put_packet(b)
func _ask(now: int) -> void: asked = now; asked_last = now; ws.send_text("ping")
func _answer(now: int) -> void:
	if asked == 0: return
	var took := maxi(1, now - asked); asked = 0; best = took if best == 0 else mini(best, took)
	if took - best > 250: part = maxf(0.15, part * 0.75)
	elif took - best < 120: part = minf(1.0, part + 0.04)
func _send_pack(now: int) -> void:
	if ws and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		if asked == 0 and now - asked_last > 500: _ask(now)
		due += part
		if easy and best > 0 and (due < 1.0 or asked > 0 and now - asked > best + 700): stats.left_out += 1; due = minf(due, 1.0)
		else: due = maxf(0.0, due - 1.0); ws.send(pack); stats.relay += 1
	pack.clear()
func _from_game(i: int, p: Dictionary, now: int) -> bool:
	var any := false
	while p.loop.get_available_packet_count() > 0:
		any = true; var b: PackedByteArray = p.loop.get_packet()
		if not host: p.enet = p.loop.get_packet_port()
		if b.is_empty(): continue
		if not p.at.is_empty(): _out(p, DATA, p.at, b)
		elif only != "direct" and ws and ws.get_ready_state() == WebSocketPeer.STATE_OPEN and (not host or i / 32 == epoch):
			if pack.size() + b.size() + 3 > FULL: _send_pack(now)
			if pack.is_empty(): pack_at = now
			var o := PackedByteArray([i % 32, 0, 0]); o.encode_u16(1, b.size()); pack.append_array(o if host else o.slice(1)); pack.append_array(b)
	return any
func _stun() -> void:            # asks how our socket looks from outside
	var ip := IP.resolve_hostname("stun.cloudflare.com", IP.TYPE_IPV4)
	if ip == "": return
	var q := PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42]); q.append_array(Crypto.new().generate_random_bytes(12)); pub.set_dest_address(ip, 3478)
	for go in 2:
		pub.put_packet(q); var t := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < 350 and not quit:
			OS.delay_msec(5)
			if pub.get_available_packet_count() == 0: continue
			var b := pub.get_packet(); var i := 20
			while i + 12 <= b.size():
				var a := b[i] << 8 | b[i + 1]; var n := b[i + 2] << 8 | b[i + 3]
				if a == 0x20: mine.append("%d.%d.%d.%d:%d" % [b[i + 8] ^ 0x21, b[i + 9] ^ 0x12, b[i + 10] ^ 0xA4, b[i + 11] ^ 0x42, (b[i + 6] << 8 | b[i + 7]) ^ 0x2112]); return
				i += 4 + n + (4 - n % 4) % 4
