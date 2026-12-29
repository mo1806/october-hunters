class_name Wallet
# Coins and the cars that belong to the player. Kept apart from the settings so an older version of the game cannot wipe it.
const FIRST := ["corolla22", "aveo"]
static var coins := 0
static var owned: Array = FIRST.duplicate()
static var races := 0
static var wins := 0
static var loaded := false
static var bought: Array = []   # bought here and not yet known to the server: {id, what: "car:x" or "plate:x", cost}
static var look := {}            # paint, rims and so on as they were with this wallet
static func forget() -> void: coins = 0; races = 0; wins = 0; owned = FIRST.duplicate(); look = {}; bought = []; Account.rev = 0; Account.base = {}; Account.sent = {}; Account.synced = ""; Account.ids = []; Account.start = 0; Account.mask = 0
static func read() -> void: loaded = true; Account.read(); read_file()
# written beside the old file first: a game that dies in the middle of writing leaves one whole file behind
static func keep(c: ConfigFile, f: String) -> int:
	var bad := c.save(f + ".new")
	return bad if bad != OK else DirAccess.rename_absolute(f + ".new", f)
static func fetch(c: ConfigFile, f: String) -> int: return OK if c.load(f) == OK and not c.get_sections().is_empty() else c.load(f + ".new")
static func read_file() -> void:
	forget(); var c := ConfigFile.new()
	if fetch(c, Account.file()) != OK: return
	coins = maxi(0, int(c.get_value("w", "coins", 0))); races = c.get_value("w", "races", 0); wins = c.get_value("w", "wins", 0); look = c.get_value("w", "look", {}); own(c.get_value("w", "owned", []), true); bought = c.get_value("w", "bought", [])
	Account.rev = c.get_value("a", "rev", 0); Account.base = c.get_value("a", "base", {}); Account.sent = c.get_value("a", "sent", {}); Account.synced = c.get_value("a", "synced", ""); Account.ids = c.get_value("a", "ids", []); Account.start = c.get_value("a", "start", 0); Account.mask = c.get_value("a", "mask", 0)
static func own(list: Array, only: bool) -> void:
	if only: owned = FIRST.duplicate()
	for id_ in list:
		var id: Variant = "sunny16" if id_ is String and id_ == "nexia" else id_   # the Daewoo is out of the game: who bought it gets the Sunny N16
		if id is String and Garage.SPECS.has(id) and not owned.has(id): owned.append(id)
static func save() -> void:
	if Account.quiet(): return
	var c := ConfigFile.new(); c.set_value("w", "coins", coins); c.set_value("w", "owned", owned); c.set_value("w", "races", races); c.set_value("w", "wins", wins); c.set_value("w", "look", Account.look()); c.set_value("w", "bought", bought)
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
static func ranked() -> Array:   # weakest first; the two free cars stand where their strength puts them
	if order.is_empty(): order = Garage.SPECS.keys(); order.sort_custom(func(a, b): return lap(a) > lap(b) if lap(a) != lap(b) else guess(a) < guess(b))
	return order
const RISE := 2.8                # how much dearer the cars are than in 0.5
static var tags := {}
static func price(id: String) -> int:   # a ladder of prices, handed out from the weakest to the strongest
	if tags.is_empty():
		var paid := ranked().filter(func(c): return not FIRST.has(c)); var g := paid.map(guess); g.sort()
		for i in paid.size(): tags[paid[i]] = int(snappedf(1500.0 * RISE * pow(18.0, (g[i] - g[0]) / maxf(0.001, g[-1] - g[0])), 100.0))
	return tags.get(id, 0)
static func buy(id: String) -> bool:
	if has(id) or coins < price(id): return false
	owned.append(id); spend("car:" + id, price(id)); return true
static func spend(what: String, cost: int) -> void:
	coins -= cost
	if Account.title != "": bought.append({"id": "%08x" % (randi() ^ Time.get_ticks_usec() & 0xFFFFFFFF), "what": what, "cost": cost})
	save()
static func settled(list: Variant) -> void:   # the server has these now
	if list is Array: bought = bought.filter(func(q): return not list.has(q.id))
static func gift(n: int) -> void: coins += n; save()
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
