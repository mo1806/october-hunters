extends SceneTree
# Export triangle soup once for dev/fit_sections.py. Positions in metres, car-local.
func _initialize():
	var data={}
	var path=OS.get_environment("FIT_DIR")
	assert(path!="")
	for id in Garage.SPECS:
		var n=Car.model(id,Color.WHITE).node
		var m=n.get_node("Body")
		var f=FileAccess.open(path+"/"+id+".bin",FileAccess.WRITE)
		f.store_buffer((m.transform*m.mesh.get_faces()).to_byte_array())
		f.close()
		var size=n.get_meta("size")
		var axles=[]
		for i in 4:
			var w=n.get_meta("wheels")[i]
			var t=n.get_node(["FL","FR","RL","RR"][i])
			var b=t.get_aabb()
			axles.append([w[0].x,w[0].y,w[0].z,w[1],b.size.x,b.get_center().x])
		data[id]={"size":[size.x,size.y,size.z],"axles":axles}
		n.free()
	FileAccess.open(path+"/cars.json",FileAccess.WRITE).store_string(JSON.stringify(data))
	quit()
