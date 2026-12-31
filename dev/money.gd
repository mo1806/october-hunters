extends Node
# Parts for coins without a window: bills, refusal, old players keep what they had, what two computers bought, electric car, what parts do to speed. Run headless.
const C := preload("res://visual/custom.gd")
var bad := 0
func ok(n: String, v: bool, x: Variant = "") -> void: bad += int(not v); print("TU ", "ok   " if v else "BAD ", n, " ", "" if v else x)
func _ready() -> void:
	Prefs.save_off = true; Prefs.d.trims = {"evo9": {"rim": 3, "kit": {"turbo": 2, "wing": 1}}}; Prefs.d.parts = {}; Prefs.d.paint = 4; Prefs.d.paint2 = 1; Wallet.adopt()
	ok("old changes stay the player's", Wallet.parts("evo9").has("turbo2") and Wallet.parts("evo9").has("s_rim3") and Wallet.parts("*").has("s_paint4"), Prefs.d.parts)
	Wallet.coins = 100; ok("no money, no part", not Wallet.buy_parts("sunny17", ["turbo1"], "sunny17") and Wallet.coins == 100 and Wallet.parts("sunny17").is_empty())
	Account.title = "x"; Wallet.coins = 50000; Wallet.bought = []; var n: int = C.cost("turbo", 1, "sunny17", false); ok("bill", Wallet.buy_parts("sunny17", ["turbo1"], "sunny17") and Wallet.coins == 50000 - n and Wallet.bought.size() == 1, Wallet.coins)
	for k: String in C.COST: if C.cost(k, 1, "vaz2104", false) <= 0: ok("price of " + k, false)
	for t in C.SETS: for q in t: if not C.COST.has(q[0]) and q[0] not in ["logo_at", "logo_size", "off_f", "off_r", "lean_f", "lean_r"]: ok("free part " + q[0], false)
	ok("dearer car, dearer part", C.cost("turbo", 1, "amggt", false) > C.cost("turbo", 1, "sunny17", false))
	# the other computer spent the coins meanwhile: this purchase cannot stand
	Prefs.d.trims["sunny17"] = {"kit": {"turbo": 1}}; Account.base = {"coins": 50000, "races": 0, "wins": 0}; Account.synced = ""; Account.sent = {}; var acc := Account.new()
	acc._meet({"coins": 200, "owned": ["evo9"], "look": {"trims": {}, "parts": {"sunny17": "wing1"}}}, 5); ok("not paid: off the car, coins right", Wallet.coins == 200 and not Wallet.parts("sunny17").has("turbo1") and Wallet.parts("sunny17").has("wing1") and Prefs.d.trims.sunny17.kit.is_empty(), [Wallet.coins, Prefs.d.parts, Prefs.d.trims])
	Wallet.coins = 30000; Wallet.bought = []; Account.base = {"coins": 30000, "races": 0, "wins": 0}; Account.synced = ""; Wallet.buy_parts("sunny17", ["turbo1"], "sunny17"); acc._meet({"coins": 30500, "owned": [], "look": {"trims": {}, "parts": {}}}, 6); ok("paid once on top of theirs", Wallet.coins == 30500 - n and Wallet.parts("sunny17").has("turbo1"), Wallet.coins)
	Wallet.coins = 30000 - n; Account.base = {"coins": 30000, "races": 0, "wins": 0}; Account.synced = ""; Wallet.bought = [{"id": "a", "what": "part:sunny17:turbo1", "cost": n}]; acc._meet({"coins": 30000 - n, "owned": [], "look": {"trims": {}, "parts": {"sunny17": "turbo1"}}}, 7); ok("bought on both: paid once", Wallet.coins == 30000 - n, Wallet.coins); acc.free(); Account.title = ""
	for id: String in ["sunny17", "corolla22", "id6", "f80", "evo9"]:
		var z: Dictionary = C.result(id, C.normalize({}), 0); var a: Dictionary = C.result(id, C.normalize({"turbo": 3, "ecu": 3, "intake": 2, "pipe": 2, "gear": 3}), 0); var b: Dictionary = C.result(id, C.normalize({"spring": 2, "rubber": 2, "wing": 3, "brakes": 2}), 0)
		print("TU %-10s stock %d hp %d Nm top %d 0-100 %.1f calm %.2f | engine %d hp top %d 0-100 %.1f | grip parts calm %.2f brake %.1f->%.1f" % [id, z.hp, z.nm, z.top, z.zero, z.calm, a.hp, a.top, a.zero, b.calm, z.brake, b.brake]); ok(id + " faster with engine parts", (a.top > z.top + 4 if id != "id6" else absf(a.top - 160) < 1.5) and a.zero < z.zero); ok(id + " steadier with grip parts", b.calm > z.calm and b.brake > z.brake)
	ok("no turbo on a battery", C.fitting("id6", C.normalize({"turbo": 3})).turbo == 0); ok("ID.6 stock ends at 160", absf(Bench.stock("id6").top - 160) < 1.5, Bench.stock("id6").top)
	print("DONE bad=", bad); get_tree().quit()
