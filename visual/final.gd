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
	if OS.get_environment("OH_CHECK")!="1" or dest=="":
		get_tree().quit(2)
		return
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
	m._process(0)
	var c=m.club
	c.profile={"cash":1600,"xp":0,"wins":0,"events":0,"id":"aveo","cars":{"aveo":84},"parts":{}}
	m.set_process(false)
	m.best=true
	m.spin=0
	m.eye[2]=0.
	m._process(0)
	get_viewport().scaling_3d_scale=1.

	await shot("menu",8)
	c.home()
	await shot("club",6)
	c.career()
	await shot("career",6)
	c.market()
	await shot("market",4)
	c.tune(true)
	await shot("tune",4)
	c.home()
	c.service()
	await shot("closed",24)
	var k=m.show_car.get_node("Service")
	for i in [0,1,2,3]:
		k.toggle(i)
		await get_tree().create_timer(.72).timeout
		await shot("view"+str(i),8)
	c.home()
	c.meet()
	await shot("parking",12)
	var guest=preload("res://visual/meet.gd").new()
	guest.mine={"name":"اختبار","car":"e36","paint":3}
	c.room.open("")
	guest.open("127.0.0.1")
	for i in 35:
		guest.tick(.12)
		c.refresh(.12)
		await get_tree().process_frame
	print("LAN ",guest.cars()," host ",c.room.cars())
	assert(guest.cars().size()==2)
	await shot("friends",10)
	guest.close()
	c.close_meet()
	for i in 4:
		c.visit(i)
		await shot("spot"+str(i),10)
		if i==1:
			Weather.apply(m.world,1)
			await shot("night",15)
			Weather.apply(m.world,5)
	c.home()
	m.set_process(true)
	c.launch(false,false)
	while not m.race: await get_tree().process_frame
	for j in 12: await get_tree().process_frame
	m.race.count=.07
	var r=m.race.racers[0]
	r.car.put(m.race.lane.frame(7066,-1.8),30.)
	await shot("drive",38)
	var bus=Npc.new()
	var traffic=m.race.traffic
	traffic.add_child(bus)
	bus.setup("hiace",Color.WHITE,907)
	bus.enter(m.race.lane,0,0,r.s+12.)
	bus.v=0
	bus.stop_in=-.1
	traffic._think(bus,[bus],0,.03)
	assert(bus.unloading)
	print("BUS TEST ",traffic.get_children().filter(func(p): return p is Person).size())
	bus.queue_free()
	c.photo()
	await shot("photo",4)
	c.capture()
	c.leave_photo()
	for v in [23.,51.]:
		m.race.clock=v
		await get_tree().process_frame
		await get_tree().process_frame
	m.race.clock=80.
	await get_tree().create_timer(5.1).timeout
	print("CINEMA ",Weather.kind," ",m.race.drive.env.ssr_enabled," ",m.race.drive.env.volumetric_fog_enabled)
	await shot("rain",15)
	m._pause()
	c.map_page()
	await shot("travel",5)
	await c.jump(9650.)
	await shot("jump",15)
	m._quit_race()
	await get_tree().process_frame
	c.launch(true,false)
	while not m.race: await get_tree().process_frame
	for j in 12: await get_tree().process_frame
	m.race.count=.07
	await shot("event",32)
	m.race.racers[0].car.put(m.race.lane.frame(m.race.FINISH-1,-1.8),25.)
	m.race.racers[0].s=m.race.FINISH-1
	await get_tree().create_timer(3.55).timeout
	await shot("result",20)
	m._quit_race()
	await shot("paid",5)
	c.home()
	m._close_lab()
