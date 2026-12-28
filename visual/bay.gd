extends Node3D
# Enclosed display bay, co-located with the current streaming cell.
const HEIGHT := 108.0
var env := Environment.new()
var room := Node3D.new()
var typeface: FontVariation
var boxes := {}
func block(x,y,z,w,h,d,mat) -> void:
	if not boxes.has(mat): boxes[mat] = [] as Array[Transform3D]
	boxes[mat].append(Transform3D(Basis.from_scale(Vector3(w,h,d)), Vector3(x,y,z)))
func tube(code: String, energy: float) -> StandardMaterial3D:
	var m := Build.flat(Color(code), .32)
	m.emission_enabled=true
	m.emission=Color(code)
	m.emission_energy_multiplier=energy
	return m
func lettering(words:String,x:float,y:float,z:float,sz:float,col:Color) -> void:
	var l:=Label3D.new()
	l.font=typeface
	l.font_size=144
	l.pixel_size=sz/144.0
	l.outline_size=0
	l.modulate=col
	l.text=words
	l.rotation.y=PI
	l.position=Vector3(x,y,z)
	room.add_child(l)
func fill(pos:Vector3, color:Color, strength:float, reach:float) -> void:
	var l:=OmniLight3D.new()
	l.light_color=color
	l.light_energy=strength*.54
	l.light_size=.08
	l.light_specular=.066
	l.omni_range=reach
	l.position=pos
	add_child(l)
func build(font:FontVariation) -> void:
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("101721")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b0c6dd")
	env.ambient_light_energy=.46
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.ssao_enabled=true
	env.ssao_radius=.68
	env.ssao_intensity=2.4
	env.ssr_enabled=true
	env.ssr_max_steps=48
	env.glow_enabled=true
	env.glow_intensity=.3
	env.glow_bloom=.012
	env.adjustment_enabled=true
	env.adjustment_contrast=1.1
	env.adjustment_saturation=1.14
	add_child(room)
	room.rotation.y=.71
	typeface=font.duplicate()
	typeface.variation_transform=Transform2D(Vector2(1,0),Vector2(.19,1),Vector2.ZERO)
	var floor_mesh:=PlaneMesh.new()
	floor_mesh.size=Vector2(30,30)
	Build.add(self,floor_mesh,Build.shader("res://visual/floor.gdshader",{"concrete":Build.tex("concrete_pavement_diff"),"grain":Build.tex("concrete_pavement_nor")}))
	var wall:=Build.pbr("concrete_wall_008",3.5,Color("616d7b"))
	var black:=Build.flat(Color("101723"),.51,.23)
	var alloy:=Build.flat(Color("677987"),.31,.64)
	var steel:=Build.flat(Color("293744"),.46,.45)
	var amber:=tube("ff980e",3.8)
	var white:=tube("cdf1ff",6.0)
	var gold:=Build.flat(Color("ffa207"),.36,.28)
	block(0,2.9,6.15,22,6,.3,wall)
	block(0,2.9,-9.6,22,6,.3,black)
	block(0,5.6,-2,22,.2,16,black)
	for x in [-10.0,10.0]:
		block(x,2.9,-2,.2,6,16,wall)
		for z in range(-8,6,2):
			block(x*.98,2.8,z,.28,5.6,.19,steel)
			block(x*.96,1.65,z,.055,2.6,.075,white)
	for x in range(-8,9,2):
		block(x,5.4,-1,.24,.38,14,steel)
		block(x,5.16,-1,.16,.05,9,white)
	# Corrugated roller doors, guides and safety lights.
	for x in [-6.7,6.7]:
		block(x,2.25,5.9,5.2,4.5,.2,black)
		for j in 34: block(x,j*.125+.09,5.77,4.78,.109,.09,steel)
		for j in [-1,1]:
			block(x+j*2.46,2.18,5.59,.17,4.36,.3,alloy)
			block(x+j*2.54,1.94,5.42,.035,3.42,.035,white)
		block(x,.14,5.67,4.8,.066,.1,amber)
		lettering("26",x,1.93,5.66,1.95,Color("68778b"))
	block(0,2.5,5.88,7.25,5,.23,black)
	for j in range(-34,35): block(j*.103,2.52,5.72,.034,4.86,.09,steel)
	for x in [-3.61,3.61]:
		block(x,2.5,5.52,.42,5,.68,wall)
		block(x,2.25,5.17,.19,4.5,.05,black)
		block(x,2.36,5.12,.075,4.1,.05,amber)
		block(x,.38,5.18,.5,.76,.5,black)
		for j in 3: block(x,.16+.18*j,4.915,.51,.07,.035,gold)
	block(0,2.91,5.5,6.73,.075,.12,white)
	block(0,1.61,5.5,6.73,.023,.08,amber)
	lettering("OCTOBER",1.43,2.22,5.49,.59,Color("e8f4ff"))
	lettering("HUNTERS",-1.43,2.22,5.49,.59,Color("ffb317"))
	# Tool cabinets and worktop
	for j in range(-3,4):
		var x:=j*.91
		block(x,.43,5.19,.88,.84,.85,black)
		for k in 4:
			block(x,.2+k*.175,4.745,.84,.153,.04,steel)
			block(x,.258+k*.175,4.72,.67,.02,.03,alloy)
	block(0,.91,5.17,6.4,.09,.98,alloy)
	block(0,.083,4.76,6.25,.028,.04,white)
	for mat in boxes:
		Build.many(room,BoxMesh.new(),mat,boxes[mat])
	boxes.clear()
	fill(Vector3(-4.1,2.4,-2.9),Color("d8edff"),29,8)
	fill(Vector3(2.75,2.8,2.7),Color("ffb458"),42,7)
	fill(Vector3(-2.4,2,3.1),Color("9fcfff"),14,6)
	fill(Vector3(2,1.5,-3.8),Color("fcfaff"),16,6)
	var key:=SpotLight3D.new()
	add_child(key)
	key.position=Vector3(-.85,4.95,-.7)
	key.look_at(to_global(Vector3.ZERO))
	key.spot_range=9
	key.spot_angle=54
	key.light_energy=18
	key.light_specular=.12
	key.shadow_enabled=true
	key.shadow_blur=3
	key.light_size=.13
	var probe:=ReflectionProbe.new()
	probe.size=Vector3(15,6.4,15)
	probe.position.y=2.3
	probe.box_projection=true
	probe.interior=true
	probe.intensity=.42
	add_child(probe)
