extends Node
# Talking to each other in an online room. Everybody opens and closes their own microphone; nobody else can.
# Who hears whom: the host says "near", "all" or "each as they like" (rule), and then everyone's own choice (hear) counts.
# The voice is 16 kHz, one channel, 4 bits a sample (IMA ADPCM): 324 bytes 25 times a second, and nothing while nobody speaks.
# No class_name: a small update cannot teach the game new class names.
signal said(words: String)       # a short answer for the screen
const RATE := 16000
const FRAME := 640               # samples in one packet: 40 ms
const BYTES := 4 + FRAME / 2     # number, step, first value, samples
const FULL := 15.0               # metres with the whole voice
const FAR := 100.0               # and here it is gone
const MOST := 4                  # voices at once
const EACH := 0; const NEAR := 1; const ALL := 2   # the host's rule
const RULES := ["كل واحد لنفسه", "القريبين 100 متر", "الكل يسمع الكل"]
const HEAR := ["القريبين 100 متر", "الكل"]
var net: Net
var open := false                # our microphone
var asking := false              # the phone is asking its owner whether we may
var rule := EACH                 # of the host
var them := {}                   # peer -> {open, hear}
var voices := {}                 # peer -> {node, play, wait: [frames], ready, last, gain, in: packets this second}
var mouth := 0.0                 # seconds our own voice is still going out: for the sign on the screen
var seq := 0
var held := {}
var quiet := 0.0                 # how far the other sounds are turned down, 0..1
static var fake := false         # tests: a tone instead of a microphone
var fake_t := 0.0
var fake_n := 0
var stats := {"sent": 0, "got": {}, "late": 0}
# ---------- the packets ----------
const STEPS := [7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767]
const TURN := [-1, -1, -1, -1, 2, 4, 6, 8]
static var add := PackedInt32Array()     # step * 16 + code -> how far the value moves
static var next := PackedInt32Array()    # and the step after it
static func tables() -> void:
	if add.size(): return
	var a := PackedInt32Array(); var n := PackedInt32Array()
	for i in 89:
		for c in 16:
			var s: int = STEPS[i]; var v := (s >> 3) + (s if c & 4 else 0) + (s >> 1 if c & 2 else 0) + (s >> 2 if c & 1 else 0)
			a.append(-v if c & 8 else v); n.append(clampi(i + TURN[c & 7], 0, 88))
	next = n; add = a
static func squeeze(x: PackedFloat32Array, number: int, st: Dictionary) -> PackedByteArray:   # FRAME samples -> one packet. st keeps the step from packet to packet
	var b := PackedByteArray(); b.resize(BYTES); var p := clampi(int(x[0] * 32767.0), -32768, 32767); var i: int = st.get("i", 0)
	b[0] = number & 255; b[1] = i; b.encode_s16(2, p); var ad := add; var nx := next; var o := 4
	for q in range(0, FRAME, 2):
		var out := 0
		for h in 2:
			var d := int(x[q + h] * 32767.0) - p; var c := mini(7, absi(d) * 4 / int(STEPS[i])); if d < 0: c |= 8
			var k := i << 4 | c; p = clampi(p + ad[k], -32768, 32767); i = nx[k]; out |= c << (h * 4)
		b[o] = out; o += 1
	st["i"] = i; return b
static func spread(b: PackedByteArray) -> PackedVector2Array:   # one packet -> sound; empty when it is no packet of ours
	var r := PackedVector2Array()
	if b.size() != BYTES or b[1] > 88: return r
	r.resize(FRAME); var i := int(b[1]); var p := b.decode_s16(2); var ad := add; var nx := next; var o := 0
	for q in range(4, BYTES):
		var v := b[q]; var k := i << 4 | v & 15; p = clampi(p + ad[k], -32768, 32767); i = nx[k]; var f := p / 32768.0; r[o] = Vector2(f, f)
		k = i << 4 | v >> 4; p = clampi(p + ad[k], -32768, 32767); i = nx[k]; f = p / 32768.0; r[o + 1] = Vector2(f, f); o += 2
	return r
# ---------- the worker: everything that walks through samples happens here, never in a picture ----------
var th := Thread.new()
var sem := Semaphore.new()
var lock := Mutex.new()
var jobs := []
var done := []
var quit := false
func _job(j: Array) -> void: lock.lock(); jobs.append(j); lock.unlock(); sem.post()
func _work() -> void:
	var ear := Ear.new()
	while true:
		sem.wait()
		if quit: return
		lock.lock(); var j: Array = jobs.pop_front() if jobs.size() else []; lock.unlock()
		if j.is_empty(): continue
		var r := []
		match j[0]:
			"new": ear = Ear.new(); continue
			"mic": for x in ear.hear(j[1], j[2]): r.append(["out", x])
			"in": var s := spread(j[2]); if s.size(): r.append(["play", j[1], s, int(j[2][0])])
		if r.size(): lock.lock(); done.append_array(r); lock.unlock()
class Ear:   # from the microphone to frames worth sending: 16 kHz, loud enough, and only while somebody speaks
	var at := 0.0; var sum := 0.0; var many := 0; var last := 0.0
	var buf := PackedFloat32Array(); var before := PackedFloat32Array()
	var floor_ := 0.004; var stay := 0; var boost := 2.0; var low := 0.0
	func hear(x: PackedVector2Array, rate: float) -> Array:
		var out := []; var step := RATE / rate
		for v in x:
			var s := (v.x + v.y) * 0.5; low += (s - low) * 0.02; s -= low   # the hum of a cheap microphone stays out
			at += step
			if step <= 1.0:   # the middle of all samples that fall into one of ours
				sum += s; many += 1
				if at >= 1.0: at -= 1.0; buf.append(sum / many); sum = 0.0; many = 0
			else:   # a headset that gives less than we send: a straight line between two of its samples
				var n := 0; var all := int(at)
				while at >= 1.0: at -= 1.0; n += 1; buf.append(lerpf(last, s, float(n) / all))
				last = s
		while buf.size() >= FRAME:
			var f := buf.slice(0, FRAME); buf = buf.slice(FRAME); var e := 0.0; var top := 0.0
			for s in f: e += s * s; top = maxf(top, absf(s))
			e = sqrt(e / FRAME); floor_ = lerpf(floor_, e, 0.3 if e < floor_ else 0.01 if stay <= 0 else 0.002); floor_ = clampf(floor_, 0.0005, 0.05)
			var loud := e > maxf(0.004, floor_ * 2.5)
			if loud:
				if stay <= 0 and before.size(): out.append(_lift(before))   # the first letter is often under the limit
				stay = 12; boost = lerpf(boost, clampf(0.35 / maxf(top, 0.01), 0.7, 8.0), 0.35 if boost * top > 0.9 else 0.06)
			else: stay -= 1
			before = f
			if stay > 0: out.append(_lift(f))
		return out
	func _lift(f: PackedFloat32Array) -> PackedFloat32Array:
		var g := f.duplicate()
		for i in FRAME: g[i] = clampf(f[i] * boost, -0.97, 0.97)
		return g
# ---------- life ----------
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; net = get_parent(); tables(); th.start(_work)
	if AudioServer.get_bus_index("Talk") < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, "Talk")
	net.changed.connect(_people)
	get_tree().on_request_permissions_result.connect(_allowed)
func _exit_tree() -> void:
	_mic(false); _aside(0.0); quit = true; sem.post(); th.wait_to_finish()
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED and open: shut()   # nobody is listened to behind their back
func reset() -> void:   # out of the room
	if open: open = false; _mic(false)
	asking = false; rule = EACH; mouth = 0.0
	for p in voices.keys(): _mute(p)
	them.clear()
func _people() -> void:   # who is new hears how we stand; who left is forgotten
	if not net.on: return
	if net.host: rule = clampi(Prefs.d.talk_rule, 0, 2)
	for p in net.people:
		if p != net.id and not them.has(p) and _there(p): them[p] = {"open": false, "hear": 0}; net.talk_state.rpc_id(p, open, int(Prefs.d.talk_hear), rule)
	for p in them.keys():
		if not net.people.has(p): them.erase(p); _mute(p)
func _there(p: int) -> bool: return net.multiplayer.multiplayer_peer != null and net.multiplayer.get_peers().has(p)
func tell() -> void:   # our own state, or the host's rule, is another one now
	if not net.on: return
	if net.host: rule = clampi(Prefs.d.talk_rule, 0, 2)
	for p in them: if _there(p): net.talk_state.rpc_id(p, open, int(Prefs.d.talk_hear), rule)
func state(p: int, is_open: bool, hear: int, r: int) -> void:   # somebody told us theirs
	if not net.people.has(p) and p != 1: return
	var new := not them.has(p); them[p] = {"open": is_open, "hear": clampi(hear, 0, 1)}
	if new and _there(p): net.talk_state.rpc_id(p, open, int(Prefs.d.talk_hear), rule)
	if p == 1 and not net.host and rule != clampi(r, 0, 2):
		rule = clampi(r, 0, 2)
		if net.race: said.emit("الصوت: " + (RULES[rule] if rule else "كل واحد يختار لنفسه"))
# ---------- our microphone ----------
func toggle() -> void:
	if open or asking: shut()
	else: start()
func start() -> void:
	if not net.on: return
	_job(["new"]); var e := _mic(true)
	if e == ERR_UNAUTHORIZED and OS.get_name() == "Android": asking = true; return   # the answer comes to _allowed
	if e != OK: said.emit("المايك محتاج النسخة الكاملة الجديدة" if OS.get_name() in ["iOS", "macOS"] else "مفيش مايك شغال على الجهاز ده"); return
	open = true; said.emit("المايك مفتوح"); tell()
func shut() -> void: open = false; asking = false; _mic(false); said.emit("المايك مقفول"); tell()
func _mic(on: bool) -> int:
	if fake: return OK
	if not on: return AudioServer.set_input_device_active(false)
	ProjectSettings.set_setting("audio/driver/enable_input", true)   # here and not in the project: a small update cannot change that file, and only who talks needs it
	var want: String = Prefs.d.mic if Prefs.d.mic in AudioServer.get_input_device_list() else "Default"; var mac := OS.get_name() == "macOS"
	if not OS.has_feature("mobile") and not mac and AudioServer.input_device != want: AudioServer.input_device = want
	var e := AudioServer.set_input_device_active(true)
	if mac and e == OK and AudioServer.input_device != want: AudioServer.input_device = want   # a Mac's microphone can only be chosen once it is there
	return e
func _allowed(what: String, yes: bool) -> void:   # Android starts to listen by itself as soon as the owner says yes
	if not what.ends_with("RECORD_AUDIO"): return
	if not asking: _mic(open); return
	asking = false
	if yes and _mic(true) == OK: open = true; said.emit("المايك مفتوح"); tell()
	else: said.emit("المايك محتاج إذن من الموبايل. لو ما سألكش، نزّل النسخة الكاملة الجديدة")
func device(n: String) -> void:   # another microphone was chosen
	Prefs.d.mic = n
	if open: _mic(false); if _mic(true) != OK: shut()
# ---------- who hears whom ----------
func mode() -> int: return ALL if (rule == ALL or rule == EACH and Prefs.d.talk_hear == 1) else NEAR
func swap() -> void:
	if rule != EACH: said.emit("صاحب الأوضة مثبّت الصوت: " + RULES[rule]); return
	Prefs.d.talk_hear = 1 - int(Prefs.d.talk_hear); Prefs.save(); said.emit("بتسمع: " + HEAR[Prefs.d.talk_hear]); tell()
func _seat(p: int) -> Racer:   # the car somebody sits in
	var at: int = net.people[p].ride if net.people.has(p) and net.people[p].ride else p
	for r in net.race.racers: if r.human and not r.gone and r.peer == at: return r
	return null
func gap(a: int, b: int) -> float:   # metres between two people; 0 where distance does not count
	if not is_instance_valid(net.race) or net.race.state != "go" or net.race.cfg.has("meet"): return 0.0   # where friends meet everybody hears everybody
	var x := _seat(a); var y := _seat(b)
	if x == null or y == null or x == y or x.time > 0 or y.time > 0: return 0.0
	if net.race.hunt and x.cop and y.cop: return 0.0   # the hunters have a radio
	return x.car.global_position.distance_to(y.car.global_position)
static func share(m: float) -> float: return pow(clampf((FAR - m) / (FAR - FULL), 0.0, 1.0), 1.5)   # of the voice at this distance
func loud(p: int) -> float: return 1.0 if mode() == ALL else share(gap(p, net.id))
func wants(p: int) -> bool:   # would they hear us at all?
	var all: bool = rule == ALL or rule == EACH and them[p].hear == 1
	return all or gap(net.id, p) < FAR + 10.0
func speaking(p: int) -> bool: return mouth > 0.0 if p == net.id else voices.has(p) and voices[p].last < 0.3 and voices[p].gain > 0.02
func names() -> Array: return net.people.keys().filter(func(p): return p != net.id and speaking(p)).map(func(p): return net.people[p].name)
# ---------- what comes in ----------
func got(p: int, b: PackedByteArray) -> void:
	if b.size() != BYTES or not net.people.has(p) or loud(p) <= 0.0: return
	if not voices.has(p):
		if voices.size() >= MOST:   # the quietest gives way to somebody nearer
			var least: int = voices.keys().reduce(func(x, y): return x if loud(x) <= loud(y) else y)
			if loud(least) >= loud(p) and voices[least].last < 0.5: return
			_mute(least)
		var a := AudioStreamPlayer.new(); var g := AudioStreamGenerator.new(); g.mix_rate = RATE; g.buffer_length = 0.5; a.stream = g; a.bus = "Talk"; a.volume_db = -60.0; add_child(a); a.play()
		voices[p] = {"node": a, "play": a.get_stream_playback(), "wait": [], "ready": false, "old": 0.0, "last": 0.0, "gain": 0.0, "n": -1, "in": 0.0, "room": a.get_stream_playback().get_frames_available(), "tail": PackedVector2Array()}
	var v: Dictionary = voices[p]; v["in"] += 1.0
	if v["in"] > 60.0: return   # nobody speaks that fast
	stats.got[p] = stats.got.get(p, 0) + 1; _job(["in", p, b])
func _mute(p: int) -> void:
	if voices.has(p): voices[p].node.queue_free(); voices.erase(p)
func _heard(p: int, s: PackedVector2Array, n: int) -> void:
	if not voices.has(p): return
	var v: Dictionary = voices[p]; var miss := (n - int(v.n) - 1) & 255 if v.n >= 0 and v.last < 0.3 else 0; v.n = n
	if miss > 200: return   # older than what we have
	for i in mini(miss, 2):   # a lost packet: what was said last once more, dying away
		if v.tail.size() == 0: break
		var g := PackedVector2Array(); g.resize(FRAME)
		for q in FRAME: g[q] = v.tail[q] * (0.6 * (1.0 - float(q) / FRAME)) if i == 0 else Vector2.ZERO
		v.wait.append(g)
	v.wait.append(s); v.tail = s; v.last = 0.0
	while v.wait.size() > 10: v.wait.pop_front(); stats.late += 1   # a jam on the line: better a gap than a voice from the past
# ---------- every picture ----------
func _process(d: float) -> void:
	if net.on: _keys()
	if open: _listen(d)
	mouth = maxf(0.0, mouth - d); lock.lock(); var l := done; done = []; lock.unlock()
	for q in l:
		if q[0] == "play": _heard(q[1], q[2], q[3])
		elif open: _send(q[1])
	var talk := false
	for p in voices.keys():
		var v: Dictionary = voices[p]; v.last += d; v["in"] = maxf(0.0, v["in"] - d * 30.0); var to := loud(p) if net.on else 0.0
		v.gain = move_toward(v.gain, to, d * 5.0); v.node.volume_db = linear_to_db(maxf(0.0001, v.gain * Prefs.d.talk_vol * 1.6))
		if v.last > 20.0: _mute(p); continue
		talk = talk or v.last < 0.4 and v.gain > 0.05
		var free: int = v.play.get_frames_available(); v.old = v.old + d if v.wait.size() else 0.0
		if v.ready and v.wait.is_empty() and free >= v.room - 32: v.ready = false   # all said: the next word waits for a little store again
		if not v.ready and (v.wait.size() >= 3 or v.old > 0.12): v.ready = true
		while v.ready and v.wait.size() and free >= FRAME: v.play.push_buffer(v.wait.pop_front()); free -= FRAME
	_aside(move_toward(quiet, 1.0 if talk else 0.0, d * (4.0 if talk else 1.2)))
func _aside(to: float) -> void:   # engines and music step back while somebody speaks
	if to == quiet: return
	quiet = to
	for n in ["Cars", "Music"]:
		var b := AudioServer.get_bus_index(n)
		if b < 0: continue
		var e: AudioEffectAmplify = null
		for i in AudioServer.get_bus_effect_count(b): if AudioServer.get_bus_effect(b, i) is AudioEffectAmplify: e = AudioServer.get_bus_effect(b, i)
		if not e: e = AudioEffectAmplify.new(); AudioServer.add_bus_effect(b, e)
		e.volume_db = -8.0 * quiet
func _listen(d: float) -> void:
	if fake:   # a voice of 220 Hz that stops for breath
		fake_t += d; var n := int(fake_t * RATE); fake_t -= float(n) / RATE; var x := PackedVector2Array(); x.resize(n)
		for i in n: fake_n += 1; var s := sin(fake_n * TAU * 220.0 / RATE) * 0.3; x[i] = Vector2(s, s)
		_job(["mic", x, float(RATE)]); return
	var many := AudioServer.get_input_frames_available()
	if many > 0: _job(["mic", AudioServer.get_input_frames(many), AudioServer.get_input_mix_rate()])
var made := {}
func _send(x: PackedFloat32Array) -> void:
	mouth = 0.3; var to := them.keys().filter(func(p): return net.people.has(p) and _there(p) and wants(p))
	seq = (seq + 1) & 255
	if to.is_empty(): return
	var b := squeeze(x, seq, made); stats.sent += 1
	for p in to: net.spoke.rpc_id(p, b)
# ---------- keys ----------
var pressed_ := {}
static func twice(e: InputEventKey, seen: Dictionary) -> bool:   # an Arabic key that writes two letters (B is لا, Shift+G is لأ) arrives as two presses at once: the second one is not a press. Told by the picture and not by the clock: a microphone may take longer to start than any pause between them
	var now := Engine.get_process_frames(); var again: bool = int(seen.get(e.physical_keycode, -1)) == now; seen[e.physical_keycode] = now; return again
func _unhandled_key_input(e: InputEvent) -> void:   # a letter typed into a name or a code never comes here
	if not net.on or not e.pressed or e.echo or twice(e, pressed_): return
	if e.physical_keycode == KEY_B: toggle()
	elif e.physical_keycode == KEY_Y: swap()
func _keys() -> void:   # the round buttons of a phone
	for k in ["mic", "ears"]:
		var now: bool = Driver.touch.has(k)
		if now and not held.get(k, false): toggle() if k == "mic" else swap()
		held[k] = now
static func draw_mic(on: CanvasItem, o: Vector2, r: float, c: Color, cut: bool) -> void:   # the sign itself: a microphone, struck through when it is closed
	on.draw_line(o + Vector2(0, -r * 0.5), o + Vector2(0, r * 0.05), c, r * 0.5, true); on.draw_circle(o + Vector2(0, -r * 0.5), r * 0.25, c); on.draw_circle(o + Vector2(0, r * 0.05), r * 0.25, c)
	on.draw_arc(o, r * 0.46, 0.0, PI, 20, c, r * 0.11, true); on.draw_line(o + Vector2(0, r * 0.46), o + Vector2(0, r * 0.75), c, r * 0.11, true); on.draw_line(o + Vector2(-r * 0.25, r * 0.78), o + Vector2(r * 0.25, r * 0.78), c, r * 0.11, true)
	if cut: on.draw_line(o + Vector2(-r * 0.65, -r * 0.7), o + Vector2(r * 0.65, r * 0.75), Color(1, 0.3, 0.2), r * 0.15, true)
