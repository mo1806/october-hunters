extends Node
var out:=OS.get_environment("OUT")
var full:=OS.get_environment("RENDER")=="1"
var frames:=[.98,2.19,2.59,3.75,4.95,6.28,6.9,7.6,8.12,8.5,9.64,10.7,11.34,12.3,13.05,13.77,14.18,14.53,15.49,15.92,16.8,18.8]
func _process(_d):
	if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
func _ready():
	if out.is_empty(): get_tree().quit(1); return
	seed(525)
	Prefs.save_off=true
	var m=load("res://ui/main.tscn").instantiate()
	add_child(m)
	Prefs.d.vsync=false
	while not m.show_car: await get_tree().process_frame
	for j in 4: await get_tree().process_frame
	m._intro()
	var film=m.film
	film.manual=true
	film.song.stop()
	var vp=get_viewport()
	vp.scaling_3d_scale=1.
	vp.use_taa=false
	vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
	vp.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	for k in (1200 if full else frames.size()):
		var s=k/60. if full else frames[k]
		film.seek(s)
		for j in (1 if full else 5): await get_tree().process_frame
		RenderingServer.force_draw(false)
		var im=vp.get_texture().get_image()
		if not full: im.resize(640,360,Image.INTERPOLATE_LANCZOS)
		var err=im.save_jpg(out+"/%04d.jpg"%k,.97 if full else .92)
		if err!=OK: get_tree().quit(2); return
		if not full or k%60==0: print("FRAME ",k," ",s," ",im.get_size())
	film.manual=false
	film.end()
	for i in 4: await get_tree().process_frame
	print("MENU ",m.page_name," ",m.show_car.visible," ",m.cam.environment," ",m.world.showcase)
	m._intro()
	m.film.seek(1.)
	var e=InputEventKey.new()
	e.keycode=KEY_ESCAPE
	e.pressed=true
	m.film._input(e)
	await get_tree().process_frame
	print("REPLAY / SKIP ",m.page_name," ",m.show_car.visible," ",m.music.stream_paused)
	m._close_lab()
