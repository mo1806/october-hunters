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
	Prefs.d.car="cerato"
	c.home()
	for i in 4:
		c.visit(i)
		await shot("spot"+str(i),8)
	Weather.apply(m.world,1)
	await shot("night",6)
	c.home()
	c.cinema=false
	c.roam()
	while not m.race or m.race.state!="go":await get_tree().process_frame
	assert(m.race.pit==null)
	await shot("roam",4)
	m._pause()
	await shot("pause",1)
	c.map_page()
	await shot("map",1)
	await c.jump(5050.)
	await shot("must",10)
	m._pause()
	await m.fuel.open()
	await shot("approach",1)
	while not m.fuel.ready_at_pump:await get_tree().process_frame
	await shot("ready",2)
	var initial=m.fuel.liters
	m.fuel.fill(10.)
	await shot("pumping",2)
	while m.fuel.duration>0: await get_tree().process_frame
	assert(absf(m.fuel.liters-initial-10.)<.001)
	print("added ",m.fuel.liters)
	m.fuel.fill(50.)
	while m.fuel.duration>0:await get_tree().process_frame
	await shot("full",3)
	m.fuel.leave()
	while m.fuel.active: await get_tree().process_frame
	print("resume ",m.fuel.liters," ",get_tree().paused," ",m.race.views.visible)
	assert(m.fuel.liters==50. and not get_tree().paused and m.race.views.visible)
	await shot("back",2)
	m._quit_race()
	m._close_lab()
