extends RefCounted
# Shoulder dressing for the 300 m preview. Offsets are measured from the lane centre.
static func build(w: Node3D) -> void:
	var frame: SurfaceTool = w.start()
	var enamel: SurfaceTool = w.start()
	var gold: SurfaceTool = w.start()
	var emit: SurfaceTool = w.start()
	var sticks: Array[Transform3D]=[]
	var shrubs: Array[Transform3D]=[]
	for i in 11:
		var s:=1056.0+29.0*i
		for side:float in [-1.0,1.0]:
			var b:Transform3D=w.lane_frame(s,side*8.85)
			b.origin.y+=w.lift(s)
			w.bx(frame,b,Vector3(0,4.65,0),Vector3(0.123,9.30,0.123))
			w.bx(enamel,b,Vector3(0,0.78,0),Vector3(0.23,1.56,0.23))
			w.bx(gold,b,Vector3(0,1.42,0),Vector3(0.24,0.18,0.24))
			var arm:=b*Transform3D(Basis(Vector3.BACK,side*0.27),Vector3(1.14*side,9.55,0))
			w.bx(frame,arm,Vector3.ZERO,Vector3(2.49,0.10,0.11))
			w.bx(enamel,b,Vector3(2.64*side,9.88,0),Vector3(1.06,0.145,0.43))
			w.bx(emit,b,Vector3(2.66*side,9.798,0),Vector3(.89,.027,.35))
			if (i%2==0)==(side<0.): w.W.get_or_add("avenue_lights",[]).append(b*Vector3(1.6*side,9.75,0))
			# A folded flag running parallel to the lane, with two diagonal gold slashes.
			if i%2==1:
				var flag:=b*Transform3D(Basis(Vector3.UP,side*0.40),Vector3(0,4.8,0))
				w.bx(enamel,flag,Vector3.ZERO,Vector3(1.0,2.6,0.06))
				w.bx(gold,flag,Vector3(0,-1.17,0),Vector3(1.01,.26,.07))
				w.text("26",.68,flag,Vector3(0,.48,.04),Color("ffc025"),180,1)
				for j in 3:
					w.bx(gold,flag*Transform3D(Basis(Vector3.BACK,-.45),Vector3(-.25+.25*j,-.46,.04)),Vector3.ZERO,Vector3(.12,.52,.025))
		if i==6: continue
		var p:Transform3D=w.lane_frame(s+7,-11.8)
		p.origin.y+=w.lift(s)
		p.basis=p.basis.rotated(Vector3.UP,1.9*i).scaled(Vector3.ONE*(.86+.22*sin(i*3.7)))
		sticks.append(p)
		for j in 9:
			var v:Transform3D=w.lane_frame(s-10+j*3.3,-10.8-0.6*sin(i+j))
			v.origin.y+=w.lift(s)
			v.basis=v.basis.rotated(Vector3.UP,j).scaled(Vector3.ONE*(.96+.35*sin(i+1.4*j)))
			shrubs.append(v)
	var steel:=Build.flat(Color("71777b"),.32,.6)
	var carbon:=Build.flat(Color("132133"),.42,.25)
	var amber:=Build.flat(Color("ffae17"),.44)
	amber.emission_enabled=true; amber.emission=Color("ff9c11"); amber.emission_energy_multiplier=.30
	var lamp:=Build.flat(Color.WHITE,.24)
	lamp.emission_enabled=true; lamp.emission=Color("ffdfac"); lamp.emission_energy_multiplier=4.3
	for a in [[frame,steel],[enamel,carbon],[gold,amber],[emit,lamp]]:
		w.done(a[0],a[1],530.0,false)
	var palm:=Build.shader("res://shaders/leaf.gdshader",{})
	var wood:=Build.shader("res://shaders/bark.gdshader",{"noise":w.noise})
	var green:=Build.shader("res://shaders/leaf.gdshader",{"young":Color(.055,.12,.025),"tip":Color(.16,.22,.043)})
	w.grove(w.whole(Build.palm(12,6.7),wood,palm),w.whole(Build.palm(12,6.7,3),wood,palm),sticks,95,430,120)
	w.grove(w.whole(Build.tree(76,.27,Vector3(1.85,1.22,1.8),9,970,.23),wood,green),w.whole(Build.tree(76,.27,Vector3(1.85,1.22,1.8),9,194,0.48),wood,green),shrubs,70,230,100)
	w._gantry(1231.0,[["الشيخ زايد","Sheikh Zayed",0],["محور ٢٦ يوليو","26th of July",1],["ميدان لبنان","Lebanon Sq.",1]])
