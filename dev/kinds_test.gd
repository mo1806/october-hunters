extends Node
# Models of one kind: one card, and only the difference is paid. Also across two computers with one account. Headless; a folder of its own; writes nothing else.
var bad := 0
func ok(n: String, v: bool, x: Variant = "") -> void: bad += int(not v); print("ok   " if v else "FAIL ", n, " ", "" if v else x)
func wallet(coins: int, owned := []) -> void: Wallet.forget(); Wallet.own(owned, false); Wallet.coins = coins; Account.base = {"coins": coins, "races": 0, "wins": 0}; Account.synced = "x"; Account.news = ""
func there(coins: int, owned := []) -> Dictionary: return {"coins": coins, "races": 0, "wins": 0, "owned": Wallet.FIRST + owned, "look": {"plates": [], "trims": {}}, "ids": []}
func _ready() -> void:
	Prefs.save_off = true; Wallet.loaded = true; Account.dir = "user://kinds/"; DirAccess.make_dir_recursive_absolute(Account.dir)
	for f in DirAccess.get_files_at(Account.dir): DirAccess.remove_absolute(Account.dir + f)
	var seen := {}
	for q in Garage.KINDS: for id in q[1]: ok("known car, in one kind only: " + id, Garage.SPECS.has(id) and not seen.has(id)); seen[id] = true
	var all := []
	for q in Wallet.kinds(): all += q
	all.sort(); var every := Wallet.ranked().duplicate(); every.sort(); ok("the row holds every car once", all == every, all)
	var V := func(id: String) -> int: return Wallet.value(id)
	wallet(100000); ok("none of the kind: full price", Wallet.due("f80") == V.call("f80")); ok("a free car stays free", Wallet.due("aveo") == 0)
	Wallet.buy("f30"); ok("the first at its full price", Wallet.coins == 100000 - V.call("f30")); var c := Wallet.coins; var d: int = V.call("f80") - V.call("f30")
	ok("the dearer model: the difference", d > 0 and Wallet.due("f80") == d); Wallet.coins = d - 1; ok("one coin short is refused", not Wallet.buy("f80") and Wallet.coins == d - 1)
	Wallet.coins = c; ok("paid the difference, kept the old one", Wallet.buy("f80") and Wallet.coins == c - d and Wallet.has("f30") and Wallet.has("f80")); ok("same total as the dear one alone", 100000 - Wallet.coins == V.call("f80"))
	ok("a cheaper model is free then", Wallet.due("e36") == 0 and Wallet.buy("e36") and Wallet.coins == c - d); ok("not twice", not Wallet.buy("e36")); ok("another kind is untouched", Wallet.due("x5m") == V.call("x5m"))
	ok("the old prices still stand", Wallet.price("f80") == V.call("f80"))
	# two computers
	var acc := Account.new(); add_child(acc); Account.title = "tester"; Account.token = ""
	wallet(c + V.call("f30")); Wallet.buy("f30"); Wallet.buy("f80"); acc._meet(there(c + V.call("f30")), 5); ok("both bought here, nothing there: whole price once", Wallet.coins == c + V.call("f30") - V.call("f80") and Wallet.has("f80") and Wallet.has("f30"), Wallet.coins)
	wallet(100000); Wallet.buy("f80"); acc._meet(there(100000 - V.call("f30"), ["f30"]), 6); ok("the cheaper one was bought there: only the difference", Wallet.coins == 100000 - V.call("f80"), Wallet.coins)
	wallet(V.call("f80")); Wallet.buy("f30"); Wallet.buy("f80"); acc._meet(there(d), 7); ok("money gone there: the dear one is not had for the difference", Wallet.coins == d and not Wallet.has("f80") and not Wallet.has("f30") and Account.news != "", [Wallet.coins, Wallet.owned])
	# selling: a fifth back
	wallet(c + V.call("e36")); Wallet.buy("e36"); var one := int(V.call("e36") * 0.2); ok("a fifth is offered", Wallet.offer("e36") == one, Wallet.offer("e36")); Prefs.d.car = "e36"; Wallet.sell("e36"); ok("sold", not Wallet.has("e36") and Wallet.coins == c + one and Prefs.d.car == "corolla22", [Wallet.coins, Prefs.d.car]); ok("not twice", Wallet.sell("e36") == -1 and Wallet.coins == c + one)
	ok("the free cars stay", not Wallet.sells("aveo") and Wallet.sell("aveo") == -1 and Wallet.has("aveo")); wallet(1000000, ["f30", "f80"]); ok("a second model: a fifth of the difference", Wallet.offer("f80") == int(d * 0.2) and Wallet.offer("f30") == 0, [Wallet.offer("f80"), Wallet.offer("f30")])
	for order in [["f30", "f80"], ["f80", "f30"]]:
		wallet(1000000); Wallet.buy(order[0]); Wallet.buy(order[1]); Wallet.sell(order[1]); Wallet.sell(order[0]); ok("no money out of buying and selling " + order[0], Wallet.coins < 1000000 - 0.75 * V.call("f80"), Wallet.coins)
	wallet(5000, ["e36"]); Wallet.sell("e36"); acc._meet(there(5000, ["e36"]), 8); ok("sold here, another save there: gone and paid once", not Wallet.has("e36") and Wallet.coins == 5000 + one, [Wallet.coins, Wallet.owned])
	var s_ := there(5000 + one); s_.sold = ["e36"]; wallet(5000, ["e36"]); Wallet.gift(100); acc._meet(s_, 9); ok("sold on the other computer: does not come back", not Wallet.has("e36") and Wallet.coins == 5100 + one, [Wallet.coins, Wallet.owned])
	wallet(5000, ["e36"]); Wallet.sell("e36"); acc._meet(s_.duplicate(true), 10); ok("sold on both: paid once", not Wallet.has("e36") and Wallet.coins == 5000 + one, Wallet.coins); wallet(1000000, ["e36"]); Wallet.sell("e36"); Wallet.buy("e36"); acc._meet(there(1000000, ["e36"]), 11); ok("sold and bought back", Wallet.has("e36") and Wallet.coins == 1000000 + one - V.call("e36") and not Wallet.sold.has("e36"), Wallet.coins)
	Account.title = ""; Account.news = ""; print("KINDS bad=", bad); get_tree().quit()
