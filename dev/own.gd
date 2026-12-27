extends Node3D
# What a racer throws must touch the others and never the thrower.
func _ready() -> void:
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w); await w.built
	while w.get_child_count() < 200: await w.built
	var ids := Garage.SPECS.keys(); var list := []
	for i in 2: list.append({"name": "R%d" % i, "human": i == 0, "car": ids[i], "paint": i})
	AudioServer.add_bus(); AudioServer.set_bus_name(1, "Cars"); var r := Race.new(); add_child(r); r.setup(w, {"seed": 7, "traffic": 0, "auto": true}, list); r.start(); var bad := 0
	while r.clock < 4: await get_tree().physics_frame
	for k in ["oil", "nails", "water", "smoke"]:
		for who in 2:
			var a: Racer = r.racers[0]; var v: Racer = r.racers[who]; v.immune = 0; v.fx.clear(); r.items.slicks.clear()
			for i in 150:   # a puddle that stays under this car for 2.5 seconds
				r.items.slicks.clear(); r.items.lay(k, v.car.global_position, Vector2(v.s, v.off), a); await get_tree().physics_frame
				if v.fx.size(): break
			var hit: bool = v.fx.size() > 0; var ok := hit == (who == 1); bad += int(not ok); print("%s %s: %s %s" % [k, "thrower" if who == 0 else "other", "hit" if hit else "untouched", "ok" if ok else "WRONG"])
	for k in ["egg", "tomato"]:
		for who in 2:
			var v: Racer = r.racers[who]; v.immune = 0; v.fx.clear(); r.items.hurt(v, k, r.racers[0]); var hit: bool = v.fx.size() > 0; var ok := hit == (who == 1); bad += int(not ok); print("%s %s: %s %s" % [k, "thrower" if who == 0 else "other", "hit" if hit else "untouched", "ok" if ok else "WRONG"])
	print("OWN bad %d" % bad); get_tree().quit()
