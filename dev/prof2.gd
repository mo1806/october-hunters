extends Node3D
# Whole cost of a step of the race, headless, with parts stopped one at a time.
func ms(n := 150) -> float:
	for i in 5: await get_tree().physics_frame
	var t := Time.get_ticks_usec()
	for i in n: await get_tree().physics_frame
	return (Time.get_ticks_usec() - t) / 1000.0 / n
func _ready() -> void:
	seed(7); var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w)
	while (await w.built) < 1.0: pass
	for i in 10: await get_tree().process_frame
	print("STEP empty world %.2f" % await ms())
	AudioServer.add_bus(); AudioServer.set_bus_name(1, "Cars"); var ids := Garage.SPECS.keys(); var list := []
	for i in 6: list.append({"name": "R%d" % i, "human": i == 0, "car": ids[i], "paint": i, "mate": true})
	var r := Race.new(); add_child(r); r.setup(w, {"seed": 7, "traffic": 120, "auto": true}, list); r.start()
	while r.clock < 8: await get_tree().physics_frame
	var base := await ms(); print("STEP all %.2f   active bodies %d pairs %d nodes %d" % [base, Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS), Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	var cnt := func(n: Node) -> int: return n.find_children("*", "", true, false).size()
	print("STEP nodes: world %d race %d traffic %d (one %d) racer0 %d racer1 %d items %d" % [cnt.call(w), cnt.call(r), cnt.call(r.traffic), cnt.call(r.traffic.cars[0]), cnt.call(r.racers[0].car), cnt.call(r.racers[1].car), cnt.call(r.items)])
	for q in r.racers[1].car.get_children(): print("STEP   car child %s %d vis %s" % [q.name, cnt.call(q), q.visible if q is Node3D else "-"])
	for q in r.traffic.cars[0].get_children(): print("STEP   npc child %s %s %d" % [q.name, q.get_class(), cnt.call(q)])
	var people := r.find_children("*", "", true, false).filter(func(n): return n is Person); for p in people: p.set_process(false); p.set_physics_process(false)
	print("STEP people still (%d) %.2f" % [people.size(), await ms()]); for p in people: p.set_process(true)
	for v in r.huds.values(): v.set_process(false); v.visible = false
	print("STEP no hud %.2f" % await ms())
	for v in r.voices.values(): v.set_process(false)
	print("STEP no voices %.2f" % await ms())
	for n in r.traffic.cars: n.set_process(false)
	print("STEP npc process off %.2f" % await ms())
	PhysicsServer3D.set_active(false); print("STEP physics engine off %.2f" % await ms()); PhysicsServer3D.set_active(true)
	r.traffic.set_physics_process(false); print("STEP traffic brain off %.2f" % await ms())
	for q in r.racers.slice(0): if q.brain: q.brain.set_physics_process(false)
	print("STEP rivals brain off %.2f" % await ms())
	for q in r.racers: q.car.set_physics_process(false)
	print("STEP car scripts off %.2f" % await ms())
	var on := {}
	for n in r.find_children("*", "", true, false):
		if (n.is_processing() or n.is_physics_processing() or n.is_processing_internal() or n.is_physics_processing_internal()) and n.can_process(): var k: String = n.get_script().resource_path.get_file() if n.get_script() else n.get_class(); on[k] = on.get(k, []) + [n]
	for k in on: print("STEP left running: %s x%d  p%s ph%s in%s" % [k, on[k].size(), on[k][0].is_processing(), on[k][0].is_physics_processing(), on[k][0].is_processing_internal()])
	var last := await ms(); r.set_physics_process(false); r.set_process(false); var now := await ms(); print("STEP race script saves %.2f" % (last - now)); last = now
	for k in on.keys().filter(func(x): return x != "AudioStreamPlayer3D" and x != "Skeleton3D"):
		for n in on[k]: n.set_process(false); n.set_physics_process(false); n.set_process_internal(false); n.set_physics_process_internal(false)
		now = await ms(); print("STEP %s saves %.2f" % [k, last - now]); last = now
	for q in r.racers: q.car.visible = false
	now = await ms(); print("STEP racers hidden saves %.2f" % (last - now)); last = now
	r.traffic.visible = false; now = await ms(); print("STEP traffic hidden saves %.2f" % (last - now)); last = now
	PhysicsServer3D.set_active(false); now = await ms(); print("STEP engine saves %.2f, left %.2f" % [last - now, now])
	r.process_mode = PROCESS_MODE_DISABLED; print("STEP race off %.2f" % await ms()); r.queue_free(); print("STEP race gone %.2f" % await ms()); get_tree().quit()
