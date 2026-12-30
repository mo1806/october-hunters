extends Node
# Two computers, one account, no internet for a while. Args: --server ws://...   Works in folders of its own.
var bad := 0
func ok(n: String, v: bool, x: Variant = "") -> void: bad += int(not v); print("ACC ", "ok   " if v else "FAIL ", n, " ", "" if v else x)
func on(n: int) -> void:   # sit down at computer n
	if Account.me: Account.me.queue_free(); await get_tree().process_frame
	Account.dir = "user://acc_test/%d/" % n; DirAccess.make_dir_recursive_absolute(Account.dir); Wallet.read()
	if not Wallet.look.is_empty(): Account.wear(Wallet.look)
	add_child(Account.new())
func _ready() -> void:
	Prefs.save_off = true; for n in [1, 2]: for f in DirAccess.get_files_at("user://acc_test/%d" % n): DirAccess.remove_absolute("user://acc_test/%d/%s" % [n, f])
	var name_ := "test " + str(randi() % 1000000); var t := Time.get_ticks_msec(); Account.stretch(name_, "secret1"); print("ACC stretching takes %d ms" % (Time.get_ticks_msec() - t))
	await on(1); Wallet.coins = 5000; Wallet.save(); ok("short secret refused", await Account.me.enter(true, name_, "123") != ""); ok("sign up", await Account.me.enter(true, name_, "secret1") == "", Account.me.say); ok("guest progress came along", Wallet.coins == 5000)
	var car: String = Wallet.ranked().filter(func(q): return Wallet.models(q).size() == 1)[0]; Wallet.buy(car); Prefs.d.trims[car] = {"rim": 2}; Prefs.d.car = car; Prefs.d.plate = "نمس ٤٦"; Prefs.d.plates = ["نمس ٤٦"]; var left := Wallet.coins; await settle(); ok("saved", Account.text() == Account.synced, Account.me.say)
	await on(2); Prefs.d.trims = {}; Prefs.d.plate = ""; Prefs.d.plates = []; Prefs.d.car = "aveo"; Wallet.coins = 70; Wallet.save()
	ok("taken name", (await Account.me.enter(true, name_.to_upper(), "secret1")).contains("متاخد")); ok("wrong secret", (await Account.me.enter(false, name_, "secret2")).contains("غلط") and Account.title == "")
	ok("enter on the other computer", await Account.me.enter(false, name_, "secret1") == ""); ok("coins and cars are there", Wallet.coins == left and Wallet.has(car), [Wallet.coins, Wallet.owned]); ok("looks are there", Prefs.d.trims.get(car, {}).get("rim") == 2 and Prefs.d.plate == "نمس ٤٦" and Prefs.d.car == car, Prefs.d.trims)
	Wallet.gift(500); await settle()
	await on(1); Wallet.gift(30); await settle(); ok("both earned: added up", Wallet.coins == left + 530, Wallet.coins); await settle()
	# the answer to a save is lost: sending again must not count twice
	Wallet.gift(100); Account.sent = Account.nums(); Account.sent.id = "lost"; var s := Account.state(); s.ids = ["lost"]; var r := await Account.me._ask(HTTPClient.METHOD_PUT, "/save", {"save": s, "rev": Account.rev}); Wallet.save(); Wallet.gift(5); await settle(); ok("lost answer not counted twice", r[0] == 200 and Wallet.coins == left + 635, Wallet.coins)
	# without internet
	await on(2); Account.me.first = false; var a := OS.get_cmdline_user_args(); Wallet.gift(40); var keep := Account.token; Account.token = "0".repeat(64); await settle(); ok("old login: asked for the secret again, nothing lost", Account.token == "" and Account.title == name_ and Wallet.coins == left + 540, [Wallet.coins, a])
	ok("in again", await Account.me.enter(false, name_, "secret1") == "" and Wallet.coins == left + 675, Wallet.coins); await settle()
	# the welcome week: a present a day for the account, whichever computer; a missed day is gone, and after seven days it is over
	var got := Wallet.coins; ok("server tells the time", absf(Account.clock + Time.get_ticks_msec() / 1000.0 - Time.get_unix_time_from_system()) < 60.0, Account.clock); var real := Account.clock; var G := Account.GIFTS
	ok("first day", Account.gift_ready() and Account.take_gift() == G[0] and Wallet.coins == got + G[0] and not Account.gift_ready() and Account.take_gift() == 0, [Account.start, Account.today()]); got = Wallet.coins; await settle()
	await on(1); ok("not before the server answered", not Account.gift_ready()); await settle(); ok("not again on the first computer", Wallet.coins == got and not Account.gift_ready(), Wallet.coins)
	Account.clock = real + 2 * 86400.0; ok("second day missed, third has its own", Account.take_gift() == G[2] and Account.mask == 5); Wallet.gift(7); got += G[2] + 7   # not sent yet, and the other one takes the same day
	await on(2); await settle(); Account.clock = real + 2 * 86400.0; ok("third day there too", Account.take_gift() == G[2]); await settle()
	await on(1); await settle(); ok("one present for both", Wallet.coins == got and Account.mask == 5, [Wallet.coins - got, Account.mask])
	Account.clock = real + 6 * 86400.0; ok("seventh is the big one", Account.take_gift() == 1000 and Account.mask == 69); await settle()
	for d in [7, 8, 14, 400]: Account.clock = real + d * 86400.0; ok("over after %d days" % d, not Account.welcome() and Account.take_gift() == 0)
	Wallet.gift(-Wallet.coins + left + 675); await settle(); await on(2); await settle()
	await Account.me.leave(); ok("guest has own coins back", Wallet.coins == 70 and not Wallet.has(car) and Prefs.d.car == "aveo" and Account.title == "", [Wallet.coins, Prefs.d.car]); ok("logged out", keep != "" and Account.token == "")
	await on(1); await settle(); ok("first computer hears of it", Wallet.coins == left + 675, Wallet.coins)
	print("ACC bad ", bad); get_tree().quit()
func settle() -> void:   # until the server has everything
	while Account.me.busy: await get_tree().process_frame
	await Account.me.sync()
