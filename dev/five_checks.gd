extends Node3D
var bad := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		bad += 1
		push_error(label)

func _ready() -> void:
	Prefs.save_off = true
	Prefs.d.quality = 1
	var piece := preload("res://world/corridor.gd").new()
	add_child(piece)
	piece._plain_panels([[0,0],[60,0],[60,20],[20,20],[20,40],[0,40]], 15.0)
	check(piece.near_panels.is_empty(), "exclude concave footprints")
	piece._plain_panels([[0,0],[60,0],[60,40],[0,40]], 15.0)
	check(piece.update_panels(Vector3.ZERO), "enable nearby wall panels")
	check(not piece.update_panels(Vector3(900,0,900)), "open road bypass")
	piece.free()
	var bank := Weather.LampBank.new()
	add_child(bank)
	for i in 100: bank.add_pole(Vector3(i * 40.0, 0, 0))
	bank.sync(PackedVector3Array([Vector3.ZERO, Vector3(3500, 0, 0)]))
	var lamps := bank.find_children("*", "SpotLight3D", true, false)
	print("INITIAL LIGHTS ", lamps.size(), " of 100")
	check(lamps.size() < 40, "skip distant lamps")
	for pos in [0, 23, 52, 100, 320, 1200, 3800, 0]:
		bank.sync(PackedVector3Array([Vector3(pos, 0, 0), Vector3(3500, 0, 0)]))
		var active := {}
		for light in bank.find_children("*", "SpotLight3D", true, false):
			if light.is_visible_in_tree(): active[roundi(light.global_position.x)] = true
		for i in 100:
			if absf(i * 40 - pos) < 135 or absf(i * 40 - 3500) < 135:
				check(active.has(i * 40), "lamp missing during fade")
	var first_count := bank.get_child_count()
	bank.sync(PackedVector3Array([Vector3(1200, 0, 0), Vector3(3500, 0, 0)]))
	check(first_count == bank.get_child_count(), "reuse lamp cells")
	bank.free()
	var car := Car.new()
	var rear := Rear.new(car)
	add_child(rear)
	rear.set_process(false)
	rear.sun = DirectionalLight3D.new()
	rear.bare = DirectionalLight3D.new()
	add_child(rear.sun)
	add_child(rear.bare)
	rear.sun.light_energy = 4.0
	rear.wanted = false
	rear._process(0.1)
	check(rear.bare.light_energy == 1.0, "idle mirror")
	car.process_mode = PROCESS_MODE_DISABLED
	add_child(car)
	car.size = Vector3(2, 1.5, 4)
	rear.wanted = true
	rear._process(0.1)
	check(rear.bare.light_energy == 4.0 and rear.render_target_update_mode == SubViewport.UPDATE_ONCE, "sync on mirror draw")
	rear.free()
	car.free()
	var tr := Traffic.new()
	tr.set_physics_process(false)
	add_child(tr)
	var npc := Npc.new()
	npc.process_mode = PROCESS_MODE_DISABLED
	add_child(npc)
	tr.racer_positions = PackedVector3Array([Vector3.ZERO, Vector3(800,0,0)])
	Traffic.reach = 1.0
	for x in [0, 219, 220, 400, 580, 581, 800]:
		npc.position = Vector3(x,0,0)
		check(tr._away(npc) == (mini(x, 800-x) ** 2 >= 48000), "traffic threshold")
	tr.free()
	npc.free()
	add_child(Camera3D.new())
	var fx := Node3D.new()
	add_child(fx)
	for i in 4: Fx.splash(fx, Vector3(i, 0, -5), Color.RED)
	check(fx.get_child_count() == 4, "no live burst replaced")
	var first := fx.get_child(0)
	for frame in 180:
		await get_tree().process_frame
		if not first.visible: break
	check(not first.visible, "finished burst released")
	var count := fx.get_child_count()
	Fx.splash(fx, Vector3(0, 1, -5), Color.RED)
	check(first.visible and first.global_position == Vector3(0, 1, -5) and fx.get_child_count() == count, "reuse finished burst")
	print("FIVE CHECKS bad=", bad)
	get_tree().quit(int(bad != 0))
