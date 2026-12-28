extends Node
var race
var hero:Car
var probe:ReflectionProbe
var blur:ColorRect
var env:Environment
var sun:DirectionalLight3D
var previous:=[]
var next_weather:=22.0
var refresh:=0.0
var cycle:=[5,0,2,3,0]
var index:=0
func start(r):
	race=r
	hero=r.racers[0].car
	for n in r.world.get_children():
		if n is WorldEnvironment: env=n.environment
		if n is DirectionalLight3D and Weather.is_sun(n): sun=n
	if not env or not sun: return
	previous=[env.ssr_enabled,env.volumetric_fog_enabled,env.volumetric_fog_density,sun.light_volumetric_fog_energy]
	env.ssr_enabled=true
	env.volumetric_fog_enabled=true
	env.volumetric_fog_density=.0013
	sun.light_volumetric_fog_energy=1.65
	var lens:=CameraAttributesPractical.new()
	lens.auto_exposure_enabled=true
	lens.auto_exposure_min_sensitivity=48
	lens.auto_exposure_max_sensitivity=165
	lens.auto_exposure_speed=1.6
	r.cams.values()[0].attributes=lens
	probe=ReflectionProbe.new()
	probe.size=Vector3(24,10,28)
	probe.max_distance=85
	probe.cull_mask=0xfffff & ~(1<<14) & ~Weather.IN & ~(1<<19)
	probe.update_mode=ReflectionProbe.UPDATE_ONCE
	for mesh in hero.body.find_children("*","GeometryInstance3D",true,false):
		if mesh.layers==1: mesh.layers=1<<14
	r.add_child(probe)
	probe.global_position=hero.global_position+Vector3.UP*1.2
	blur=ColorRect.new()
	blur.mouse_filter=Control.MOUSE_FILTER_IGNORE
	blur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://visual/blur.gdshader")
	blur.material=mat
	r.views.add_child(blur)
	r.views.move_child(blur,0)
	if Weather.kind in [1,4]: cycle=[1,4]
	index=maxi(0,cycle.find(Weather.kind))
func _process(d):
	if not env or race.state=="done": return
	if not env.ssr_enabled: env.ssr_enabled=true
	var strength=smoothstep(22.,60.,absf(hero.speed))
	blur.visible=strength>.01
	if blur.visible: blur.material.set_shader_parameter("speed",strength)
	refresh-=d
	if refresh<=0:
		refresh=.68
		probe.global_position=hero.global_position+Vector3.UP*(1.2+randf()*.015)
	if race.cfg.get("roam",false) and race.clock>=next_weather:   # in a race the weather stays as chosen
		next_weather=race.clock+28
		index=(index+1)%cycle.size()
		var old=[sun.light_energy,sun.light_color,env.fog_density,env.fog_light_color,Weather.wet]
		Weather.apply(race.world,cycle[index])
		var tween=create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		tween.tween_property(sun,"light_energy",sun.light_energy,5).from(old[0])
		tween.tween_property(sun,"light_color",sun.light_color,5).from(old[1])
		tween.tween_property(env,"fog_density",env.fog_density,5).from(old[2])
		tween.tween_property(env,"fog_light_color",env.fog_light_color,5).from(old[3])
		tween.tween_property(env,"volumetric_fog_density",.006 if Weather.kind==2 else .0012,5)
		tween.tween_method(func(v): RenderingServer.global_shader_parameter_set("wet",v),old[4],Weather.wet,5)
func stop():
	if not previous: return
	env.ssr_enabled=previous[0]
	env.volumetric_fog_enabled=previous[1]
	env.volumetric_fog_density=previous[2]
	sun.light_volumetric_fog_energy=previous[3]
	previous.clear()
	set_process(false)
func _exit_tree(): stop()
