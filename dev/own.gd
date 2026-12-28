extends Node3D
# What a racer throws must touch the others and never the thrower.
func _ready() -> void:
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w); while await w.built < 1.0: pass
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
	for k in ["egg", "tomato", "flour", "melon"]:
		for who in 2:
			var v: Racer = r.racers[who]; v.immune = 0; v.fx.clear(); r.items.hurt(v, k, r.racers[0]); var hit: bool = v.fx.size() > 0; var ok := hit == (who == 1); bad += int(not ok); print("%s %s: %s %s" % [k, "thrower" if who == 0 else "other", "hit" if hit else "untouched", "ok" if ok else "WRONG"])
	for k in ["egg", "melon", "nails"]:   # a shield stops exactly one hit
		var v: Racer = r.racers[1]; v.immune = 0; v.fx.clear(); r.items.raise_shield(v); r.items.hurt(v, k, r.racers[0]); var one: bool = v.fx.is_empty(); v.immune = 0; r.items.hurt(v, k, r.racers[0]); var two: bool = v.fx.size() > 0; bad += int(not (one and two)); print("shield against %s: stopped %s, second one lands %s" % [k, one, two])
	print("OWN bad %d" % bad); get_tree().quit()
