class_name Account extends Node
# The player's account on our server: coins, cars and their looks follow the player to any computer. The game works without one
# (guest) and without the internet: what was earned meanwhile is added when the server can be reached again.
signal changed                   # something to show is different
signal swapped                   # the coins or cars themselves came from the server
const LOOK := ["trims", "parts", "plates", "plate", "car", "car2", "paint", "paint2", "look", "mate_look"]
static var me: Account
static var dir := "user://"      # tests use their own folder
static var title := ""           # name of the account, empty for a guest
static var token := ""           # empty with a name: the server wants the secret again
static var rev := 0              # which save of the server we last agreed on, and what it held
static var base := {}
static var sent := {}            # the last one we sent; it may have arrived without us hearing back
static var synced := ""
static var ids: Array = []
static var start := 0            # the first day of the welcome week, and which of its days were taken (bit 0 = the first)
static var mask := 0
static var clock := 0.0          # the server's time less our own running time: the clock of the computer does not count
static var news := ""            # something the player has to be told once
var busy := false
var first := true
var say := ""
var wait := Timer.new()
static func key(n: String) -> String: return clean(n).to_lower()
static func clean(n: String) -> String: return " ".join(n.strip_edges().split(" ", false))
static func file() -> String: return dir + ("wallet.cfg" if title == "" else "wallet_%s.cfg" % key(title).md5_text().left(12))
static func read() -> void:
	var c := ConfigFile.new(); title = ""; token = ""
	if c.load(dir + "account.cfg") == OK: title = c.get_value("a", "name", ""); token = c.get_value("a", "token", "")
static func write() -> void: var c := ConfigFile.new(); c.set_value("a", "name", title); c.set_value("a", "token", token); c.save(dir + "account.cfg")
static func quiet() -> bool: return Prefs.save_off and dir == "user://"
static func nums() -> Dictionary:
	var o := {"coins": Wallet.coins, "races": Wallet.races, "wins": Wallet.wins}
	if start > 0: o.start = start; o.mask = mask
	return o
# ---- welcome: a present for each of the first seven days of an account, Cairo time, and never again.
# The present of a day that was missed is gone; the next day has its own ----
const GIFTS := [200, 300, 400, 500, 600, 700, 1000]
static func today() -> int: return 0 if clock <= 0.0 else int(floorf((clock + Time.get_ticks_msec() / 1000.0 + 7200.0) / 86400.0))
static func begin() -> void: if start == 0 and title != "": start = today()   # an account from before the presents gets its week too
static func step() -> int: return today() - start if start > 0 and today() > 0 and token != "" and not (me and me.first) else -1   # which day of the week it is, 0..6
static func welcome() -> bool: return step() >= 0 and step() < GIFTS.size()
static func heard(head: PackedStringArray) -> void:   # "Date: Tue, 29 Dec 2026 10:00:00 GMT"
	for h in head:
		if not h.to_lower().begins_with("date:"): continue
		var d := h.substr(5).strip_edges().split(" ", false); var m := "JanFebMarAprMayJunJulAugSepOctNovDec".find(d[2]) / 3 + 1 if d.size() > 4 else 0
		if m > 0: clock = Time.get_unix_time_from_datetime_string("%s-%02d-%02dT%s" % [d[3], m, int(d[1]), d[4]]) - Time.get_ticks_msec() / 1000.0
static func gift_ready() -> bool: return welcome() and not (mask >> step() & 1)
static func gift_size() -> int: return GIFTS[step()] if welcome() else 0
static func take_gift() -> int:
	if not gift_ready(): return 0
	var n := gift_size(); mask |= 1 << step(); Wallet.gift(n); return n
static func look() -> Dictionary:
	var l := {}
	for k in LOOK: l[k] = Prefs.d[k]
	return l.duplicate(true)
static func state() -> Dictionary:
	var s := nums(); s.owned = Wallet.owned.duplicate(); s.look = look()
	if Wallet.sold.size(): s.sold = Wallet.sold.duplicate()
	return s
static func text() -> String: return JSON.stringify(state(), "", true)
static func whole(v: Variant) -> Variant:   # JSON turns every number into a fraction
	if v is float and v == floorf(v): return int(v)
	if v is Array: return v.map(whole)
	if v is Dictionary:
		var o := {}
		for k in v: o[k] = whole(v[k])
		return o
	return v
static func wear(l: Variant) -> void:   # only what this version knows, and only cars that are ours
	if l is Dictionary:
		for k in LOOK: if l.has(k) and typeof(l[k]) == typeof(Prefs.d[k]): Prefs.d[k] = l[k].duplicate(true) if l[k] is Dictionary or l[k] is Array else l[k]
	Prefs.moved()
	if l is Dictionary and l.has("trims") and not l.get("parts") is Dictionary: Wallet.adopt()   # saved by a version in which changes were free
	for k in Prefs.d.parts.keys(): if not Prefs.d.parts[k] is String: Prefs.d.parts.erase(k)
	for k in Prefs.d.trims.keys(): if not Garage.SPECS.has(k) or not Prefs.d.trims[k] is Dictionary: Prefs.d.trims.erase(k)
	for k in ["paint", "paint2"]: Prefs.d[k] = clampi(Prefs.d[k], 0, Garage.PAINTS.size() - 1)
	Prefs.sane()
static func num(s: Dictionary, k: String) -> int: var v = s.get(k, 0); return maxi(0, int(v)) if v is int or v is float else 0
func _init() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; wait.one_shot = true; add_child(wait); wait.timeout.connect(sync)
func _ready() -> void: me = self; touch(1.0)
static func touch(secs := 4.0) -> void:   # something was saved: tell the server in a moment
	if me and token != "" and not quiet() and me.wait.is_stopped() and me.is_inside_tree(): me.wait.start(secs)
func _ask(how: int, path: String, body := {}) -> Array:   # [answer code or 0, content]
	var h := HTTPRequest.new(); h.timeout = 12.0; h.use_threads = false;   # with a thread, giving up on a line that has gone silent waits for that line, and the whole game with it
	h.body_size_limit = 1 << 18; add_child(h); var head := PackedStringArray(["Content-Type: application/json"])
	if token != "": head.append("Authorization: Bearer " + token)
	if h.request(Link.server().replace("wss://", "https://").replace("ws://", "http://") + path, head, how, JSON.stringify(body) if how != HTTPClient.METHOD_GET else "") != OK: h.queue_free(); return [0, {}]
	var r: Array = await h.request_completed; h.queue_free(); heard(r[2]); var j = whole(JSON.parse_string(r[3].get_string_from_utf8())) if r[0] == OK and r[3].size() > 0 else null
	return [r[1] if r[0] == OK else 0, j if j is Dictionary else {}]
static func stretch(name_: String, secret: String) -> String:   # the secret itself never leaves this computer
	var c := Crypto.new(); var k := secret.to_utf8_buffer(); var u := c.hmac_digest(HashingContext.HASH_SHA256, k, ("october-hunters:" + key(name_)).to_utf8_buffer()); var a := u.decode_u64(0); var b := u.decode_u64(8); var d := u.decode_u64(16); var e := u.decode_u64(24)
	for i in 20000: u = c.hmac_digest(HashingContext.HASH_SHA256, k, u); a ^= u.decode_u64(0); b ^= u.decode_u64(8); d ^= u.decode_u64(16); e ^= u.decode_u64(24)
	var o := PackedByteArray(); o.resize(32); o.encode_s64(0, a); o.encode_s64(8, b); o.encode_s64(16, d); o.encode_s64(24, e); return o.hex_encode()
# makes an account out of the guest's progress, or enters one. Empty answer when it worked, else what to tell the player
func enter(fresh: bool, name_: String, secret: String) -> String:
	name_ = clean(name_)
	if name_.length() < 2: return "اكتب اسم من حرفين على الأقل"
	if secret.length() < 6: return "الرقم السري 6 حروف أو أرقام على الأقل"
	if busy: return "استنى ثانية وجرّب تاني"
	busy = true; var body := {"name": name_, "pass": stretch(name_, secret)}
	if fresh: body.save = state()
	var had := token; token = ""; var r := await _ask(HTTPClient.METHOD_POST, "/signup" if fresh else "/login", body); busy = false
	if r[0] != 200:
		token = had
		return {409: "الاسم ده متاخد. جرّب اسم تاني", 401: "الاسم أو الرقم السري غلط", 429: "محاولات كتير. استنى ربع ساعة", 400: "الاسم فيه رموز مش مسموحة", 0: "السيرفر مش بيرد. اتأكد من النت"}.get(r[0], "حصلت مشكلة في السيرفر. جرّب بعد شوية")
	var j: Dictionary = r[1]; var again := title != "" and key(title) == key(name_)
	if not again:
		Wallet.save(); title = j.name
		if fresh: sent = {}; ids = []; _moved()
		else: Wallet.forget()
	token = j.token; write(); Prefs.d.name = str(j.name).left(16)
	if fresh: Wallet.bought = []; rev = j.rev; base = nums(); synced = text(); Wallet.save()
	else:
		if not again: Wallet.read_file()   # this computer may still hold something the server has not heard of
		_meet(j.save, j.rev)
	begin(); Prefs.save(); first = false; say = "كل حاجة محفوظة"; changed.emit(); swapped.emit(); touch(0.1); return ""
static func _moved() -> void:   # the guest's coins and cars now belong to the account: the guest begins again, else every new account would get them once more
	var g := dir + "wallet.cfg"
	if FileAccess.file_exists(g): DirAccess.rename_absolute(g, dir + "wallet_moved.cfg")
func leave() -> void:
	while busy: await get_tree().process_frame   # a save on its way must not come back into the guest's wallet
	await sync(); Wallet.save()
	if token != "": await _ask(HTTPClient.METHOD_POST, "/logout")
	title = ""; token = ""; write(); Wallet.read_file(); wear(Wallet.look); Prefs.save(); say = ""; changed.emit(); swapped.emit()
# the server holds something newer than what we agreed on
func _meet(s: Dictionary, r: int) -> void:
	ids = s.ids if s.get("ids") is Array else []; var theirs := {"coins": num(s, "coins"), "races": num(s, "races"), "wins": num(s, "wins")}; var ts := num(s, "start"); var tm := num(s, "mask"); if ts > 0: theirs.start = ts; theirs.mask = tm
	var l = s.get("look"); var own: Array = s.owned if s.get("owned") is Array else []; var gave: Array = (s.sold if s.get("sold") is Array else []).filter(func(x): return x is String and not own.has(x))
	if not sent.is_empty() and ids.has(sent.id): base = sent; Wallet.settled(sent.get("bought"))
	if base.is_empty() or text() == synced: Wallet.coins = theirs.coins; Wallet.races = theirs.races; Wallet.wins = theirs.wins; Wallet.own(own, true); Wallet.bought = []; Wallet.sold = gave; wear(l); synced = text()
	else:   # both sides moved on: add what happened here to what happened there
		var kept := []; var gone := []; var refused := PackedStringArray(); var spent := 0; var new_ := Wallet.bought.map(func(q): return q.what)
		for q in Wallet.bought: spent += q.cost
		var cars := Wallet.owned.filter(func(x): return not new_.has("car:" + x) and not gave.has(x)); var plates: Array = Prefs.d.plates.filter(func(x): return not new_.has("plate:" + x)); Wallet.own(own, true); Wallet.own(cars, false)
		if l is Dictionary and l.get("plates") is Array: plates = l.plates + plates
		if l is Dictionary and l.get("parts") is Dictionary: for k in l.parts: Wallet.add_parts(str(k), Array(str(l.parts[k]).split(" ", false)))
		var there: Dictionary = l.parts if l is Dictionary and l.get("parts") is Dictionary else {}
		Wallet.coins = maxi(0, theirs.coins + Wallet.coins + spent - num(base, "coins"))
		for q in Wallet.bought:   # each purchase again, on what is really there: bought on both sides = paid once, no money left = not bought
			var n: String = q.what.get_slice(":", 1)
			if q.what.begins_with("sell:"):   # sold on both sides = paid once
				if Wallet.sells(n): q.cost = -Wallet.offer(n); Wallet.owned.erase(n); Wallet.coins -= q.cost; kept.append(q)
				continue
			if q.what.begins_with("part:"):
				var w: String = q.what.get_slice(":", 2)
				if str(there.get(n, "")).split(" ").has(w): continue
				if Wallet.coins < q.cost: refused.append("تعديل " + (Garage.SPECS[n].title if Garage.SPECS.has(n) else "اللون")); gone.append([n, w]); continue
				Wallet.coins -= q.cost; kept.append(q); continue
			var car: bool = q.what.begins_with("car:")
			if (Wallet.owned if car else plates).has(n): continue
			if car and Garage.SPECS.has(n): q.cost = Wallet.due(n)   # the difference counts from what is really theirs now: the cheaper model may have been refused, or bought on the other side
			if Wallet.coins < q.cost: refused.append(Garage.SPECS[n].title if car and Garage.SPECS.has(n) else "نمرة " + n); continue
			Wallet.coins -= q.cost; kept.append(q)
			if car: Wallet.own([n], false)
			else: plates.append(n)
		Wallet.bought = kept; Prefs.d.plates = plates
		for x in gave: if not Wallet.sold.has(x): Wallet.sold.append(x)
		Wallet.sold = Wallet.sold.filter(func(x): return not Wallet.owned.has(x))
		for k in ["car", "car2"]: if not Wallet.owned.has(Prefs.d[k]): Prefs.d[k] = Wallet.FIRST[0]
		if refused.size(): news = "رجع تمن %s: الكوينز اتصرفت من جهازك التاني" % " و".join(refused)
		Wallet.races = maxi(0, theirs.races + Wallet.races - num(base, "races")); Wallet.wins = maxi(0, theirs.wins + Wallet.wins - num(base, "wins")); synced = ""
		if l is Dictionary and l.get("trims") is Dictionary: var t: Dictionary = l.trims.duplicate(true); t.merge(Prefs.d.trims, true); Prefs.d.trims = t
		for q in gone: Wallet.drop_part(q[0], q[1])
		wear({})
		var twice := mask & tm & ~num(base, "mask")   # both computers took the same present: it counts once
		for i in GIFTS.size(): if twice >> i & 1: Wallet.coins = maxi(0, Wallet.coins - GIFTS[i])
	if ts > 0: start = ts; mask |= tm
	base = theirs; sent = {}; rev = r; Wallet.save(); Prefs.save(); swapped.emit()
func sync() -> void:
	if token == "" or quiet(): return
	if busy: touch(); return
	busy = true; var r := [200, {}]; _tell("بيتحفظ...")
	if first or not sent.is_empty():   # also when the answer to our last save never came: did it arrive?
		r = await _ask(HTTPClient.METHOD_GET, "/save")
		if r[0] == 200:
			first = false
			if r[1].rev != rev: _meet(r[1].save, r[1].rev)
			sent = {}
	if r[0] == 200: begin()
	for go in 3:
		if r[0] != 200 or text() == synced: break
		var now := text(); var s := state(); sent = nums(); sent.id = "%08x" % (randi() ^ Time.get_ticks_usec() & 0xFFFFFFFF); sent.bought = Wallet.bought.map(func(q): return q.id); s.ids = (ids + [sent.id]).slice(-8); var mine := sent; Wallet.save()
		r = await _ask(HTTPClient.METHOD_PUT, "/save", {"save": s, "rev": rev})
		if r[0] == 200: rev = r[1].rev; ids = s.ids; Wallet.settled(mine.bought); base = {"coins": mine.coins, "races": mine.races, "wins": mine.wins, "start": num(mine, "start"), "mask": num(mine, "mask")}; sent = {}; synced = now; Wallet.save()
		elif r[0] == 409: _meet(r[1].save, r[1].rev); r[0] = 200
	busy = false
	if r[0] == 401: token = ""; write(); _tell("اكتب الرقم السري تاني عشان نكمل حفظ"); return
	_tell("كل حاجة محفوظة" if text() == synced and r[0] == 200 else "مفيش نت. محفوظ على جهازك وهيترفع لوحده")
	if text() != synced or r[0] != 200: wait.start(30.0)
func _tell(s: String) -> void:
	if s != say: say = s; changed.emit()
