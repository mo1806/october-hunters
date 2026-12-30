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
	Account.title = ""; Account.news = ""; print("KINDS bad=", bad); get_tree().quit()
