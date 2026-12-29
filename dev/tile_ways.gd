extends Node
# Where the garage, the world page and free roam lead to and back from. --headless res://dev/tile_ways.tscn
var m: Node; var bad := 0
func ok(w: String, y: bool) -> void: print("ok   " if y else "FAIL ", w, "" if y else "  page=" + m.page_name); bad += int(not y)
func press(t: String) -> void:
	for b in m.page.find_children("*", "Button", true, false): if b.text == t: b.pressed.emit(); break
	for i in 12: await get_tree().process_frame
func back() -> void: m.on_back.call(); for i in 12: await get_tree().process_frame
func _ready() -> void:
	OS.set_environment("OH_CHECK", "1"); Prefs.read(); Prefs.save_off = true; m = load("res://ui/main.tscn").instantiate(); add_child(m)
	while not m.show_car: await get_tree().process_frame
	Wallet.owned = Garage.SPECS.keys(); Wallet.loaded = true; Prefs.d.car = "carens"; Prefs.d.traffic = 3; m._menu()
	await press("جولة حرة"); ok("roam opens its rules", m.page_name == "solo" and m.rules_for == "roam"); await back(); ok("roam back to the main menu", m.page_name == "main")
	await press("الجراج"); ok("garage", m.page_name == "garage"); await press("الورشة"); ok("workshop from the garage", m.page_name == "workshop"); await back(); ok("workshop back to the garage", m.page_name == "garage")
	await press("افتح الأبواب"); ok("open car", m.page_name == "service"); await back(); ok("open car back to the garage", m.page_name == "garage")
	await press("الشكل والنمرة"); ok("looks", m.page_name == "mods"); await back(); ok("looks back", m.page_name == "garage"); await back(); ok("garage back", m.page_name == "main")
	await press("عالم أكتوبر"); ok("world", m.page_name == "club"); await press("طريق البطل"); ok("champion page", m.page_name == "club" and m._tiles().is_empty()); await press("ورشة التعديل"); ok("its workshop", m.page_name == "workshop"); await back(); ok("back to the champion page", m.page_name == "club" and m._tiles().is_empty()); await back(); ok("back to the world", m._tiles().size() == 3)
	await press("معالم المدينة"); ok("places", m.page_name == "visits"); await back(); ok("places back", m.page_name == "club"); await back(); ok("world back", m.page_name == "main")
	await press("جولة حرة"); await press("انطلق"); while not m.race: await get_tree().process_frame
	for i in 60: await get_tree().process_frame
	ok("roam drives", m.race != null); await m._quit_race(); ok("and ends in the main menu", m.page_name == "main"); print("WAYS bad=", bad); get_tree().quit()
