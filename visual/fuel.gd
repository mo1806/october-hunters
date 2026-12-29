extends Node
# Local free-roam tank. A low tank retains reserve power to avoid stranding the player.
const CAPACITY:=50.
const STATION:=6875.2
var m
var race
var r
var liters:=22.
var gauge:=Label.new()
var station
var busy:=false
var active:=false
var elapsed:=0.
var duration:=0.
var start_l:=0.
var target:=0.
var status:Label
var meter:ProgressBar
var actions:=[]
var leaving:=false
var ready_at_pump:=false
func setup(main):
	m=main
	race=m.race
	r=race.racers[0]
	process_mode=Node.PROCESS_MODE_ALWAYS
	race.views.add_child(gauge)
	gauge.add_theme_font_override("font",m.heavy)
	gauge.add_theme_font_size_override("font_size",int(25*m._k()))
	gauge.add_theme_color_override("font_outline_color",Color.BLACK)
	gauge.add_theme_constant_override("outline_size",4)
	gauge.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	gauge.offset_left=48*m._k()
	gauge.offset_top=-262*m._k()   # above the tool in hand
	gauge.text_direction=Control.TEXT_DIRECTION_LTR
	gauge.mouse_filter=Control.MOUSE_FILTER_IGNORE
func near_pump():
	return absf(r.s-STATION)<195.
func _process(d):
	if active:
		service(d)
		return
	if busy or get_tree().paused or race.state!="go": return
	liters=maxf(0.,liters-absf(r.car.speed)*(.00094+.00091*r.car.throttle)*d)
	race.cfg.fuel_reserve=liters<=0.
	gauge.modulate=Color("ffb539") if liters<6. else Color.WHITE
	gauge.text="%.1f / 50 L   بنزين"%liters+("    •    F  تفويل" if near_pump() else "    •    احتياطي   Esc" if liters<6. else "")
func open():
	if active or busy:return
	busy=true
	if not near_pump() or not m.world.pieces.has(2):
		await m.club.jump(STATION-67.)
	if not is_instance_valid(race) or m.quitting:return
	busy=false
	station=m.world.pieces[2].get_node("Forecourt")
	get_tree().paused=true
	active=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	race.views.hide()
	if m.pads:m.pads.hide()
	m._page(.06,"fuel")
	m._head("محطة موبيل  /  أكتوبر",leave)
	m.cam.attributes=null
	m.cam.make_current()
	m.cam.fov=40.
	station.arrive(r.car.id,Prefs.d.paint)
	var v=m._box(64,236,498)
	m._text(v,"بنزين   •   جولة حرة",30,m.YELLOW,true,true)
	status=m._text(v,"",27,m.PALE,true,true)
	meter=ProgressBar.new()
	meter.max_value=CAPACITY
	meter.show_percentage=false
	meter.custom_minimum_size.y=14*m._k()
	v.add_child(meter)
	m._text(v,"التفويل مجاني في الجولة",22,m.SOFT,true)
	actions=[m._btn(v,"زوّد ١٠ لتر",fill.bind(10.)),m._btn(v,"فوّل للآخر",fill.bind(CAPACITY))]
	m._btn(v,"ارجع للطريق",leave)
	for b in actions:b.disabled=true
	ready_at_pump=false
	leaving=false
	elapsed=0.
	duration=0.
	service(0.)
func fill(amount):
	if not active or not ready_at_pump or duration>0. or liters>=CAPACITY:return
	start_l=liters
	target=minf(CAPACITY,liters+amount)
	duration=(target-liters)/5.
	elapsed=0.
	for b in actions:b.disabled=true
func service(d):
	elapsed+=d
	var phase=smoothstep(0.,2.4,elapsed)
	if not ready_at_pump:
		station.place(station.bays[1],lerpf(-3.,8.3,phase),smoothstep(2.4,3.18,elapsed))
		if elapsed>=3.18:
			ready_at_pump=true
			if liters<CAPACITY:
				for b in actions:b.disabled=false
				actions[1].grab_focus()
	if leaving:
		station.place(station.bays[1],8.3+9.*smoothstep(.64,2.6,elapsed),1.-smoothstep(.0,.6,elapsed))
		if elapsed>2.3:
			close()
			return
	elif duration>0.:
		liters=lerpf(start_l,target,minf(1.,elapsed/duration))
		if elapsed>=duration:
			duration=0.
			for b in actions:b.disabled=liters>=CAPACITY
			if liters>=CAPACITY: actions.back().get_parent().get_child(-1).grab_focus()
	meter.value=liters
	var state="تم التفويل" if liters>=CAPACITY else "اختار الكمية"
	if not ready_at_pump:state="بنجهّز العربية"
	if duration>0.:state="جاري التفويل"
	if leaving:state="خروج من المحطة"
	status.text="%s\n%.1f  /  50  L"%[state,liters]
	var u=1. if ready_at_pump else phase
	var t=station.global_transform
	m.cam.look_at_from_position(t*Vector3(-3.5,2.6,12.+u*3.),t*Vector3(3.66,1.23,lerpf(2.,7.48,u)))
func leave():
	if not active:return
	if not ready_at_pump or leaving:
		close()
		return
	duration=0.
	elapsed=0.
	leaving=true
	for b in actions:b.disabled=true
func close():
	active=false
	station.depart()
	race.cfg.fuel_reserve=liters<=0.
	race.cams.values()[0].make_current()
	race.views.show()
	if m.pads:m.pads.show()
	m._resume()
