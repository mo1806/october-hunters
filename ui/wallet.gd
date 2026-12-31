class_name Wallet
# Coins and the cars that belong to the player. Kept apart from the settings so an older version of the game cannot wipe it.
const FIRST := ["corolla22", "aveo"]
static var coins := 0
static var owned: Array = FIRST.duplicate()
static var races := 0
static var wins := 0
static var loaded := false
static var bought: Array = []   # bought here and not yet known to the server: {id, what: "car:x" or "plate:x", cost}
static var sold: Array = []     # cars given back: another computer of the same account must not bring them in again
static var look := {}            # paint, rims and so on as they were with this wallet
static func forget() -> void: coins = 0; races = 0; wins = 0; owned = FIRST.duplicate(); look = {}; bought = []; sold = []; Account.rev = 0; Account.base = {}; Account.sent = {}; Account.synced = ""; Account.ids = []; Account.start = 0; Account.mask = 0
static func read() -> void: loaded = true; Account.read(); read_file()
# written beside the old file first: a game that dies in the middle of writing leaves one whole file behind
static func keep(c: ConfigFile, f: String) -> int:
	var bad := c.save(f + ".new")
	return bad if bad != OK else DirAccess.rename_absolute(f + ".new", f)
static func fetch(c: ConfigFile, f: String) -> int: return OK if c.load(f) == OK and not c.get_sections().is_empty() else c.load(f + ".new")
static func read_file() -> void:
	forget(); var c := ConfigFile.new()
	if fetch(c, Account.file()) != OK: return
	coins = maxi(0, int(c.get_value("w", "coins", 0))); races = c.get_value("w", "races", 0); wins = c.get_value("w", "wins", 0); look = c.get_value("w", "look", {}); own(c.get_value("w", "owned", []), true); bought = c.get_value("w", "bought", []); sold = c.get_value("w", "sold", [])
	Account.rev = c.get_value("a", "rev", 0); Account.base = c.get_value("a", "base", {}); Account.sent = c.get_value("a", "sent", {}); Account.synced = c.get_value("a", "synced", ""); Account.ids = c.get_value("a", "ids", []); Account.start = c.get_value("a", "start", 0); Account.mask = c.get_value("a", "mask", 0)
static func own(list: Array, only: bool) -> void:
	if only: owned = FIRST.duplicate()
	for id_ in list:
		var id: Variant = Garage.GONE.get(id_, id_)
		if id is String and Garage.SPECS.has(id) and not owned.has(id): owned.append(id)
static func save() -> void:
	if Account.quiet(): return
	var c := ConfigFile.new(); c.set_value("w", "coins", coins); c.set_value("w", "owned", owned); c.set_value("w", "races", races); c.set_value("w", "wins", wins); c.set_value("w", "look", Account.look()); c.set_value("w", "bought", bought); c.set_value("w", "sold", sold)
	if Account.title != "": c.set_value("a", "rev", Account.rev); c.set_value("a", "base", Account.base); c.set_value("a", "sent", Account.sent); c.set_value("a", "synced", Account.synced); c.set_value("a", "ids", Account.ids); c.set_value("a", "start", Account.start); c.set_value("a", "mask", Account.mask)
	keep(c, Account.file()); Account.touch()
static func has(id: String) -> bool: return owned.has(id)
# a guess at the strength out of the car's own numbers: top speed, pull, grip, brakes
static func guess(id: String) -> float: var p := Garage.powers(id); return p[0] * 0.30 + p[1] * 0.38 + p[2] * 0.22 + p[3] * 0.10
# the real strength: seconds over one course, measured by dev/strength; a car that was not measured yet counts as the one whose numbers are nearest
static var laps := {}
static func lap(id: String) -> float:
	if laps.is_empty(): laps = JSON.parse_string(FileAccess.get_file_as_string("res://data/strength.json"))
	if laps.has(id): return laps[id]
	var near := ""
	for k in laps: if Garage.SPECS.has(k) and (near == "" or absf(guess(k) - guess(id)) < absf(guess(near) - guess(id))): near = k
	return laps[near]
static var order: Array = []
static func ranked() -> Array:   # cheapest first, by what each one costs in Egypt; the two free cars stand where they belong
	if order.is_empty(): order = Garage.SPECS.keys(); order.sort_custom(func(a, b): return egp(a) < egp(b))
	return order
static func egp(id: String) -> float: return Garage.SPECS[id].egp
const RISE := 3.36               # how much dearer the cars are than in 0.5 (2.8, and 20% more since the real prices)
static func value(id: String) -> int:   # coins for the real price. The market runs from 1 to 95, the coins from 1 to 18: same order, all within reach
	var a := egp(ranked()[0]); return int(snappedf(1500.0 * RISE * pow(18.0, log(egp(id) / a) / log(egp(ranked()[-1]) / a)), 100.0))
static func price(id: String) -> int: return 0 if FIRST.has(id) else value(id)
# the models of one kind stand together (Garage.KINDS)
static func kind(id: String) -> Array:   # [name of the kind, {car: name of the model}], empty for a car that stands alone
	for q in Garage.KINDS: if q[1].has(id): return q
	return []
static func models(id: String) -> Array: var q := kind(id); return [id] if q.is_empty() else ranked().filter(func(x): return q[1].has(x))   # cheapest first
static func kinds() -> Array:   # the garage's row: each kind once, as a list of its models, where its cheapest one stands
	var a := []
	for id in ranked(): var q := models(id); if q[0] == id: a.append(q)
	return a
static func best(id: String) -> String:   # the dearest model of the same kind the player already has
	var b := ""
	for x in models(id): if has(x): b = x
	return b
static func due(id: String) -> int:   # what it costs this player: only the difference when another model of it is theirs. That one stays theirs too
	var b := best(id); return price(id) if b == "" or price(id) == 0 else maxi(0, value(id) - value(b))
static func buy(id: String) -> bool:
	var cost := due(id)
	if has(id) or coins < cost: return false
	owned.append(id); sold.erase(id); spend("car:" + id, cost); return true
# Selling: 80% of what it would cost to have it again (so said the user), with a second model of the same kind 80% of the difference. Its parts stay the player's for the day it is bought back
const BACK := 0.8
static func offer(id: String) -> int:
	if not has(id) or FIRST.has(id): return 0
	owned.erase(id); var n := int(due(id) * BACK); owned.append(id); return n
static func sells(id: String) -> bool: return has(id) and not FIRST.has(id)
static func sell(id: String) -> int:
	if not sells(id): return -1
	var n := offer(id); owned.erase(id)
	if not sold.has(id): sold.append(id)
	for k in ["car", "car2"]: if Prefs.d[k] == id: Prefs.d[k] = FIRST[0]
	spend("sell:" + id, -n); return n
static func spend(what: String, cost: int) -> void:
	coins -= cost
	if Account.title != "": bought.append({"id": "%08x" % (randi() ^ Time.get_ticks_usec() & 0xFFFFFFFF), "what": what, "cost": cost})
	save()
# parts and paint: bought once for a car, then changed for free. Kept as "turbo1 wing2 s_rim4" for each car, "*" = colours, which every car shares
static func parts(id: String) -> Array: return Array(str(Prefs.d.parts.get(id, "")).split(" ", false))
static func add_parts(id: String, list: Array) -> void:
	var a := parts(id)
	for q in list: if not a.has(q): a.append(q)
	if a.size(): Prefs.d.parts[id] = " ".join(PackedStringArray(a))
static func adopt() -> void:   # from the time when changes were free: what is on the cars now stays the player's
	add_parts("*", ["s_paint0", "s_paint1", "s_paint%d" % int(Prefs.d.paint), "s_paint%d" % int(Prefs.d.paint2)])
	for id in Prefs.d.trims:
		var t := Garage.trim(Prefs.d.trims[id]); var a := []
		for k in t.kit: a.append(k + str(t.kit[k]))
		for k in ["matt", "rim", "low", "art", "horn"]: if t[k]: a.append("s_%s%d" % [k, t[k]])
		add_parts(id, a)
static func buy_parts(id: String, list: Array, car: String) -> bool:   # `id` = whose they are, `car` = whose price counts
	var C := preload("res://visual/custom.gd"); var bill := []; var sum := 0
	for q: String in list:
		var n: int = C.cost(q.rstrip("0123456789"), int(q.lstrip("abcdefghijklmnopqrstuvwxyz_")), car, false); bill.append(n); sum += n
	if sum > coins: return false
	coins -= sum; add_parts(id, list)
	if Account.title != "": for i in list.size(): bought.append({"id": "%08x" % (randi() ^ Time.get_ticks_usec() & 0xFFFFFFFF), "what": "part:%s:%s" % [id, list[i]], "cost": bill[i]})
	save(); return true
static func drop_part(id: String, q: String) -> void:   # it could not be paid after all: off the car
	var a := parts(id); a.erase(q); Prefs.d.parts[id] = " ".join(PackedStringArray(a)); var k := q.rstrip("0123456789"); var n := int(q.lstrip("abcdefghijklmnopqrstuvwxyz_"))
	if id == "*": for p in ["paint", "paint2"]: if Prefs.d[p] == n: Prefs.d[p] = 0
	var t: Variant = Prefs.d.trims.get(id)
	if not t is Dictionary: return
	if k.begins_with("s_"):   # (written out: an `elif` after two `if`s on one line belongs to the inner one)
		if int(t.get(k.substr(2), 0)) == n: t[k.substr(2)] = 0
	elif t.get("kit") is Dictionary and (int(t.kit.get(k, 0)) == n or k == "logo"): t.kit.erase(k)
static func settled(list: Variant) -> void:   # the server has these now
	if list is Array: bought = bought.filter(func(q): return not list.has(q.id))
static func gift(n: int) -> void: coins += n; save()
# what a hunt pays. Everybody who lasted, escaped or caught somebody gets some; never more than a good race
const HUNT_MOST := 1200
static func hunt(lasted: float, fled: bool, top: bool, first: bool, catches: int, all_: bool, score: int, fines: int) -> Array:
	var a := [["لعبت", 100]]
	if not first and lasted >= 1.0: a.append(["صمدت", mini(200, int(lasted))])
	if fled: a.append(["هربت", 300])
	if top: a.append(["الأول", 250])
	if catches > 0: a.append(["مسكت %d" % catches, mini(600, catches * 120)])
	if first and all_: a.append(["مسكتوهم كلهم", 250])
	if score > 0: a.append(["الغرز", mini(400, score / 25)])
	if fines > 0: a.append(["مخالفات رادار", -60 * fines])
	var sum := 0
	for q in a: sum += q[1]
	if sum > HUNT_MOST: a.append(["أقصى مكسب للجيم", HUNT_MOST - sum]); sum = HUNT_MOST
	coins = maxi(0, coins + sum); races += 1; wins += int(top); save(); return a
# what a finished race pays: [[what for, coins]...]
static func pay(place: int, of: int, level: int, score: int, fines: int, chase := false) -> Array:
	var a := [["وصلت", 150]]
	if chase: a.append(["هربت من الشرطة", 300])
	if of > 1: a.append(["سبقت %d" % (of - place), int((of - place) * 90 * [0.8, 1.0, 1.3][clampi(level, 0, 2)])])
	if of > 1 and place == 1: a.append(["المركز الأول", 250])
	if score > 0: a.append(["الغرز", mini(400, score / 25)])
	if fines > 0: a.append(["مخالفات رادار", -60 * fines])
	var sum := 0
	for q in a: sum += q[1]
	coins = maxi(0, coins + sum); races += 1; wins += int(of > 1 and place == 1); save(); return a
