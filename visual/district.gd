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
func mall():
	t=w.face(300,122)
	# The gate marker and the glazed entrance are separate points on the forecourt.
	box(bronze,-147,3.31,10,4.92,6.62,.62)
	for side in [-1,1]: box(strip,-147+side*2.37,3.35,10.34,.06,6.49,.08)
	w.text("بوابة",.83,t,Vector3(-147,5.55,10.36),text_color,290,.7)
	w.text("1",3.24,t,Vector3(-147,3.48,10.36),text_color,290,1.)
	w.text("GATE",.76,t,Vector3(-147,1.22,10.36),text_color,290,.7)
	for x in [-95.,60.]:
		box(paving,x,.087,7.5,76,.18,15)
		box(floor_glass,x,9,5.13,22,17.95,.11)
		for i in 15: box(bronze,x-11+i*22./14,9,5.28,.079 if i%7 else .18,18,.22)
		for j in 12: box(black,x,.26+j*1.53,5.27,22,.067,.15)
		box(bronze,x,4.05,6,19,.31,2.4)
		box(strip,x,3.88,7.19,18.7,.052,.04)
		doors(x,5.55,5)
		box(bronze,x,13.39,5.47,19.8,5.95,.29)
		for y in [10.43,16.37]: box(strip,x,y,5.64,19.8,.055,.07)
		for arch in 4:
			var z=7.+arch*1.65
			for j in 24:
				var a=(j+.5)*PI/24
				var tilt=atan2(2.7*cos(a),-9.*sin(a))
				var length=Vector2(9.*sin(a),2.7*cos(a)).length()*PI/24
				box(bronze,x+9.*cos(a),4.+2.7*sin(a),z,length+.06,.24,.23,tilt)
				box(strip,x+9.*cos(a),3.95+2.7*sin(a),z+.13,length+.01,.048,.045,tilt)
			for side in [-1,1]: box(bronze,x+side*9.,2.06,z,.22,3.98,.24)
		for s in [-1,1]:
			for j in 3:
				palm(x+s*(14+j*8),9,.87+j*.09)
				box(turf,x+s*(17+j*8),.22,9,7.9,.12,2.7)
			for j in 5: box(black,x+s*(1.3+j*2.09),.71,13.3,.14,1.08,.14)
			for j in 9: box(bronze,x+s*(11.5+j*.4),6.19,.26,.105,12.34,.52)
		for dx in [-7,0,7]: w.W.isle_lights.append(t*Vector3(x+dx,3.68,6.75))
		crowd(x-9,9.1,9)
func arkan():
	t=w.face(3800,136)
	box(paving,72,.06,6.4,154,.21,13)
	for mid in [22.,72.,122.]:
		box(stone,mid,20.46,-19,34.8,8.18,37)
		box(clay,mid,24.57,-19,35.7,.34,38.6)
		for level in 5:
			var y=6.12+4.1*level
			var z=.18 if level<3 else -.25
			for j in 11:
				var x=mid-15.6+j*3.12
				box(bronze,x,y,z,1.83,3.16,.23)
				box(floor_glass if (j*3+level*7+int(mid))%8<3 else w.glassy,x,y,z+.14,1.61,2.91,.09)
				box(black,x,y+.43,z+.23,1.65,.07,.065)
				box(clay,x,y-1.62,z+.18,2.23,.18,.62)
			box(stone,mid,y-1.95,z,35.7,.41,1.15)
		if mid==22.:
			box(bronze,mid,22.39,.28,13,3.38,.36)
			w.text("A R K A N",1.72,t,Vector3(mid,22.45,.51),text_color,480,1.)
		for j in 33: box(black,mid-16+j,25.25,.07,.051,1.28,.055)
		box(bronze,mid,25.87,.07,32,.08,.08)
		box(stone,mid-17.2,13.22,-1.5,2.18,26.44,4.6)
		box(pane,mid,2.1,.32,32.4,3.89,.28)
		for j in 4:
			var x=mid-12+j*8
			box(black,x,4.04,.78,7.94,.86,1.1)
			w.text(["ROAST","دار","PATIO","NERO"][j],.6,t,Vector3(x,4,1.36),text_color,170,1.)
			box(pearl,x,3.53,2.3,7.79,.135,3.45)
			for a in 9: box(bronze,x-3.84+a*.96,3.45,2.3,.07,.17,3.52)
			box(strip,x,3.445,4.03,7.68,.061,.075)
			terrace(x,6.03)
			w.W.isle_lights.append(t*Vector3(x,3.22,3.95))
			w.W.isle_lights.append(t*Vector3(x,9.1,1.65))
			for s in [-1.,1.]:
				var guest=Build.add(w,Person.still(Person.LOOKS[(j+int(s)+2)%4]),null)
				guest.transform=t*Transform3D(Basis(Vector3.UP,PI if s>0 else 0.),Vector3(x+.49,.86,6.03+s*.83))
				guest.visibility_range_end=90
			plant(x+2.51,6,.85)
		crowd(mid-15,9.18,13)
		palm(mid+17,6,1.16)
	for x in [47,97]:
		for i in 5:
			var z=5-i*3.4
			for s in [-1,1]:
				box(bronze,x+5.36*s,3,z,.18,6,.23)
				box(strip,x+5.23*s,3,z+.12,.059,5.98,.045)
			box(bronze,x,6,z,10.88,.18,.23)
			box(strip,x,5.87,z+.12,10.52,.055,.055)
func hyper():
	t=w.face(5796,184)
	box(paving,8,.07,9,64,.2,20)
	box(floor_glass,8,5.52,6.88,21,10.94,.23)
	for j in 17: box(pearl,-2.5+j*1.3125,5.52,7.045,.064,10.91,.11)
	for j in 9: box(pearl,8,.28+j*1.29,7.08,21,.067,.09)
	for i in 35:
		var x=(i-17)*.81
		box(red,8+x,12.87-.014*x*x,6.7,.849,1.01,9.04,atan(-.028*x))
		if i%7==3: box(strip,8+x,12.34-.014*x*x,10.71,.73,.05,.108)
	for j in [-12,-6,0,6,12]:
		var h=12.87-.014*j*j
		box(red,8+j,h*.5,10,.19,h,.19)
	for j in [-1,1]:
		box(red,8+j*5.07,2.14,7.52,.96,4.12,.6)
		palm(8+j*16,12,.9)
	box(red,8,4.16,7.52,11.1,1.11,.62)
	w.text("أهلاً بكم في هايبر وان",.39,t,Vector3(8,4.12,7.86),Color.WHITE,140,1.)
	doors(8,7.5,3)
	for side in [-1,1]:
		var x=8+side*2.35
		box(red,x,3.09,7.84,4.42,.62,.13)
		w.text("دخول   ENTRY" if side>0 else "خروج   EXIT",.32,t,Vector3(x,3.09,7.93),Color.WHITE,95,.8)
		for j in 8:
			var cx=8+side*(7.2+j*.38)
			box(pearl,cx,.79,9.2,.07,.53,.58)
			box(red,cx,1.09,9.2,.07,.08,.65)
			for k in [-1,1]:
				box(black,cx,.28,9.2+k*.25,.17,.17,.068)
				box(pearl,cx,.46,9.2+k*.25,.046,.34,.046)
				for layer in 4: box(pearl,cx-side*.32,.58+.09*layer,9.2+k*.27,.71,.027,.022)
	for dx in [-7,0,7]: w.W.isle_lights.append(t*Vector3(8+dx,4.6,9.2))
	for j in 15:
		box(black,-6+j*2,.66,15,.14,.97,.14)
		box(gold,-6+j*2,.99,15,.15,.11,.15)
	crowd(-2,12.35,10)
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
