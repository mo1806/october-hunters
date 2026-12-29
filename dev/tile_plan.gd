extends Node
# Layout of the pages with tiles without a window: --headless res://dev/tile_plan.tscn [-- --phone]
func _ready() -> void:
	OS.set_environment("OH_CHECK", "1"); Prefs.read(); Prefs.save_off = true; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m)
	while not m.show_car: await get_tree().process_frame
	var bad := 0
	for z in [Vector2i(1920, 1080), Vector2i(1728, 1080), Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(1024, 768)]:
		get_window().size = z
		for go: Callable in [m._menu, m._friends, m._choose.bind("solo"), m.club.home]:
			await go.call(); for i in 40: await get_tree().process_frame
			var full := get_viewport().get_visible_rect(); var l: Array = m.page.find_children("*", "Button", true, false).filter(func(c): return c.is_visible_in_tree())
			print(z, " ", full.size, " ", m.page_name, " buttons ", l.size(), " focus ", get_viewport().gui_get_focus_owner())
			for b: Button in l:
				var r := b.get_global_rect()
				if not full.grow(1).encloses(r): bad += 1; print("BAD edge ", b.text, r)
				if b.get_theme_font("font").get_string_size(b.text, 0, -1, b.get_theme_font_size("font_size")).x > r.size.x - 20: bad += 1; print("BAD cut ", b.text)
				for t in b.find_children("*", "Label", true, false): if t.get_minimum_size().y > r.size.y or t.get_theme_font("font").get_string_size(t.text, 0, -1, t.get_theme_font_size("font_size")).x > t.size.x + 1: bad += 1; print("BAD words cut ", t.text, t.size)
				for c: Button in l: if c != b and r.grow(-2).intersects(c.get_global_rect()): bad += 1; print("BAD over ", b.text, " ", c.text)
	print("PLAN bad=", bad); get_tree().quit()
