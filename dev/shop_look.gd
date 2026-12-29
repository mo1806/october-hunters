extends Node3D
# The workshop: pictures of its pages and of whole packages on several cars, then everything kept, sent and driven. Pictures go to $OUT.
const C := preload("res://visual/custom.gd")
var m: Node; var bad := 0
func ok(b: bool, s: String) -> void: if not b: bad += 1; print("BAD ", s)
func shot(n: String) -> void:
	for i in 14: await get_tree().process_frame; if i > 9 and not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT") + "/shop_%s.jpg" % n, 0.88)
func _ready() -> void:
	Prefs.save_off = true; Wallet.loaded = true; m = load("res://ui/main.tscn").instantiate(); add_child(m)
	while not m.show_car: await get_tree().process_frame
	Prefs.d.full = false; Prefs.apply(m.world, get_viewport()); DisplayServer.window_set_size(Vector2i(1280, 720)); for i in 60: await get_tree().process_frame
	Wallet.owned = Garage.SPECS.keys(); Wallet.coins = 900000; var ids := Array(OS.get_cmdline_user_args()).filter(func(a): return Garage.SPECS.has(a)); if ids.is_empty(): ids = ["elantra", "sunny17", "carens"]
	for i in ids.size():
		Prefs.d.car = ids[i]; Prefs.d.trims = {}; m._mods(ids[i], m._menu); if i == 0: await shot("mods")
		m.club.open_workshop(ids[i], false, func(): m._mods(ids[i], m._menu)); var w: Node
		for q in m.page.get_children(): if q.get_script() == preload("res://visual/workshop.gd"): w = q
		ok(w != null, "no workshop"); w.preset([2, 0, 3][i % 3]); w.angle = w.target; await shot(ids[i] + "_front"); w.view(0.66); w.angle = w.target; await shot(ids[i] + "_rear")
		if i == 0: for p in range(1, 7): w.switch(p); await shot("page%d" % p)
		var want: Dictionary = C.small(w.draft); var due: int = w.cost(); var had := Wallet.coins; ok(due > 0, "free parts"); w.confirm(); ok(Wallet.coins == had, "paid without asking twice"); w.confirm(); ok(Wallet.coins == had - due, "wrong bill %d for %d" % [had - Wallet.coins, due]); ok(C.price(w.draft, Wallet.parts(ids[i]), ids[i], false) == 0, "parts asked for twice"); print("SHOP %s package costs %d, car %d" % [ids[i], due, Wallet.price(ids[i])]); ok(C.small(Prefs.trim(ids[i]).kit).hash() == want.hash(), "not kept " + ids[i]); ok(m.show_car.has_node("Custom"), "not on the car after leaving")
		var sent: Dictionary = Garage.trim(JSON.parse_string(JSON.stringify(Prefs.trim(ids[i])))); ok(sent.kit.hash() == want.hash(), "lost on the way")
		var c := Car.make(ids[i], Color.WHITE); add_child(c); var t0: float = c.spec.torque; c.suit(Prefs.trim(ids[i])); ok(is_equal_approx(c.spec.torque, t0), "looks give power"); C.apply(c, C.normalize(want), 100); ok(c.spec.torque > t0 or C.torque(C.fitting(ids[i], C.normalize(want))) <= 1.0, "no power %s" % ids[i]); ok(is_equal_approx(Garage.spec(ids[i]).torque, t0), "power stays on the car for everyone"); c.queue_free()
	print("DONE bad=%d" % bad); get_tree().quit()
