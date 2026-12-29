extends "res://visual/isle.gd"
# Photo-guided facade studies. Each site is built in its own local coordinates.
var bronze:=Build.flat(Color("534334"),.32,.59)
var red:=Build.flat(Color("cc1830"),.29,.26)
var pearl:=Build.flat(Color("ece6d4"),.37,.2)
var gold:=Build.flat(Color("f2bc42"),.35)
var visitors:=[]
var floor_glass:=Build.shader("res://visual/atrium.gdshader",{})
func make(world):
	w=world
	if not w.W.has("isle_lights"): w.W.isle_lights=[]
	strip.emission_enabled=true
	strip.emission=Color("ffd79a")
	strip.emission_energy_multiplier=1.8
	for site in [mall,arkan,hyper,station]:
		site.call()
		for mat in surfaces: w.done(surfaces[mat],mat,480.,mat in [turf,stone,clay,pane,paving,floor_glass])
		surfaces.clear()
	w.W.visitors=w.W.get("visitors",[])+visitors   # the cafes have theirs already
	var bark=Build.shader("res://shaders/bark.gdshader",{"noise":w.noise})
	var leaf=Build.shader("res://shaders/leaf.gdshader",{})
	w.grove(w.whole(Build.palm(17,8.4),bark,leaf),w.whole(Build.palm(17,8.4,3),bark,leaf),palms,95,460,170)
	w.grove(w.whole(Build.tree(54,.19,Vector3(1.34,1.04,1.12),9,740,.17),bark,leaf),w.whole(Build.tree(54,.19,Vector3(1.34,1.04,1.12),9,148,0.36),bark,leaf),planting,70,195,150)
	w.spread(w.cyl(2.04,.105,.65,8),pearl,parasols,0,210,170)
func crowd(x,z,n):
	for i in n:
		var d=t.basis.x*(1 if i%2==0 else -1)
		visitors.append([t*Vector3(x+i*2.37,.19,z+sin(i*8.31)*1.14),Vector2(d.x,d.z),3.25+i%3])
func doors(x,z,n):
	box(pane,x,1.92,z,3.04*n,3.46,.18)
	for i in 2*n+1:
		var u=x+(i-n)*1.52
		box(pearl,u,1.9,z+.14,.065,3.5,.07)
		if i%2:
			for s in [-1,1]: box(bronze,u+s*.105,1.21,z+.21,.044,.79,.055)
	box(pearl,x,3,z+.14,3.04*n,.09,.07)
	box(strip,x,3.57,z+.21,3.04*n,.048,.165)
func mall(): take(preload("res://visual/mall.gd").new())
func arkan(): take(preload("res://visual/arkan.gd").new())
func hyper(): take(preload("res://visual/hyper.gd").new())
func take(m):
	m.strip=strip
	m.raise_all(w)
	for mat in m.surfaces: w.done(m.surfaces[mat],mat,0.,true)
	palms.append_array(m.palms)
	planting.append_array(m.planting)
	parasols.append_array(m.parasols)
	visitors.append_array(m.people)
func station():
	t=w.face(866,-44,0,PI)
	w.text("خدمة ٢٤ ساعة",.67,t,Vector3(10,5.86,11.71),Color("10227a"),250)
	for j in 3:
		var x=-12+j*12
		box(strip,x,5.21,7,5.2,.07,.54)
		w.W.isle_lights.append(t*Vector3(x,4.8,7))
		box(pearl,x,.18,4,1.68,.16,8.16)
		for z in [1.,7.]:
			box(pearl,x,1.5,z,1.15,.89,.76)
			box(black,x,1.54,z+.395,.91,.51,.02)
			w.text("92   •   95",.154,t,Vector3(x,1.545,z+.42),text_color,75,1.)
		for side in [-1.,1.]:
			box(black,x+side*4.7,.121,4,.105,.012,13.8)
			box(gold,x+side*.76,.54,7.95,.123,.84,.123)
		for i in 2: box(strip,x,5.21,1+i*7,4.4,.04,.19)
		box(black,x,4.4,4.4,1.23,.88,.075)
		w.text(str(j+1),.58,t,Vector3(x,4.4,4.46),Color.WHITE,108,1.)
	box(pane,0,1.85,-8.77,26.8,3.4,.17)
	for i in 15: box(bronze,-13.3+i*1.9,1.9,-8.61,.1,3.55,.14)
	box(black,0,4.1,-8.56,28,1.24,.51)
	box(strip,0,3.47,-8.24,28,.065,.07)
	w.text("ON THE RUN",.88,t,Vector3(-6,4.1,-8.26),Color.WHITE,220,1.)
	w.text("قهوة  •  ماركت",.72,t,Vector3(7,4.13,-8.26),Color.WHITE,185,1.)
	for x in [-14.,14.]:
		for z in [-7.,-4.]: plant(x,z,1.)
	var pumps=preload("res://visual/forecourt.gd").new()
	pumps.transform=t
	pumps.setup()
	w.add_child(pumps)
	for i in 33: box(gold if i%2 else black,-16+i,.144,11.7,1,.125,.67)
	var hump=StaticBody3D.new()
	hump.collision_layer=1
	var sh=CollisionShape3D.new()
	sh.shape=BoxShape3D.new()
	sh.shape.size=Vector3(33,.125,.67)
	hump.add_child(sh)
	hump.transform=t.translated_local(Vector3(0,.144,11.7))
	w.add_child(hump)
