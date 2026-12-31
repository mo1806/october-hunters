extends Node
const C=preload("res://visual/custom.gd")
var m
var club
var id
var paid
var back
var draft
var initial
var owned
var tabs=[]
var rows
var title
var info
var pay
var message
var tach
var sound
var mix
var eng=[]
var t:=0.
var page:=0
var angle:=2.41
var frame:Transform3D
var target:=2.41
var zoom:=1.
var height:=.194
var rpm:=920.
var rev_left:=0.
var rev_down:=false
var held_time:=0.
var compare:=false
var pointers=[]
var last_preset:=-1
var sure:=false
func strip(v):
	var row=HBoxContainer.new()
	row.add_theme_constant_override("separation",int(6*m._k()))
	v.add_child(row)
	return row
func start(owner,model,career,callback):
	club=owner
	m=owner.m
	id=model
	paid=career
	back=callback
	initial=C.fitting(id,club.config_for(paid,id))
	draft=initial.duplicate()
	owned=club.owned_for(id,paid)
	m._page(.0,"workshop")
	m.page.add_child(self)
	m._head("ورشة أكتوبر",leave)
	m.cam.attributes=null
	var v=m._box(53,142,728)
	title=m._text(v,Garage.spec(id).title,27,m.PALE,true,true)
	info=m._text(v,"",20,m.YELLOW,true,true)
	info.add_theme_constant_override("line_spacing",int(-7*m._k()))
	for group in [[0,1,2,9,3],[4,5,6]+([7] if C.Bmw.has(id) else [])+[8]]:
		var row=strip(v)
		for j in group:
			var b=m._btn(row,C.TABS[j],switch.bind(j))
			b.add_theme_font_size_override("font_size",int(m._k()*25))
			b.set_meta("page",j)
			tabs.append(b)
			b.visible=j!=6 or not quiet()   # nothing to hear in an electric car
	rows=VBoxContainer.new()
	rows.custom_minimum_size.y=392*m._k()
	rows.add_theme_constant_override("separation",int(4*m._k()))
	v.add_child(rows)
	message=m._text(v,"",22,m.SOFT,true)
	var bar=strip(v)
	m._btn(bar,"رجّع المحفوظ",reset)
	m._btn(bar,"المصنع",stock)
	pay=m._go_btn(v,"حفظ وتركيب",confirm)
	pay.custom_minimum_size.y=60*m._k()
	var foot=m._box(-60,800,minf(840,m._wide()-920))
	var status=strip(foot)
	tach=m._text(status,"",24,m.YELLOW,true,true)
	var button=m._btn(status,"جرّب الصوت",rev)
	button.visible=not quiet()
	tach.visible=button.visible
	button.button_down.connect(func():rev_down=true;held_time=0.)
	button.button_up.connect(func():rev_down=false)
	var cams=strip(foot)
	for q in [["قدام",2.48],["جنب",1.57],["ورا",.66]]:
		m._btn(cams,q[0],view.bind(q[1]))
	var compare_btn=m._btn(cams,"قبل / بعد",toggle)
	m._hints(([] if quiet() else [["R","زوّد بنزين"]])+[["اسحب","لف العربية"],["البكرة","زووم"],["Esc","رجوع"]])
	switch(0)
	refresh()
func quiet():return Garage.spec(id).get("kind","")=="e"
func leave():
	Prefs.kit_trying=null
	m.eye[2]=0.
	m.seen=[]
	back.call()
func view(yaw):
	target=yaw
	zoom=1.
	height=.194
func toggle():
	compare=not compare
	refresh()
func reset():
	last_preset=-1
	draft=initial.duplicate()
	compare=false
	switch(page)
	refresh()
func stock():
	last_preset=-1
	draft=C.normalize({})
	compare=false
	switch(page)
	refresh()
func switch(index):
	page=index
	for j in tabs.size():
		var on=tabs[j].get_meta("page")==page
		tabs[j].add_theme_stylebox_override("normal",m._flat(m.YELLOW if on else Color("303745"),7,0,m.PALE,9,6))
		tabs[j].add_theme_color_override("font_color",m.INK if on else m.PALE)
	for node in rows.get_children():
		rows.remove_child(node)
		node.queue_free()
	pointers.clear()
	message.visible=page!=7   # seven rows need its place
	if page==0:
		for j in 4:
			var h=strip(rows)
			for k in 2:
				var i=j*2+k
				var b=m._btn(h,C.PRESETS[i],preset.bind(i),false)
				b.custom_minimum_size.y=73*m._k()
				pointers.append(b)
		var slots=strip(rows)
		for i in range(1,4):
			var b=m._btn(slots,"حفظ "+str(i),slot.bind(i,true))
			b.add_theme_font_size_override("font_size",int(m._k()*21))
			b=m._btn(slots,"فتح "+str(i),slot.bind(i,false))
			b.add_theme_font_size_override("font_size",int(m._k()*21))
	else:
		for q in (C.Bmw.rows(id) if page==7 else C.SETS[page]+([C.Bmw.ROWS[-1]] if page==3 and C.Bmw.has(id) else [])):
			if not C.suits(id,q[0]):continue
			var row
			if q[0].begins_with("off_"):   # shown from inside to outside, the car's own place in the middle
				var many=q[2].size()
				var half=many/2-1
				row=m._row(rows,q[1],range(many).map(func(i):return q[2][posmod(i-half,many)]),posmod(draft[q[0]]+half,many),func(i):change(posmod(i-half,many),q[0]),false,true)
			else:row=m._row(rows,q[1],q[2],draft[q[0]],change.bind(q[0]),false,true)
			pointers.append(row)
		if page==6 and not pointers:pointers.append(m._btn(rows,"عربية كهربا، من غير شكمان ولا تيربو",func():pass,true))
		elif page==6:m._text(rows,"دوس مطوّل على R وسيبه عشان تسمع التنفيس",23,m.SOFT,true)
	pointers[maxi(0,last_preset) if page==0 else 0].grab_focus()
func preset(i):
	var logo=[draft.logo,draft.logo_at,draft.logo_size]   # a package changes the car, not the club
	if i<pointers.size():pointers[i].grab_focus()
	last_preset=i
	sure=false
	draft=C.fitting(id,C.normalize(C.PACKS[i]))
	draft.logo=logo[0]
	draft.logo_at=logo[1]
	draft.logo_size=logo[2]
	compare=false
	refresh()
	rev()
func change(index,key):
	if key=="logo" and index and not draft.logo and not draft.logo_size:
		draft.logo_size=5   # put on for the first time: a size that is seen
		pointers[2].to.call_deferred(5)
	draft[key]=index
	sure=false
	last_preset=-1
	compare=false
	if key in ["m_pipe","tips","wing","diff","m_rear","m_wing","m_top"]:view(.58)
	if key in ["air","low"]:view(1.57)
	if key in ["off_f","lean_f"]:view(2.75)
	if key in ["off_r","lean_r"]:view(.45)
	if key.begins_with("logo"):
		view(0.)
		height=.36
		zoom=.72
	if key in ["m_front","m_hood","m_eyes"]:view(2.66)
	if key in ["rim","caliper","spokes","sill","ring"]:view(1.48)
	if key=="lip":view(2.66)
	refresh()
	if page==6: rev()
func refresh():
	var a=initial if compare else draft
	Prefs.kit_trying=C.small(a)
	m._preview(id,true)
	frame=m.show_car.global_transform
	var spec=Garage.spec(id)
	var low=int(Prefs.trim(id).low)
	var was=C.result(id,C.normalize({}),0)
	var now=C.result(id,a,a.low%3 if a.low else low)
	info.text="%d ← %d حصان     عزم %d ← %d     ثبات %d ← %d%%\nآخرها %d ← %d كم/س     من ٠ لـ ١٠٠ في %.1f ← %.1f ث"%[roundi(was.hp),roundi(now.hp),roundi(was.nm),roundi(now.nm),roundi(was.calm*100),roundi(now.calm*100),roundi(was.top),roundi(now.top),was.zero,now.zero]
	if page==0 and last_preset>=0:title.text=Garage.spec(id).title+"  •  "+C.PRESETS[last_preset]
	else:title.text=Garage.spec(id).title
	var price=cost()
	pay.text=("تركيب  •  %s كوينز"%m._n(price) if price<=cash() else "ناقصك %s كوينز"%m._n(price-cash())) if price else "حفظ وتركيب"
	pay.disabled=price>cash() or compare
	message.text="بتشوف التجهيز المحفوظ  •  دوس قبل / بعد للرجوع" if compare else "معاك %s كوينز   •   اللي اشتريته قبل كده ببلاش"%m._n(cash())
	if page==9 and draft.air and not compare:message.text="إير ساسبنشن: "+("ارفع ونزّل من فوق الشاشة" if Prefs.phone_like() else "دوس مطوّل على U ترفع و I تنزّل")
	if page==0:
		for i in pointers.size():
			pointers[i].add_theme_stylebox_override("normal",m._flat(Color("304560") if last_preset==i else Color("272e3b"),9,2 if last_preset==i else 0,m.YELLOW))
	bench(a,spec)
	orbit()
func cost():return C.price(draft,owned,id,paid)
func cash():return club.profile.cash if paid else Wallet.coins
func slot(n,store):
	var f=ConfigFile.new()
	var file="user://tune_slots_test.cfg" if OS.get_environment("OH_CHECK")=="1" else "user://tune_slots.cfg"
	f.load(file)
	var key=str(n)
	if store:
		f.set_value(id,key,draft.duplicate())
		message.text="اتحفظ التصميم رقم "+key if f.save(file)==OK else "تعذّر الحفظ"
	elif f.has_section_key(id,key):
		compare=false
		last_preset=-1
		draft=C.fitting(id,C.normalize(f.get_value(id,key)))
		refresh()
	else:message.text="التصميم ده فاضي"
func confirm():
	if compare or cost()>cash():return
	if cost()>0 and not sure:
		sure=true
		pay.text="متأكد؟ دوس تاني  •  %s كوينز"%m._n(cost())
		return
	club.commit(paid,id,draft,cost())
	leave()
func bench(a,spec):
	if sound:sound.free()
	sound=Node.new()
	add_child(sound)
	eng=[]
	for j in 2:
		var p=AudioStreamPlayer.new()
		sound.add_child(p)
		p.bus="Cars"
		p.volume_db=-70.
		eng.append(p)
	mix=preload("res://visual/motor.gd").new()
	mix.connect_to(sound,eng,a,spec)
	if quiet():return
	for p in eng:p.play()
func rev():
	rev_left=0. if held_time>.33 else 1.32
	held_time=0.
func _input(e):
	if m.page_name!="workshop":return
	if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT and e.position.x<(m._wide()-794)*m._k():
		target-=e.relative.x*.008
		height=clampf(height+e.relative.y*.003,.035,.68)
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=maxf(.57,zoom-.055)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=minf(1.29,zoom+.055)
func orbit():
	var size=m.show_car.get_meta("size")
	m.show_car.global_basis=frame.basis*Basis(Vector3.UP,2.39-angle)
	var p=frame*Vector3(0,size.y*.52,0)
	var dist=(size.z*1.56+.68)*zoom*maxf(1.,1160./maxf(620.,m._wide()-790.))
	var pos=p+frame.basis*(Vector3(sin(2.39)*cos(height),sin(height),cos(2.39)*cos(height))*minf(dist,7.45))
	# Turn the display platform instead of putting the camera through the back wall.
	m.cam.fov=rad_to_deg(2.*atan(tan(deg_to_rad(18.5))*dist/minf(dist,7.45)))
	m.cam.look_at_from_position(pos,p)
	m.cam.translate_object_local(Vector3((.221-.026*cos(angle))*dist,(-.12 if page==9 else -.014)*dist,0))   # on the page of the wheels the car stands above the lower board
func _process(d):
	if not m or m.page_name!="workshop":return
	angle=lerp_angle(angle,target,1.-exp(-d*9.))
	orbit()
	if rev_down:held_time+=d
	rev_left=maxf(0.,rev_left-d)
	var red=Garage.spec(id).redline
	var gas=1. if Input.is_physical_key_pressed(KEY_R) or rev_down or rev_left>0 else .0
	rpm=lerpf(rpm,red*.977 if gas else (0. if Garage.spec(id).get("kind","")=="e" else 930.),1.-exp(-d*(3.9 if gas else 2.38)))
	mix.process(eng,rpm,red,gas,d)
	tach.text="RPM   %04d   /   %d"%[roundi(rpm),red]
