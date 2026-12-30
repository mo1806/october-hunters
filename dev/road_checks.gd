extends SceneTree
# Run headless with --script res://dev/road_checks.gd.
var bad := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		bad += 1
		push_error(label)

func _init() -> void:
	var road = preload("res://world/whole.gd").road()
	var lane := Lane.make(road.rt, 4, 0.1, road.up)
	for at in lane.s:
		for epsilon in [-0.000001, 0.0, 0.000001]:
			var q: float = at + epsilon
			var i := clampi(int(q / lane.step), 0, lane.s.size() - 2)
			while i > 0 and lane.s[i] > q: i -= 1
			while i < lane.s.size() - 2 and lane.s[i+1] < q: i += 1
			check(i == lane.idx(q), "segment boundary")

	var race := Race.new()
	var items := race.items
	items.race = race
	for s in [100.0, 106.0, 315.0, 321.0, 2000.0]:
		var node := Node3D.new()
		items.add_child(node)
		items.box_s.append(s)
		items.boxes.append({"s":s, "off":1.8, "wait":0.0, "n":node})
	for s in [2000.0, 95.0, 100.0]:
		var racer := Racer.new()
		racer.local = false
		racer.s = s
		race.racers.append(racer)
	items._process(0.1)
	for i in items.boxes.size():
		check(is_equal_approx(items.boxes[i].n.rotation.y, 0.0 if i == 3 else 0.16), "overlap or gap")
	check(items.near_box(80.0, 1.8) and not items.near_box(10.0, 1.8), "pickup range")
	items.collected(0)
	items.collected(0)
	items.collected(1)
	items._process(3.5)
	check(not items.near_box(80.0, 1.8) and items.cooling.size() == 2, "duplicate pickup")
	race.racers.clear()
	items._process(3.5)
	check(items.near_box(80.0, 1.8) and items.cooling.is_empty(), "cooldown away from racers")
	items.free()
	race.traffic.free()
	race.free()
	print("ROAD CHECKS bad=", bad)
	quit(int(bad != 0))
