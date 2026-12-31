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
	for q in [["العب لوحدك", "solo", "main"], ["جولة حرة", "roam", "main"], ["شاشة مقسومة", "split", "friends"], ["إنتوا الاتنين في عربية", "crew", "friends"], ["سباق أونلاين", "net", "friends"]]:
		for w in 2:
			if q[2] == "friends": await press("العب مع صحابك")
			await press(q[0]); ok(q[1] + " asks how to drive", m.page_name == "way" and m._tiles().size() == 2); await press(["أركيد", "واقعية"][w])
			if q[1] in ["solo", "split", "crew"]:
				ok(q[1] + " asks what to play", m.page_name == "kind" and m._tiles().size() == m._kinds(q[1]).size()); await press("مطاردة"); ok("the chase is taken", Prefs.d.kind == 3)
			ok("%s takes way %d" % [q[1], w], Prefs.d.handling == w and (m.page_name == "lobby" if q[1] == "net" else m.page_name == "solo" and m.rules_for == q[1]))
			if q[1] != "net": var rows: Array = m.page.find_children("*", "PanelContainer", true, false).filter(func(x): return x.has_method("to") and "تكسير" in x.name_l.text); ok("breaking is only offered in realistic", rows.size() == w); await back()
			if q[1] in ["solo", "split", "crew"]: ok("back to what is played", m.page_name == "kind" and m.get_viewport().gui_get_focus_owner() == m._tiles()[3]); await back()
			if q[1] != "net": ok("back to the choice, on what was taken", m.page_name == "way" and m.get_viewport().gui_get_focus_owner() == m._tiles()[w])
			await back(); ok("and back to " + q[2], m.page_name == q[2]); m._menu()
	m.club.start_event(); ok("champion asks too", m.page_name == "way"); await press("واقعية"); ok("champion rules", m.rules_for == "career" and m.page_name == "solo"); m._menu()
	await press("جولة حرة"); await press("أركيد"); ok("roam opens its rules", m.page_name == "solo" and m.rules_for == "roam"); await back(); await back(); ok("roam back to the main menu", m.page_name == "main")
	await press("الجراج"); ok("garage", m.page_name == "garage"); await press("الورشة"); ok("workshop from the garage", m.page_name == "workshop"); await back(); ok("workshop back to the garage", m.page_name == "garage")
	await press("افتح الأبواب"); ok("open car", m.page_name == "service"); await back(); ok("open car back to the garage", m.page_name == "garage")
	await press("الشكل والنمرة"); ok("looks", m.page_name == "mods"); await back(); ok("looks back", m.page_name == "garage"); await back(); ok("garage back", m.page_name == "main")
	await press("عالم أكتوبر"); ok("world", m.page_name == "club"); await press("طريق البطل"); ok("champion page", m.page_name == "club" and m._tiles().is_empty()); await press("ورشة التعديل"); ok("its workshop", m.page_name == "workshop"); await back(); ok("back to the champion page", m.page_name == "club" and m._tiles().is_empty()); await back(); ok("back to the world", m._tiles().size() == 3)
	await press("معالم المدينة"); ok("places", m.page_name == "visits"); await back(); ok("places back", m.page_name == "club"); await back(); ok("world back", m.page_name == "main")
	await press("جولة حرة"); await press("واقعية"); await press("انطلق"); while not m.race: await get_tree().process_frame
	for i in 60: await get_tree().process_frame
	ok("roam drives, realistic", m.race != null and not m.race.racers[0].car.easy); await m._quit_race(); ok("and ends in the main menu", m.page_name == "main"); print("WAYS bad=", bad); get_tree().quit()
