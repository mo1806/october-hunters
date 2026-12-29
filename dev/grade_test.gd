extends Node
# The five levels survive saving, and settings from before (three levels, no edge) stay what they were. Headless; use a HOME of its own.
func _ready() -> void:
	var bad := 0
	for g in 5:
		Prefs.set_grade(g); Prefs.d.picked = true; var c := ConfigFile.new()
		for k in Prefs.d: c.set_value("s", k, Prefs.d[k])
		c.save(Prefs.FILE); Prefs.set_grade(2); Prefs.read(); bad += int(Prefs.grade() != g); print("GRADE ", g, " -> ", Prefs.grade(), " quality ", Prefs.d.quality, " edge ", Prefs.d.edge)
	for q in 3:
		var c := ConfigFile.new(); c.set_value("s", "v", 2); c.set_value("s", "quality", q); c.save(Prefs.FILE); Prefs.d.edge = 0; Prefs.read(); bad += int(Prefs.grade() != q + 1); print("OLD ", q, " -> ", Prefs.LEVELS[Prefs.grade()])
	print("GRADE bad=", bad); get_tree().quit()
