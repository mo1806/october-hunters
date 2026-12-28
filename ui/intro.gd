class_name Intro extends Node3D
# October Hunters / first light. Choreography in metres, cut to the game's 100 BPM intro.
signal over
const LONG:=20.
const CUTS:=[0.,2.4,4.8,6.6,7.8,8.4,10.8,12.,13.2,14.4,15.6]
const CAST:={"evo9":0,"e36":3,"hiace":1,"aveo":5,"corolla22":1,"x5m":2}
var main:Node
var world:Node3D
var cam:Camera3D
var cars:={}
var t:=0.
var done:=false
var shot:=-1
var sun:DirectionalLight3D
var fill:DirectionalLight3D
var keep:Dictionary
var song:=AudioStreamPlayer.new()
var hud:=Control.new()
var post:=ShaderMaterial.new()
var title:=preload("res://visual/film/wordmark.gd").new()
var location:Label
var lens:=CameraAttributesPractical.new()
var scene_env:Environment
var skies:=[]
var amber:OmniLight3D
var blue:OmniLight3D
var plaza:Node3D
var manual:=false
var elapsed:=0.

func softbox(parent,pos,color_,energy,radius):
	var lamp=OmniLight3D.new()
	lamp.position=pos
	lamp.light_color=color_
	lamp.light_energy=energy
	lamp.omni_range=radius
	lamp.light_size=.06
	lamp.light_specular=0.
	lamp.light_cull_mask=Weather.OUT
	parent.add_child(lamp)
	return lamp
func begin(m:Node):
	main=m
	world=m.world
	cam=m.cam
	physics_interpolation_mode=PHYSICS_INTERPOLATION_MODE_OFF
	for n in world.get_children():
		if n is DirectionalLight3D and Weather.is_sun(n): sun=n
		if n is DirectionalLight3D and n.name==&"DawnFill": fill=n
		if n is WorldEnvironment: scene_env=n.environment.duplicate()
	keep={"sky":cam.environment,"lens":cam.attributes,"near":cam.near,"sun":sun.light_energy,"hue":sun.light_color,"fill":fill.light_energy if fill else 0.,"showcase":world.showcase,"scale":get_viewport().scaling_3d_scale}
	world.showcase=true
	scene_env.sky_rotation=Vector3.ZERO
	scene_env.glow_enabled=true
	scene_env.glow_intensity=.19
	scene_env.glow_hdr_threshold=2.1
	scene_env.glow_hdr_luminance_cap=2.6
	scene_env.glow_bloom=.014
	scene_env.fog_sky_affect=.015
	scene_env.sdfgi_enabled=false
	scene_env.ssr_enabled=not Prefs.phone_like()
	scene_env.ssr_max_steps=30
	scene_env.ssao_enabled=not Prefs.phone_like()
	for evening in [0.,1.]:
		var sky=Sky.new()
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://visual/film/sky.gdshader")
		mat.set_shader_parameter("dusk",evening)
		sky.sky_material=mat
		sky.radiance_size=Sky.RADIANCE_SIZE_128
		skies.append(sky)
	cam.environment=scene_env
	cam.attributes=lens
	cam.near=.047
	cam.make_current()
	lens.dof_blur_far_enabled=not Prefs.phone_like()
	lens.dof_blur_far_transition=14.
	m.ui.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rect=ColorRect.new()
	hud.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	post.shader=preload("res://visual/film/grade.gdshader")
	rect.material=post
	hud.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.start(main.heavy)
	location=m._text(hud,"الشيخ زايد   /   قبل الشروق",36,Color("ffedce"),false,true)
	location.add_theme_constant_override("outline_size",3)
	location.add_theme_color_override("font_outline_color",Color(0,0,0,.56))
	plaza=Node3D.new()
	add_child(plaza)
	for p in world.pieces[2].W.get("isle_lights",[]):
		if p.distance_to(m.club.frame(1).origin)<80. or p.distance_to(m.club.frame(0).origin)<115.:
			softbox(plaza,p+world.pieces[2].position,Color("ffb577"),8.,10.8)
	for id in CAST:
		var model=Car.model(id,Garage.PAINTS[CAST[id]],.026)
		var body:Node3D=model.node
		add_child(body)
		body.physics_interpolation_mode=PHYSICS_INTERPOLATION_MODE_OFF
		if Garage.SPECS.has(id): Car.people(body,id,"hoodie" if id=="evo9" else "sport","")
		var wheels=[]
		for key in ["FL","FR","RL","RR"]:
			var wheel=body.get_node_or_null(key)
			if wheel: wheels.append(wheel)
		cars[id]={"node":body,"wheels":wheels,"radius":body.get_meta("wheels")}
		if id in ["evo9","e36"]:
			var lamp=Weather.headlights(body.get_meta("size"),false)
			lamp.light_energy=8.
			lamp.light_specular=.08
			body.add_child(lamp)
		body.hide()
	amber=softbox(self,Vector3.ZERO,Color("ff9c65"),4.6,7.)
	blue=softbox(self,Vector3.ZERO,Color("62aeff"),3.4,6.)
	song.bus="Music"
	add_child(song)
	if ResourceLoader.exists("res://visual/film/mix.wav"): song.stream=load("res://visual/film/mix.wav")   # imported, so that it is in the exported game too
	if not song.stream: song.stream=Voice.sound("intro")
	seek(0.)
	if not manual: song.play()
func _input(event:InputEvent):
	if done or t<.35 or manual: return
	if (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventScreenTouch) and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		end()
func end():
	if done: return
	done=true
	set_process(false)
	hide()
	song.stop()
	hud.hide()
	hud.queue_free()
	cam.environment=keep.sky
	cam.attributes=keep.lens
	cam.near=keep.near
	cam.rotation.z=0.
	sun.light_energy=keep.sun
	sun.light_color=keep.hue
	if fill: fill.light_energy=keep.fill
	world.showcase=keep.showcase
	get_viewport().scaling_3d_scale=keep.scale
	RenderingServer.global_shader_parameter_set("night",Weather.night)
	RenderingServer.global_shader_parameter_set("wet",Weather.wet)
	over.emit()
	queue_free()
func _process(d:float):
	if done or manual: return
	elapsed+=d
	var clock=elapsed
	if song.playing:
		clock=maxf(t,song.get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency())
		if absf(clock-elapsed)>.75: clock=elapsed
	if clock>=LONG: end(); return
	seek(clock)
func road(s:float,off:float,h:=0.)->Transform3D:
	var f:Transform3D=world.lane_frame(world.base()+s,off)
	f.origin.y+=.106+h
	return f
func park(id:String,tr:Transform3D)->Node3D:
	var n:Node3D=cars[id].node
	n.global_transform=tr
	n.show()
	return n
func drive(id:String,s:float,off:float,v:float,side:=0.)->Node3D:
	var f=road(s,off)
	f.basis=f.basis*Basis(Vector3.UP,atan2(side,v))
	var n=park(id,f)
	var data:Dictionary=cars[id]
	for i in data.wheels.size():
		var wheel:Node3D=data.wheels[i]
		var spin:float=-s/data.radius[i][1]
		wheel.basis=Basis(Vector3.RIGHT,spin)
		var carrier=wheel.get_node_or_null("Carrier")
		if carrier: carrier.rotation.x=-spin
	return n
func look(p:Vector3,q:Vector3,fov:float,roll:=0.,amount:=.0):
	cam.look_at_from_position(p,q)
	cam.rotate_object_local(Vector3.BACK,roll)
	cam.fov=fov
	lens.dof_blur_far_distance=p.distance_to(q)+1.8
	lens.dof_blur_amount=amount
func rig(c:Node3D,eye:Vector3,target:Vector3,fov:float,roll:=0.,blur:=.055):
	look(c.to_global(eye),c.to_global(target),fov,roll,blur)
func lighting(night:bool):
	plaza.visible=night
	scene_env.sky=skies[int(night)]
	scene_env.fog_light_color=Color("6c3772") if night else Color("fd9272")
	scene_env.fog_density=.002 if night else .00158
	scene_env.fog_aerial_perspective=.32
	scene_env.ambient_light_energy=.94 if night else 1.08
	scene_env.tonemap_exposure=1.07 if night else .92
	sun.light_color=Color("9aaaff") if night else Color("ffae79")
	sun.light_energy=.45 if night else 3.74
	if fill: fill.light_energy=.53 if night else 1.01
	RenderingServer.global_shader_parameter_set("night",.93 if night else .18)
	RenderingServer.global_shader_parameter_set("wet",.43 if night else .18)
	post.set_shader_parameter("dusk",float(night))
func seek(seconds:float):
	t=clampf(seconds,0.,LONG)
	var index=0
	for i in CUTS.size():
		if t>=CUTS[i]: index=i
	if index!=shot:
		for car in cars.values(): car.node.hide()
		shot=index
		lighting(shot in [0,1,2])
	var u:float=t-CUTS[shot]
	var p:float=u/((CUTS[shot+1] if shot+1<CUTS.size() else LONG)-CUTS[shot])
	var velocity:=0.
	var flare:=0.
	var hero:Node3D=cars.evo9.node
	var a:Transform3D=main.club.frame(1)
	var b:Transform3D=main.club.frame(0)
	match shot:
		0:
			# Palm-lined boulevard, then the pink hour above the café terraces.
			park("evo9",a.translated_local(Vector3(22,.048,16.2)).rotated_local(Vector3.UP,PI-.96))
			park("e36",a.translated_local(Vector3(16,.048,16.8)).rotated_local(Vector3.UP,PI-.96))
			look(a*Vector3(-3.+8.*p,6.9-4.5*p,38.-4.*p),a*Vector3(25,6.25-3.75*p,2.),42.-5.*p,-.035+.035*p)
		1:
			park("evo9",a.translated_local(Vector3(22,.048,16.2)).rotated_local(Vector3.UP,PI-.96))
			park("e36",a.translated_local(Vector3(16,.048,16.8)).rotated_local(Vector3.UP,PI-.96))
			rig(hero,Vector3(-3.62+p*1.72,.68+p*.27,-5.42+p*.96),Vector3(0,.82,-.37),33.-p*3.,.022-.029*p,.082)
		2:
			park("evo9",b.translated_local(Vector3(60,.052,22.)).rotated_local(Vector3.UP,PI-.58))
			park("e36",b.translated_local(Vector3(56,.052,22.)).rotated_local(Vector3.UP,PI-.58))
			rig(hero,Vector3(-.88-p*1.96,.58+.21*p,-3.38-p*1.14),Vector3(-.37+.34*p,.64+.24*p,-1.96+p*1.13),27.+p*7.,-.03+p*.03,.105)
			flare=.32*exp(-u*7.)
		3:
			var s=1070.+u*30.
			drive("evo9",s,-1.8,30.)
			drive("hiace",1091.+u*15.,-5.4,15.)
			drive("e36",1061.+u*34.,1.8,34.)
			rig(hero,Vector3(-2.4+p*1.35,.53+.13*p,5.96+.65*p),Vector3(0,.94,-.84),46.,-.042+.04*p,.024)
			velocity=.67
		4:
			drive("evo9",1110.+u*32.,-1.8,32.)
			rig(hero,Vector3(-2.08,.26,-1.12-p*.91),Vector3(-.7,.44,-1.45),40.,.055,.15)
			velocity=.8
		5:
			var s=1170.+u*38.
			drive("evo9",s,-1.8,38.)
			drive("e36",s-7.+5.*u,1.8,43.)
			drive("hiace",1193.+u*17.,-5.4,17.)
			drive("aveo",1227.+u*18.,5.4,18.)
			rig(hero,Vector3(-3.8+3.25*p,.62+.51*p,-7.9-p*2.),Vector3(0,.76,.36),34.-p*3.8,.049-.055*p,.03)
			velocity=.63
			flare=.52*exp(-u*6.)
		6:
			var s=1261.+u*39.
			drive("evo9",s,-1.8,39.)
			drive("e36",s+4.-2.*u,1.8,37.)
			drive("corolla22",1286.+u*14.,-5.4,14.)
			look(road(s-3.,-2.+p*4.8,19.-p*6.).origin,road(s+2.,0.,.5).origin,45.,-.14+.32*p)
			velocity=.45
		7:
			var s=1310.+u*37.
			drive("evo9",s,-1.8,37.)
			drive("e36",s+3.-5.*u,1.8,32.)
			rig(hero,Vector3(4.91,.68,2.53-p*4.8),Vector3(0,.73,-.21),39.,-.047+.08*p,.044)
			velocity=.64
		8:
			var s=1354.+u*37.
			drive("evo9",s,-1.8,37.)
			drive("e36",s-3.,1.8,37.)
			look(road(1385.,0.,.32).origin,road(1366.,0.,.79).origin,55.+19.*p,.015*sin(u*15.))
			velocity=.97
		9:
			var s=1400.+u*39.
			drive("evo9",s,-1.8,39.)
			drive("e36",s-5.,1.8,39.)
			rig(hero,Vector3(1.9-p*1.64,.8+p*1.42,4.29+p*3.5),Vector3(0,.86,-1.),52.+7.*p,-.02,.04)
			velocity=.84
		10:
			var s=1376.+u*7.
			drive("evo9",s,-1.8,10.)
			drive("e36",s-2.1,1.8,10.)
			look(road(s-11.1-u*1.16,-.2,2.45+u*.32).origin,road(s+7.,-.6,2.48).origin,41.-p*2.)
			flare=.53*exp(-u*4.)
	amber.global_position=hero.to_global(Vector3(-3.,2.65,-3.4))
	blue.global_position=hero.to_global(Vector3(2.,1.65,1.8))
	var ratio=hud.size.x/maxf(1.,hud.size.y)
	var fade=smoothstep(0.,.5,t)*(1.-smoothstep(19.29,20.,t))
	post.set_shader_parameter("clock",t)
	post.set_shader_parameter("velocity",velocity)
	post.set_shader_parameter("width",ratio)
	post.set_shader_parameter("flare",flare)
	post.set_shader_parameter("fade",fade)
	post.set_shader_parameter("title",smoothstep(15.57,16.15,t))
	title.update_at(t-15.6)
	title.modulate.a=fade
	location.size=Vector2(hud.size.x*.65,74.*main._k())
	location.position=Vector2(hud.size.x*.291,hud.size.y*.728)
	location.modulate.a=smoothstep(.53,1.1,t)*(1.-smoothstep(1.9,2.36,t))
