extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var c=Car.model("evo9",Color.WHITE).node
	root.add_child(c)
	var cam=Camera3D.new()
	root.add_child(cam)
	var kit=preload("res://visual/service.gd").new()
	c.add_child(kit)
	kit.build(c,cam)
	for h in kit.hinges:
		var mesh=h.get_child(0).mesh
		var count=0
		for j in mesh.get_surface_count(): count+=mesh.surface_get_array_index_len(j)
		print(h.position," ",count)
	for i in 4: kit.toggle(i)
	quit()
