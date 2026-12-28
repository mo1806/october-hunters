extends Node
# Backdrops for the menu design: the real cars on the real road, from the angles the new menu will use.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080); Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; Prefs.d.quality = 2
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w); while await w.built < 1.0: pass
	Prefs.apply(w, get_viewport()); var cam := Camera3D.new(); add_child(cam); cam.far = 5000; cam.make_current()
	# [name, car, paint, camera from the car (right, up, front), look at, fov]
	for q in [["main", "evo9", 0, Vector3(-3.6, 0.75, 5.2), Vector3(0.9, 0.75, 0), 40.0], ["garage", "etalon", 1, Vector3(-4.6, 1.15, 4.2), Vector3(0.2, 0.55, 0), 38.0], ["lobby", "e36", 3, Vector3(3.2, 1.0, 6.4), Vector3(-1.0, 0.8, 0), 44.0]]:
		var id: String = q[1] if Garage.SPECS.has(q[1]) else Garage.SPECS.keys()[1]; var mo := Car.model(id, Garage.PAINTS[q[2]], 0.03); var n: Node3D = mo.node; w.add_child(n); Car.people(n, id, "sport", "hoodie")
		n.global_transform = w.lane_frame(1205.0, -1.8); n.position.y = 0.10; var b := n.global_transform
		cam.global_position = b * Vector3(q[3].x, q[3].y, -q[3].z); cam.look_at(b * q[4]); cam.fov = q[5]
		for i in 50: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://menu_%s.png" % q[0]); print("bg ", q[0], " ", id); n.queue_free()
	get_tree().quit()
