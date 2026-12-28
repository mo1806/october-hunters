extends SceneTree
func _initialize():
	for id in Garage.SPECS:
		var mo=Car.model(id,Color.WHITE)
		var n=mo.node
		var marks=[]
		for w in n.get_meta("wheels"):
			marks.append("%.4f/%.4f" % [w[0].y,w[1]])
		var shape=[]
		for key in ["FL","FR","RL","RR"]:
			var wheel=n.get_node_or_null(key)
			if wheel: shape.append("%.3f" % (wheel.position.y+wheel.get_aabb().position.y))
		print(id," ",marks," ",shape," lamps ",mo.brake.size()," ",n.get_meta("size"))
		n.free()
	quit()
