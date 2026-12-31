extends Node
# The button that sells a car: before, asked, sold. OUT= folder. Ends with "SELL bad=0"
var bad := 0
func ok(w: String, y: bool, x: Variant = "") -> void: bad += int(not y); print("ok    " if y else "WRONG ", w, "" if y else "  got: %s" % [x])
func shot(n: String) -> void:
	for i in 30: await get_tree().process_frame
	RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT") + "/sell_%s.jpg" % n, 0.9)
func _ready() -> void:
	OS.set_environment("OH_CHECK", "1"); Prefs.read(); Prefs.save_off = true; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m)
	while not m.show_car: await get_tree().process_frame
	Prefs.d.full = false; get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); Wallet.loaded = true; Wallet.owned = ["corolla22", "aveo", "f80", "e36"]; Wallet.coins = 12500; Prefs.d.car = "f80"; m._garage(m._menu); await shot("0")
	var find := func() -> Button: return m.page.find_children("*", "Button", true, false).filter(func(b): return b.visible and (b.text.begins_with("بيعها") or b.text.begins_with("متأكد؟\n")))[0]
	var n: int = Wallet.offer("f80"); find.call().pressed.emit(); ok("asks first", Wallet.has("f80") and Wallet.coins == 12500); await shot("1"); find.call().pressed.emit(); await shot("2"); ok("sold", not Wallet.has("f80") and Wallet.coins == 12500 + n and Prefs.d.car == "corolla22", [Wallet.coins, Prefs.d.car])
	ok("no button on a free car", m.page.find_children("*", "Button", true, false).filter(func(b): return b.visible and b.text.begins_with("بيعها")).is_empty()); print("SELL bad=", bad); get_tree().quit()
