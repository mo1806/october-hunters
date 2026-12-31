extends Node3D
# The original BMW parts on the 340i and the M3, seen in the workshop. Pictures go to $OUT.
const C := preload("res://visual/custom.gd")
var m: Node
func shot(n: String) -> void:
	for i in 14: await get_tree().process_frame; if i > 9 and not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT") + "/bmw_%s.jpg" % n, 0.9)
func _ready() -> void:
	Prefs.save_off = true; Wallet.loaded = true; m = load("res://ui/main.tscn").instantiate(); add_child(m)
	while not m.show_car: await get_tree().process_frame
	Prefs.d.full = false; Prefs.apply(m.world, get_viewport()); DisplayServer.window_set_size(Vector2i(1280, 720)); get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); for i in 60: await get_tree().process_frame
	Wallet.owned = Garage.SPECS.keys()
	if OS.get_cmdline_user_args().has("air"):   # the page with the air suspension: without, with
		m.club.open_workshop("f80", false, func(): m._menu()); var p: Node
		for q in m.page.get_children(): if q.get_script() == preload("res://visual/workshop.gd"): p = q
		for i in 2: Wallet.coins = 90000; p.draft = C.normalize({"m_pipe": i * 2, "paint": 1}); p.switch(3); p.refresh(); p.view(0.58); p.angle = 0.58; await shot("pipes%d" % i)
		Wallet.coins = 90000; var j := 0
		for q in [[{"air": 1, "paint": 1, "rim": 1}, 2.6], [{"air": 1, "paint": 1, "off_f": 15, "off_r": 14, "lean_f": 7, "lean_r": 9}, 2.6], [{"low": 1, "paint": 1, "off_f": 5, "off_r": 6, "lean_f": 1, "lean_r": 1}, 2.6], [{"air": 1, "paint": 1, "off_f": 15, "off_r": 15, "lean_f": 9, "lean_r": 13}, 0.1]]:
			p.draft = C.normalize(q[0]); p.switch(9); p.refresh(); p.view(q[1]); p.angle = q[1]; p.zoom = 0.85; await shot("way%d" % j); j += 1
		print("DONE bad=0"); get_tree().quit(); return
	for id in ["f80", "f30"]:
		Prefs.d.car = id; Prefs.d.trims = {}; m.club.open_workshop(id, false, func(): m._mods(id, m._menu)); var w: Node
		for q in m.page.get_children(): if q.get_script() == preload("res://visual/workshop.gd"): w = q
		w.switch(7); var k := 0
		for q in [{}, {"m_front": 1, "m_rear": 1, "m_wing": 1, "m_hood": 1, "paint": 3}, {"m_front": 2, "m_rear": 2, "m_wing": 3, "m_eyes": 1, "paint": 4}, {"m_front": 3, "m_rear": 3, "m_wing": 2, "m_top": 1, "m_hood": 1, "m_col": 2, "paint": 3}, {"m_wing": 4, "m_top": 2, "m_col": 1, "m_eyes": 1, "paint": 2}, {"m_wing": 5, "paint": 13}, {"m_wing": 6, "paint": 5}]:
			if k > 4 and id == "f30": break
			w.draft = C.normalize(q); w.refresh()
			for v in [2.66, 0.58]: w.view(v); w.angle = v; await shot("%s_%d%s" % [id, k, "a" if v > 1 else "b"])
			k += 1
	print("DONE bad=0"); get_tree().quit()
