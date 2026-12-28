extends Node
var w
var cam:=Camera3D.new()
var out=OS.get_environment("OUT")
var sheet:=Image.create(1280,900,false,Image.FORMAT_RGB8)
var count=0
func _process(_delta):
	if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
func shot(key,pos,aim,fov=52.):
	cam.fov=fov
	cam.look_at_from_position(pos,aim)
	for i in 4: await get_tree().process_frame
	RenderingServer.force_draw(false)
	var im=get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_jpg(out+"/"+key+".jpg",.93)
	im.resize(320,180,Image.INTERPOLATE_LANCZOS)
	sheet.blit_rect(im,Rect2i(0,0,320,180),Vector2i((count%4)*320,(count%20/4)*180))
	print(count," ",key)
	count+=1
	if count%20==0:
		sheet.save_jpg(out+"/sheet"+str(count/20)+".jpg",.94)
		sheet.fill(Color.BLACK)
func _ready():
	if out=="": get_tree().quit(2);return
	Prefs.read()
	Prefs.save_off=true
	Prefs.d.quality=1
	w=load("res://world/corridor.tscn").instantiate()
	w.game=true
	add_child(w)
	while not w.pieces.has(2): await get_tree().process_frame
	w.showcase=true
	w.hold=true
	Prefs.apply(w,get_viewport())
	add_child(cam)
	cam.far=5000
	cam.make_current()
	Weather.apply(w,0)
	get_viewport().scaling_3d_scale=1.
	for char_ in OS.get_environment("PIECES"):
		var k=int(char_)
		w.wanted.assign([k])
		w._start()
		while not w.pieces.has(k):
			await get_tree().process_frame
			w._step(true)
		var piece=w.pieces[k]
		var plots=piece.P.places+piece.P.known
		for j in plots.size():
			var q=plots[j]
			if not q.has("w") and q.name in ["أركان بلازا","هايبر وان","موبيل · أون ذا رن","مول العرب"]: continue
			var t=piece.global_transform*Places.frame(piece,q)
			var width=q.get("w",65.)
			var h=q.get("h",16.)
			var eye=t*Vector3(-width*.24,2.4+h*.18,clampf(width*.72+7.,18.,absf(q.off)*.86))
			if q.name=="جامعة ماست":eye=t*Vector3(10,5.3,42)
			if not q.has("w"):
				eye=t*Vector3(-26,20,minf(absf(q.off)-8.,130))
				if q.name=="كراون بلازا":eye=t*Vector3(87,26,24)
			await shot("%d_%02d_"%[k,j]+q.name,eye,t*Vector3(0,h*.48,0),55)
		if k==2:
			for q in preload("res://visual/club.gd").SPOTS:
				var t=piece.global_transform*piece.face(q[1],q[2],0,q[3])
				await shot("spot"+q[0],t*q[4],t*q[5],45)
		if k in [0,1,2]:
			for i in (30 if k!=2 else 6):
				var s=25.+100*i
				var o=piece.at(s,-1.8,1.6+piece.lift(s))
				var aim=piece.at(s+51,-1.8,2.1+piece.lift(s+51))
				await shot("drive%d_%04d"%[k,s],piece.to_global(o),piece.to_global(aim),67)
		w.pieces.erase(k)
		piece.queue_free()
		await get_tree().process_frame
	if count%20: sheet.save_jpg(out+"/sheet"+str(1+count/20)+".jpg",.94)
	get_tree().quit()
