extends RefCounted
# The Isle. The map polygon bounds the site, not a continuous building.
# Facade study: https://aplusdevelopmentseg.com/Projects/the-isle/
# Distances are approximate. The individual shop names are fictional.
var w: Node3D
var t: Transform3D
var surfaces := {}
var palms: Array[Transform3D]=[]
var planting: Array[Transform3D]=[]
var parasols: Array[Transform3D]=[]
var turf:=Build.pbr("grass_ground",2.6,Color("788950"))
var stone := Build.pbr("concrete_wall_009",3.1,Color("fff8ed"))
var clay := Build.pbr("concrete_wall_008",2.6,Color("c8b69e"))
var paving := Build.pbr("concrete_pavement",2.8,Color("bcb6aa"))
var black := Build.flat(Color("24292e"),.34,.52)
var wood := Build.flat(Color("8b5133"),.58)
var shade := Build.flat(Color("38271f"),.72)
var pane := Build.shader("res://visual/shop.gdshader",{})
var strip := Build.flat(Color("ffc579"),.33)
var text_color:=Color("fff5d7")
func box(m:Material,x:float,y:float,z:float,sx:float,sy:float,sz:float,a:=0.0) -> void:
	if not surfaces.has(m): surfaces[m]=w.start()
	w.bx(surfaces[m],t*Transform3D(Basis(Vector3.BACK,a),Vector3(x,y,z)),Vector3.ZERO,Vector3(sx,sy,sz))
func plant(x:float,z:float,k:float) -> void:
	planting.append(t*Transform3D(Basis(Vector3.UP,x*.7).scaled(Vector3.ONE*k),Vector3(x,.19,z)))
func terrace(x:float,z:float) -> void:
	box(black,x,1.55,z,.072,2.88,.072)
	parasols.append(t*Transform3D(Basis(Vector3.UP,x),Vector3(x,3.02,z)))
	box(wood,x,.95,z,1.64,.085,.95)
	for i in [-1,1]:
		for j in [-1,1]:
			box(black,x+i*.49,.53,z+j*.83,.38,.56,.42)
			box(wood,x+i*.49,.91,z+j*1.02,.46,.48,.08)
func palm(x:float,z:float,h:float) -> void:
	palms.append(t*Transform3D(Basis(Vector3.UP,x).scaled(Vector3.ONE*h),Vector3(x,.22,z)))
	box(clay,x,.39,z,2.5,.55,2.3)
	for i in 4: plant(x+.69*cos(i*1.57),z+.57*sin(i*1.57),.53)
func gate() -> void:
	t=w.face(1269,47.5)
	w.W.isle_lights.append(t*Vector3(0,5.9,3))
	# Colonnade, planters and a second row across the central walkway.
	box(paving,0,-.08,-20,68,.48,46)
	for j in [-1,1]:
		box(stone,j*12,3.24,-31,21,6.6,12)
		box(pane,j*12,2.42,-24.9,19,4.6,.26)
		box(black,j*12,5.23,-23.96,21,.31,3.9)
		box(wood,j*12,6.17,-24.81,19,1.29,.39)
		for k in 4: palm(j*(5.4+.51*k),-5.0-5.1*k,.77+.056*k)
		for k in 10: plant(j*(4.6+.1*k),-4.9-1.8*k,1.21)
		for k in 5:
			box(black,j*3.1,1.0,-2.0-3.8*k,.14,1.6,.14)
			box(strip,j*3.1,1.84,-2.0-3.8*k,.14,.13,.14)
	box(paving,0,.03,-7,23,.37,26)
	for x in [-8,8]:
		for z in [-4.0,1.0]:
			box(black,x,3.3,z,.59,6.35,.53)
			box(black,x-signf(x)*.7,4.44,z,.33,4.32,.41,signf(x)*.34)
		for j in 12: box(wood,x+signf(x)*(.25+j*.23),1.98,.3,.12,3.58,.16)
		palm(x*1.24,3.73,1.1)
	for q in [[0,6.45,-1.5,20.6,7.5],[-2,5.45,2,13.8,4.8]]:
		box(black,q[0],q[1],q[2],q[3],.59,q[4])
		box(stone,q[0],q[1]+.32,q[2],q[3]+.2,.25,q[4]+.32)
		box(strip,q[0],q[1]-.19,q[2]+q[4]/2.0,q[3]-.35,.047,.07)
	for j in 4: box(black,-4.4+j*2.94,7.53,1.06,.09,1.9,.15)
	box(black,0,7.02,1.11,14,.12,.13)
	w.text("T H E   I S L E",2.18,t,Vector3(0,7.93,1.28),Color("fffaf2"),520,1)
	# Tall stone directory beside the main approach
	box(clay,7,.59,4.1,3.4,.87,1.04)
	box(black,7,2.68,4.1,2.8,4.7,.5)
	box(strip,8.25,2.68,4.38,.049,4.46,.04)
	w.text("THE ISLE",.49,t,Vector3(7,4.14,4.42),text_color,220,1)
	w.text("مدخل\nENTRANCE\n←",.47,t,Vector3(7,2.4,4.42),text_color,190,1)
func shop(s:float,offset:float,width:float,style:int,label:String) -> void:
	t=w.face(s,offset)
	w.W.isle_lights.append(t*Vector3(0,4,2.35))
	var u:=width*.5
	var h:=5.64+.3*(style%3)
	var slope:=.285 if style%3!=0 else .0
	var rim:=stone if style%3==1 else black
	box(paving,0,.015,-4,width+.38,.39,22)
	box(clay,0,2.76,-7.72,width-.06,5.45,12.92)
	box(pane,0,2.34,-1.17,width-.47,4.28,.26)
	box(shade,0,(h+4.25)/2,-1.16,width-.18,h-4.21,.32)
	var count:=int(width/.24)
	for i in count:
		var x:float=(float(i)/(count-1)-.5)*(width-.5)
		var top:=h+(u-absf(x))*slope
		box(wood,x,(top+4.26)*.5,-.93,.158,top-4.26,.2)
	for sign_ in [-1,1]:
		box(rim,sign_*(u-.18),h*.5,-6,.46,h,14.75)
		for k in 3:
			box(black,sign_*(u+.07),2.41,-2.53-k*3.44,.13,4.12,2.61)
			box(pane,sign_*(u+.15),2.42,-2.53-k*3.44,.08,3.77,2.32)
			box(wood,sign_*(u+.19),2.42,-2.53-k*3.44,.09,3.8,.095)
		box(clay,sign_*(u-.66),2.39,-.72,.68,4.4,1.33)
		var angle:float=-sign_*atan(slope)
		var run:float=(u+.65)/cos(angle)
		box(black,sign_*(u+.36)*.5,h+u*slope*.5,-6,run,.32,16,angle)
		box(rim,sign_*(u+.36)*.5,h+u*slope*.5+.09,2.04,run,.52,.37,angle)
		box(strip,sign_*(u+.36)*.5,h+u*slope*.5-.16,1.93,run,.045,.085,angle)
		box(black,sign_*1.03,2.01,-.88,.084,3.63,.23)
		box(wood,sign_*.21,1.63,-.72,.036,.88,.085)
		box(black,sign_*(u-1.5),4.83,.03,.042,1.84,.092,sign_*.62)
	box(black,0,3.68,-.92,width-1.0,.13,.25)
	box(black,0,4.32,.08,width-1.1,.17,2.65)
	box(strip,0,4.22,1.27,width-1.6,.044,.05)
	w.text(label,.85,t,Vector3(0,5.17,-.66),text_color,280,1)
	if style%2==0: terrace(-u*.5,3.45)
	terrace(u*.49,3.4)
	if style%3!=2: palm(-u+.2,5.44,.88+style*.023)
	box(clay,0,.46,6.11,width*.56,.53,.91)
	for j in 7: plant((j-3)*width*.075,6.11,.61+.06*sin(j))
	# Parapet and plant screen above the flat section at the back
	box(clay,1,h+.24,-10,5.3,1.56,3.67)
	for j in 5: box(black,1,h+.15+j*.132,-8.16,4.32,.071,.09)
func build(world:Node3D,site:Dictionary) -> void:
	w=world
	strip.emission_enabled=true
	strip.emission=Color("ffb759")
	strip.emission_energy_multiplier=2.05
	w.W["isle_lights"]=[]
	gate()
	# Retain collision only around the actual units, with gaps at the promenade.
	site.gone=true
	w.W["isle_units"]=[]
	for q in [[1226,56,16,1,"روست"],[1245,54,17,3,"TERRACE"],[1291,50,15,2,"رواق"],[1309,51,14,1,"CITRUS"],[1328,55,16,0,"بنّ ومخبوزات"],[1348,59,17,4,"NORTH"],[1371,63,16,2,"لُقمة"],[1391,68,15,1,"BLOSSOM"],[1413,72,18,3,"دار الورد"],[1436,76,18,4,"MOKA"],[1461,77,20,2,"ريحان"],[1486,77,19,0,"MESA"],[1510,77,19,1,"فنجان"],[1534,78,18,2,"FIG"]]:
		shop(q[0],q[1],q[2],q[3],q[4])
		w.W.isle_units.append({"p":w.rect(t,-q[2]*.5,q[2]*.5,-14,-1)})
	# Low median planting, with clearance at the monorail piers.
	for j in 21:
		t=w.face(1160.0+12*j,19.6)
		box(clay,0,.21,0,11.3,.64,2.55)
		box(turf,0,.515,0,11.05,.10,2.27)
		box(turf,0,.041,3.48,12.27,.16,4.2)
		box(clay,0,.108,5.58,12.12,.29,.18)
		box(clay,0,.032,7.1,12.19,.139,2.84)
		for i in 8: plant(i*1.30-4.55,.12*sin(i*3.),.95+.17*sin(j*7.0+i*.8))
		if j%3==0: palm(-3.15,0,.64+.09*cos(j))
	for m in surfaces: w.done(surfaces[m],m,740.0,m==turf or m==clay or m==stone or m==paving or m==pane)
	w.spread(w.cyl(2.04,.105,.65,8),Build.flat(Color("d7b78a"),.81),parasols,0,320,170)
	var bark:=Build.shader("res://shaders/bark.gdshader",{"noise":w.noise})
	var leaf:=Build.shader("res://shaders/leaf.gdshader",{})
	w.grove(w.whole(Build.palm(17,8.4),bark,leaf),w.whole(Build.palm(17,8.4,3),bark,leaf),palms,95,490,170)
	w.grove(w.whole(Build.tree(54,.19,Vector3(1.34,1.04,1.12),9,740,.17),bark,leaf),w.whole(Build.tree(54,.19,Vector3(1.34,1.04,1.12),9,148,0.36),bark,leaf),planting,70,240,170)
