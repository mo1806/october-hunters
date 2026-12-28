extends Node
var m:Node
var dest:=OS.get_environment("OUT")
func shot(id:String,n:=55):
	for f in n: await get_tree().process_frame
	var t:=Time.get_ticks_usec()
	for f in 25: await get_tree().process_frame
	print("SHOT ",id," ms ",(Time.get_ticks_usec()-t)/25000.0," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," scale ",get_viewport().scaling_3d_scale)
	RenderingServer.force_draw(false)
	var im:=get_viewport().get_texture().get_image()
	im.save_jpg(dest+"/"+id+".jpg",0.96)
	im.resize(860,484,Image.INTERPOLATE_LANCZOS)
	im.save_jpg(dest+"/"+id+"-sm.jpg",0.93)
func _process(_delta):
	if not DisplayServer.window_can_draw():
		RenderingServer.force_draw(false)
func _ready():
	seed(2026)
	Prefs.save_off=true
	m=load("res://ui/main.tscn").instantiate()
	add_child(m)
	Prefs.d.full=false
	Prefs.d.vsync=false
	Prefs.d.quality=1
	Prefs.d.name="صقر 26"
	Wallet.coins=12500
	Wallet.owned=Garage.SPECS.keys()
	Prefs.d.car="evo9"
	Prefs.d.paint=0
	while not m.show_car: await get_tree().process_frame
	for f in 6: await get_tree().process_frame
	m.set_process(false)
	m.spin=0
	m.eye[2]=0.0
	m._process(0.0)
	await shot("menu",80)
	m._garage(m._menu)
	m.eye[2]=0.0
	m._process(0.0)
	await shot("garage")
	m.ui.visible=false
	await shot("studio",12)
	m._menu()
	m._process(0.0)
	m.show_car.hide()
	m.cam.attributes=null
	Prefs.apply(m.world,get_viewport(),false)
	var group:=Node3D.new()
	m.world.add_child(group)
	for q in [["evo9",0,0,-1.8],["w124",1,16,1.8],["x5m",2,31,-5.4],["aveo",1,54,-1.8],["logan",5,75,5.4]]:
		var a=Car.model(q[0],Garage.PAINTS[q[1]],0.07)
		var c=a.node
		group.add_child(c)
		Car.fit(c,a.mats,Garage.trim({}))
		Car.people(c,"sport","")
		c.transform=m.world.lane_frame(7205.2+q[2],q[3])
		c.position.y+=0.1
	var b:Transform3D=m.world.lane_frame(7205.2,-1.8)
	for r in [["drive",Vector3(0,2.28,6.8),Vector3(0,1.48,-12),57],["detail",Vector3(-3.85,1.12,-4.25),Vector3(0,0.76,-0.05),37],["road",Vector3(0,1.42,-3.0),Vector3(0,2.6,-45),57]]:
		m.cam.fov=r[3]
		m.cam.position=b*r[1]
		m.cam.look_at(b*r[2])
		await shot(r[0])
	group.queue_free()
	m.ui.visible=true
	m.show_car.show()
	m.set_process(true)
	m._tour(true)
	var t:=Time.get_ticks_msec()
	var n:=0
	var taken:=false
	while m.race and m.race.state != "done" and Time.get_ticks_msec()-t < 48000:
		await get_tree().process_frame
		n+=1
		if not taken and m.race.racers[0].s > 7150:
			taken=true
			await shot("race",0)
	if m.race: print("TOUR ",m.race.state," s ",m.race.racers[0].s," frames ",n," elapsed ",Time.get_ticks_msec()-t)
	await shot("end",8)
	m._quit_race()
	for f in 15: await get_tree().process_frame
	print("BACK ",m.page_name," ",m.cam.current," ",m.show_car != null)
	m._garage(m._menu)
	m._mods("evo9",m._menu)
	for f in 14: await get_tree().process_frame
	m._plate("evo9",m._menu)
	for f in 12: await get_tree().process_frame
	m._menu()
	for i in [1,2,3,4,0,5]:
		Weather.apply(m.world,i)
		for f in 6: await get_tree().process_frame
	print("WEATHER ",Weather.kind," BAY ",m.inside," CAMERA ",m.cam.far)
	m.queue_free()
	for f in 5: await get_tree().process_frame
	get_tree().quit()
