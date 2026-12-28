extends Node3D
func _ready():
	Prefs.read()
	get_viewport().msaa_3d=Viewport.MSAA_4X
	Prefs.save_off=true
	var bay=preload("res://visual/bay.gd").new()
	add_child(bay)
	var font:=FontVariation.new()
	font.base_font=load("res://assets/fonts/Cairo.ttf")
	bay.build(font)
	var cam:=Camera3D.new()
	add_child(cam)
	cam.environment=bay.env
	cam.make_current()
	var out:=OS.get_environment("OUT")
	for id in ["cerato","carens"]:
		var mo=Car.model(id,Garage.PAINTS[0],.03)
		add_child(mo.node)
		preload("res://visual/kia.gd").showroom(mo.node,id)
		for mat in mo.mats:
			if mat.get_meta("kind","") in ["paint","glass"]: mat.set_shader_parameter("studio",true)
			if mat.get_meta("kind","")=="glass": mat.set_shader_parameter("alpha",.51)
		for p in [["",Vector3(-4.65,1.35,-4.96),34],["-rear",Vector3(4.6,1.51,-5.3),31],["-front",Vector3(0,.78,-7),22],["-back",Vector3(0,.78,-7),22],["-side",Vector3(-6.4,.96,0),26],["-brake",Vector3(0,.78,-7),22]]:
			mo.node.rotation.y=PI if p[0] in ["-rear","-back","-brake"] else 0.
			if p[0]=="-brake":
				for lamp in mo.brake: lamp.set_shader_parameter("light",2.8)
			cam.fov=p[2]
			cam.position=p[1]
			cam.look_at(Vector3(0,.78,0))
			for j in 10: await get_tree().process_frame
			RenderingServer.force_draw(false)
			var im=get_viewport().get_texture().get_image()
			im.save_jpg(out+"/"+id+p[0]+".jpg",.97)
			im.resize(800,450,Image.INTERPOLATE_LANCZOS)
			im.save_jpg(out+"/"+id+p[0]+"-sm.jpg",.95)
		mo.node.queue_free()
	get_tree().quit()
