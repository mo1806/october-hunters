extends Node
var race
var hero:Car
var probe:ReflectionProbe
var blur:ColorRect
var env:Environment
var sun:DirectionalLight3D
var previous:=[]
var refresh:=0.0
var lite:=false   # medium level: only the blur and the eye that gets used to the light
func start(r):
	race=r
	lite=Prefs.d.quality<2
	hero=r.racers[0].car
	for n in r.world.get_children():
		if n is WorldEnvironment: env=n.environment
		if n is DirectionalLight3D and Weather.is_sun(n): sun=n
	if not env or not sun: return
	previous=[env.ssr_enabled,env.volumetric_fog_enabled,env.volumetric_fog_density,sun.light_volumetric_fog_energy]
	env.ssr_enabled=not lite
	env.volumetric_fog_enabled=not lite
	env.volumetric_fog_density=.0013
	sun.light_volumetric_fog_energy=1.65
	var lens:=CameraAttributesPractical.new()
	lens.auto_exposure_enabled=true
	lens.auto_exposure_min_sensitivity=48
	lens.auto_exposure_max_sensitivity=165
	lens.auto_exposure_speed=1.6
	r.cams.values()[0].attributes=lens
	if not lite:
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
func _process(d):
	if not env or race.state=="done": return
	if not env.ssr_enabled and not lite: env.ssr_enabled=true
	var strength=smoothstep(22.,60.,absf(hero.speed))
	blur.visible=strength>.01
	if blur.visible: blur.material.set_shader_parameter("speed",strength)
	refresh-=d
	if refresh<=0 and probe:
		refresh=.68
		probe.global_position=hero.global_position+Vector3.UP*(1.2+randf()*.015)
func stop():
	if not previous: return
	env.ssr_enabled=previous[0]
	env.volumetric_fog_enabled=previous[1]
	env.volumetric_fog_density=previous[2]
	sun.light_volumetric_fog_energy=previous[3]
	previous.clear()
	set_process(false)
func _exit_tree(): stop()
