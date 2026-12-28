extends Node3D
# The rule "things to throw": with it off there are no boxes, no passes give anything, no rival throws, no buttons on the glass.
func _ready() -> void:
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w)
	while (await w.built) < 1.0: pass
	var bad := 0
	for on in [true, false]:
		var list := []
		for i in 4: list.append({"name": "R%d" % i, "human": i == 0, "car": ["evo9", "sunny17", "jact5", "carens"][i], "paint": i})
		var r := Race.new(); add_child(r); r.setup(w, {"seed": 7, "traffic": 20, "auto": true, "throws": on}, list); r.start()
		for q in r.racers: r.items.give(q)
		var held := r.racers.filter(func(q): return q.item != "").size(); var t := Touch.new(); add_child(t); t.size = Vector2(1280, 576); var k: Dictionary = t.spots(); var flew := 0; var f := 0
		while f < 900:
			await get_tree().physics_frame; f += 1; flew = maxi(flew, r.items.shots.size())
		var ok: bool = (r.items.boxes.size() > 0 and held == 4 and k.has("fwd")) if on else (r.items.boxes.is_empty() and held == 0 and flew == 0 and not k.has("fwd") and not k.has("back") and r.racers.all(func(q): return q.item == ""))
		print("THROWS ", on, " boxes ", r.items.boxes.size(), " held ", held, " flew ", flew, " buttons ", k.has("fwd"), " ok ", ok); bad += int(not ok); t.queue_free(); r.queue_free(); await get_tree().process_frame
	print("THROWS bad ", bad); get_tree().quit()
