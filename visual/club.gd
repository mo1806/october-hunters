extends Node
var m
var path := "user://career.cfg"
var profile := {"cash":1600,"xp":0,"wins":0,"events":0,"id":"aveo","cars":{"aveo":84},"parts":{}}
var market_id := "logan"
var status := ""
var way_back := Callable()     # where the open car was reached from
const Custom=preload("res://visual/custom.gd")
const SPOTS := [["مول العرب",300,122,0.0,Vector3(43,3,46),Vector3(64,8,5)],["أركان بلازا",3800,136,0.0,Vector3(-2,3,42),Vector3(28,10.7,0)],["هايبر وان",5796,184,0.0,Vector3(-14,4.9,68),Vector3(0,9,0)],["المحطة",866,-44,PI,Vector3(-8,2,20),Vector3(1,2,4)]]
func _ready():
	process_mode=PROCESS_MODE_ALWAYS
	process_priority=25
	if OS.get_environment("OH_CHECK")=="1": path="user://career_test.cfg"
	load_()
func load_():
	var f:=ConfigFile.new()
	var p=f.get_value("career","data",null) if Wallet.fetch(f,path)==OK else null
	# 0.5 without its updates forgets everything when it does not know the car of the career, and writes that down. It knows nothing of the
	# second file: a career without our mark beside a second file that has one was wiped (or played on in 0.5 from nothing)
	var g:=ConfigFile.new()
	var k=g.get_value("career","data",null) if Wallet.fetch(g,spare())==OK else null
	if k is Dictionary and k.get("cars") is Dictionary and not (p is Dictionary and p.get("mark",0)>=k.get("mark",0)): p=k
	if p is Dictionary and p.get("cars") is Dictionary: take(p)
func spare(): return path.get_basename()+"_keep.cfg"
func take(p):   # cars this version does not know wait aside with their parts, until one that knows them comes
	var away=p.get("away",{}).duplicate()
	away.merge(p.cars)
	var cars={}
	for id in away.keys():
		var now=Garage.GONE.get(id,id)
		if not Garage.SPECS.has(now): continue
		if not cars.has(now): cars[now]=away[id]
		away.erase(id)
	if cars.is_empty(): cars["aveo"]=84
	profile.merge(p,true)
	profile.cars=cars
	profile.away=away
	if not cars.has(profile.id): profile.id=cars.keys()[0]
func save():
	profile.mark=int(profile.get("mark",0))+1
	var f:=ConfigFile.new()
	f.set_value("career","data",profile)
	Wallet.keep(f,spare())
	status="" if Wallet.keep(f,path)==OK else "تعذّر حفظ التقدم"
func panel(title,back,id="",width=690):
	m._page(0.05,"club")
	if id!="" and title.begins_with("طريق البطل"): Prefs.kit_trying=Custom.small(config_for(true,id))
	m._preview(id)
	m.show_car.show()
	m._head(title,back)
	m._hints([["↑ ↓","اختار"],["Enter","تمام"],["Esc","رجوع"]])
	return m._box(64,174,width)
func home():
	if m.world.ready_for!=0 or not m.world.pieces.has(2):
		if m.show_car: m.show_car.queue_free(); m.show_car=null
		await m._travel(0)
	m.eye[2]=0.0
	m.pose="main"
	Weather.apply(m.world,5)
	m._page(0.0,"club")
	m._preview()
	m.show_car.show()
	m._head("عالم أكتوبر",m._menu)
	m._lens()
	m._tile(64,140,860,400,"career","طريق البطل","ابدأ من الصفر، واكسب فلوس وسمعة",career,0,3,true)
	m._tile(64,554,423,330,"meet","تجمّع صحابك","في ساحة مول العرب",meet,1,3)
	m._tile(501,554,423,330,"visits","معالم المدينة","لفّ على الأماكن المشهورة",visit,2,3)
	var v=m._box(64,900,860)
	v.get_parent().add_theme_stylebox_override("panel",m._flat(Color("101d2deb"),10,1.5,Color("c2dae750"),12,8))
	var cine=m._row(v,"التصوير السينمائي"+("  (من قايمة الوقفة)" if Prefs.phone_like() else ""),["شغال","مقفول"],0 if Prefs.d.cinema else 1,func(i): Prefs.d.cinema=i==0; Prefs.save())
	var ti=m._tiles()
	m._grid([[ti[0]],ti.slice(1),[cine]])
	m._hints([["الأسهم","اختار"],["Enter","تمام"],["Esc","رجوع"],["P","صوّر وإنت سايق"]])
func funds(v):
	m._text(v,"فلوس طريق البطل %s    •    %d سمعة    •    %d فوز"%[m._n(profile.cash),profile.xp,profile.wins],29,m.YELLOW,true,true)
	if status: m._text(v,status,24,m.YELLOW,true)
func rank_id(): return mini(4,int(profile.xp/100.0))
func career():
	var p=profile
	var v=panel("طريق البطل  /  "+["مبتدئ","هاوي","منافس","محترف","بطل أكتوبر"][rank_id()],home,p.id,735)
	funds(v)
	if rank_id()<4: m._text(v,"فاضل %d سمعة للمستوى اللي بعده"%(100-p.xp%100),23,m.SOFT,true)
	var cars=p.cars.keys()
	m._row(v,"عربيتك",cars.map(func(id): return Garage.spec(id).title),cars.find(p.id),choose,false,true)
	m._text(v,"الحالة %d%%   •   %d تعديل"%[p.cars[p.id],Custom.small(config_for(true,p.id)).size()],26,m.PALE,true)
	m._sign(v,"سباق رقم %d   •   %d متر"%[p.events+1,how_far()],start_event,true,92)
	m._btn(v,"ورشة التعديل",tune.bind(true))
	m._btn(v,"سوق المستعمل",market)
	m._btn(v,"صيانة كاملة  •  %s"%m._n(repair_cost()),repair).disabled=p.cars[p.id]>=100 or p.cash<repair_cost()
	m._btn(v,"بيع  •  %s"%m._n(sell_price()),confirm_sale).disabled=cars.size()<2
func choose(i):
	profile.id=profile.cars.keys()[i]
	save()
	career()
func repair_cost(): return (100-profile.cars[profile.id])*12
func repair():
	if profile.cash<repair_cost(): return
	profile.cash-=repair_cost()
	profile.cars[profile.id]=100
	save()
	career()
func quote(id,condition): return roundi(maxi(1800,int(Wallet.value(id)/Wallet.RISE*1.2))*(.24+.006*condition))
func sell_price(): return int(.62*quote(profile.id,profile.cars[profile.id]))
func confirm_sale():
	var v=panel("بيع العربية",career,profile.id)
	m._text(v,Garage.spec(profile.id).title,32,m.YELLOW,true)
	m._text(v,"هتبيع العربية بكل تعديلاتها مقابل %s"%m._n(sell_price()),26)
	m._btn(v,"إلغاء",career,true)
	m._btn(v,"تأكيد البيع",sell)
func sell():
	if profile.cars.size()<2: return
	profile.cash+=sell_price()
	profile.cars.erase(profile.id)
	profile.parts.erase(profile.id)
	profile.get("setups",{}).erase(profile.id)
	profile.get("purchased",{}).erase(profile.id)
	choose(0)
func condition(): return 48+posmod(hash(market_id)+profile.events*17,51)
func listings(): return Wallet.ranked().filter(func(id): return not profile.cars.has(id))
func market(index:=-1):
	var ids=listings()
	if not ids: return career()
	if index>=0 or not ids.has(market_id): market_id=ids[maxi(index,0)]
	var v=panel("سوق المستعمل",career,market_id,740)
	funds(v)
	m._row(v,"المعروض",ids.map(func(id):return Garage.spec(id).title),ids.find(market_id),market,true,true)
	var s=Garage.spec(market_id)
	m._text(v,"%d نيوتن متر    •    %d كجم    •    %s"%[s.torque,s.mass,s.drive.to_upper()],26,m.PALE,true)
	m._text(v,"الحالة %d%%    •    %s كم"%[condition(),m._n((104-condition())*2950)],34,m.YELLOW,true,true)
	var price=quote(market_id,condition())
	m._btn(v,"شراء وركوب  •  %s"%m._n(price),buy).disabled=price>profile.cash
	m._text(v,"العروض بتتغيّر بعد كل سباق",24,m.SOFT,true)
func buy():
	var price=quote(market_id,condition())
	if profile.cars.has(market_id) or price>profile.cash: return
	profile.cash-=price
	profile.cars[market_id]=condition()
	profile.id=market_id
	save()
	career()
func parts(_paid,id): return profile.parts.get(id,[false,false,false,false])
func config_for(paid,id):   # everything in the workshop for this car. The own garage keeps it with the other changes, the career by itself
	if not paid: return Custom.normalize(Garage.trim(Prefs.d.trims.get(id,{})).kit)
	var saved=profile.get("setups",{}).get(id,{})
	if not saved.is_empty(): return Custom.normalize(saved)
	var old=parts(true,id)
	return Custom.normalize({"turbo":int(old[0]),"gear":int(old[1]),"spring":int(old[2]),"pipe":int(old[3])})
func owned_for(id,paid=true):
	if not paid:return Wallet.parts(id)
	var owned=profile.get("purchased",{}).get(id,[]).duplicate()
	var a=config_for(true,id)
	for k in a:
		if a[k] and not owned.has(k+str(a[k])): owned.append(k+str(a[k]))
	return owned
func commit(paid,id,a,price):
	if not paid:
		if not Wallet.buy_parts(id,Custom.missing(a,Wallet.parts(id)),id):return
		var t=Garage.trim(Prefs.d.trims.get(id,{}))
		if t.kit.get("low",0)>0 and not a.low: t.low=0
		t.kit=Custom.small(a)
		Prefs.d.trims[id]=t
		Prefs.save()
		m.net.update()
		return
	var owned=owned_for(id)
	if price!=Custom.price(a,owned,id,true) or price>profile.cash: return
	for k in a:
		if a[k] and not owned.has(k+str(a[k])): owned.append(k+str(a[k]))
	profile.cash-=price
	if not profile.has("setups"): profile.setups={}
	if not profile.has("purchased"): profile.purchased={}
	profile.setups[id]=a.duplicate()
	profile.purchased[id]=owned
	profile.parts[id]=[a.turbo>0,a.gear>0,a.spring>0,a.pipe>0]
	save()
func open_workshop(id,paid,back): preload("res://visual/workshop.gd").new().start(self,id,paid,back)
func tune(paid:=false): open_workshop(profile.id if paid else Prefs.d.car,paid,career if paid else home)
func length_m(): return [550,1150,1900,3400,4650][rank_id()]
func roam(): m._choose("roam")
func start_event(): m._choose("career")
func how_far(): return [length_m(),1000,2000,3500,4650][clampi(Prefs.d.job_far,0,4)]
func launch(paid,auto:=false):
	var id=profile.id if paid else Prefs.d.car
	var cfg={"mode":"solo","seed":randi()%90000,"traffic":Prefs.CROWD[Prefs.d.traffic],"level":(mini(2,rank_id()/2) if Prefs.d.job_level==0 else Prefs.d.job_level-1) if paid else Prefs.d.level,"damage":Prefs.breaks(),"radar":Prefs.d.radar,"throws":Prefs.d.throws,"bump":Prefs.d.bump,"stage":0,"sky":Prefs.d.sky,"auto":auto,"roam":not paid,"career":paid}
	var list=[{"name":Prefs.d.name,"car":id,"paint":Prefs.d.paint,"trim":Prefs.trim(id),"human":true,"mate":Prefs.d.mate,"look":Prefs.d.look}]
	if Prefs.d.mate: list[0]["mate_look"]=Prefs.d.mate_look
	if paid:
		cfg.route={"a":7065.2,"b":7065.2+how_far(),"from":"زايد","to":"تحدي أكتوبر","name":"طريق البطل"}
		for i in (1+rank_id()/2 if Prefs.d.job_with==0 else Prefs.d.job_with):
			list.append({"name":["شادي","حازم","نور","كيمو","بوجي","زيزو","ميدو"][i%7],"car":["aveo","logan","carens","corolla22","e36"][rank_id()],"human":false,"paint":(i+1)%Garage.PAINTS.size()})
	else:
		cfg.stage=5
		cfg.route=m.world.STAGES[5]
		cfg.from=PLACES[clampi(Prefs.d.roam_at,0,PLACES.size()-1)][1]
		for i in Prefs.d.roam_with: list.append({"name":["حودة","كيمو","بوجي","زيزو","شيكا","تامر","ميدو"][i%7],"car":Garage.SPECS.keys()[randi()%Garage.SPECS.size()],"human":false,"mate":true,"paint":randi()%Garage.PAINTS.size()})
	m._launch(cfg,list)
func award(r):
	var win=r.place==1
	var prize=400+rank_id()*200+(650 if win else 0)
	var points=60 if win else 25
	profile.events+=1
	profile.xp+=points
	profile.cash+=prize
	if win: profile.wins+=1
	profile.cars[profile.id]=maxi(25,profile.cars[profile.id]-2-mini(20,r.crashes*3))
	save()
	return "فلوس طريق البطل +%d    •    +%d سمعة    •    الحالة %d%%  %s"%[prize,points,profile.cars[profile.id],status]
func frame(i):
	var s=SPOTS[i]
	var t:Transform3D=m.world.face(s[1]+m.world.base(),s[2],0,s[3])
	t.origin.y=0
	return t
func visit(i:=0):
	m._page(0,"visits")
	m.show_car.hide()
	m._head("معالم المدينة",home)
	var v=m._box(56,200,360,true)
	for j in SPOTS.size(): m._btn(v,SPOTS[j][0],visit.bind(j),i==j)
	m._btn(v,"ممشى زايد",m._walk)
	m._btn(v,"نهار / ليل",func(): Weather.apply(m.world,0 if Weather.kind==1 else 1))
	var t=frame(i)
	m.cam.attributes=null
	m.cam.fov=45
	m.cam.global_position=t*SPOTS[i][4]
	m.cam.look_at(t*SPOTS[i][5])
var shooting:=false
var angle:=.75
var pitch:=.24
var distance:=6.3
var focus:=.82
var lens:CameraAttributesPractical
var notice:Label
func photo():
	if shooting or not m.race or m.race.state=="done" or m.race.cfg.mode!="solo" or m.film: return
	shooting=true
	get_tree().paused=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	m.race.views.hide()
	var car=m.race.racers[0].car
	if car.pilot: car.pilot.headless(false)
	if car.cabin: car.cabin.live(false,car)
	m.cam.cull_mask=m.race.cams.values()[0].cull_mask
	if m.pads: m.pads.hide()
	m._page(0,"photo")
	m.page.get_child(0).hide()
	m._head("وضع التصوير",leave_photo)
	m.cam.make_current()
	m.cam.fov=39
	lens=CameraAttributesPractical.new()
	lens.dof_blur_far_enabled=true
	lens.dof_blur_far_transition=6
	lens.dof_blur_amount=.09
	m.cam.attributes=lens
	orbit()
	var v=m._box(60,839,1000)
	notice=m._text(v,"اسحب للتدوير. بعد الإخفاء دوس على الشاشة عشان الزراير ترجع" if Prefs.phone_like() else "اسحب للتدوير  •  البكرة للتقريب  •  Q و E للعدسة  •  ↑ ↓ للإضاءة",25,m.PALE,true)
	var row=HBoxContainer.new()
	v.add_child(row)
	m._btn(row,"احفظ الصورة"+("" if Prefs.phone_like() else "  •  F8"),capture)
	m._btn(row,"عزل الخلفية",func(): lens.dof_blur_far_enabled=not lens.dof_blur_far_enabled)
	m._btn(row,"إخفاء"+("" if Prefs.phone_like() else "  •  H"),func(): m.ui.hide())
func leave_photo():
	shooting=false
	m.ui.show()
	m.cam.attributes=null
	m.cam.cull_mask=0xfffff
	m.race.cams.values()[0].make_current()
	m.race.views.show()
	if m.pads: m.pads.show()
	m._resume()
func orbit():
	var c=m.race.racers[0].car
	var target:Vector3=c.global_position+Vector3.UP*focus
	var pos=target+c.global_basis.orthonormalized()*(Vector3.BACK.rotated(Vector3.RIGHT,-pitch).rotated(Vector3.UP,angle))*distance
	pos.y=maxf(c.global_position.y+.16,pos.y)
	m.cam.look_at_from_position(pos,target)
	lens.dof_blur_far_distance=distance+1.6
func capture():
	var dir=OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if OS.get_environment("OH_CHECK")=="1": dir=OS.get_environment("OUT")
	if not DirAccess.dir_exists_absolute(dir): DirAccess.make_dir_recursive_absolute(dir)
	var file="October-%s-%d.png"%[Time.get_datetime_string_from_system().replace(":","-"),Time.get_ticks_msec()]
	var shown=m.ui.visible
	m.ui.hide()
	RenderingServer.force_draw(false)
	var result=get_viewport().get_texture().get_image().save_png(dir.path_join(file))
	m.ui.visible=shown
	notice.text="اتحفظت في الصور  •  "+file if result==OK else "الملف متحفظش"
func _input(e):
	if not m.race: return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_F:
				if not m.page and is_instance_valid(m.fuel) and m.fuel.near_pump(): m.fuel.open()
			KEY_P:
				if shooting: leave_photo()
				elif not m.page: photo()
			KEY_H: if shooting: m.ui.visible=not m.ui.visible
			KEY_F8: if shooting: capture()
	if not shooting: return
	if not m.ui.visible and Prefs.phone_like() and (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:   # a phone has no H to bring them back
		m.ui.show()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
		angle-=e.relative.x*.006
		pitch=clampf(pitch+e.relative.y*.005,-.12,1.45)
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: distance=maxf(2.4,distance-.4)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: distance=minf(24,distance+.4)
func _process(d):
	if shooting:
		m.cam.fov=clampf(m.cam.fov+32*d*(float(Input.is_physical_key_pressed(KEY_E))-float(Input.is_physical_key_pressed(KEY_Q))),14,87)
		lens.exposure_multiplier=clampf(lens.exposure_multiplier+d*(float(Input.is_key_pressed(KEY_UP))-float(Input.is_key_pressed(KEY_DOWN))),.25,3)
		orbit()
	if room: refresh(d)

var room
var lineup:Node3D
var roster:Label
var displayed:=[]
func meet():
	m._page(0,"meet")
	m.show_car.hide()
	m._head("تجمّع مول العرب",close_meet)
	m.cam.attributes=null
	lineup=Node3D.new()
	m.world.add_child(lineup)
	lineup.global_transform=frame(0).translated_local(Vector3(60,.24,23))
	room=preload("res://visual/meet.gd").new()
	room.mine={"car":Prefs.d.car,"paint":Prefs.d.paint,"name":Prefs.d.name}
	var v=m._box(62,754,925)
	roster=m._text(v,"",24,m.PALE,true)
	var row=HBoxContainer.new()
	v.add_child(row)
	var nickname=LineEdit.new()
	nickname.text=Prefs.d.name
	nickname.max_length=12
	nickname.custom_minimum_size.x=173*m._k()
	nickname.text_changed.connect(func(s): room.mine.name=s if s.strip_edges()!="" else Prefs.d.name)
	row.add_child(nickname)
	var ip=LineEdit.new()
	ip.placeholder_text="192.168.1.20"
	ip.custom_minimum_size.x=249*m._k()
	ip.max_length=15
	row.add_child(ip)
	m._btn(row,"استضافة",func(): room.open(""),true)
	m._btn(row,"انضمام",func():
		if ip.text.strip_edges()!="": room.open(ip.text.strip_edges())
		else: room.status="اكتب عنوان صاحبك الأول")
	m._text(v,"على نفس الواي فاي  •  عنوانك "+m._ip()+"   •   لحد ٥ عربيات",23,m.SOFT,true)
	refresh(0)
func refresh(d):
	room.tick(d)
	var a=room.cars()
	roster.text=room.status+"    •    "+"  /  ".join(a.map(func(q):return q.name))
	if a==displayed: return
	displayed=a.duplicate(true)
	for n in lineup.get_children(): if n.name!="Crowd": n.queue_free()
	if not lineup.has_node("Crowd"): crowd()
	var t=lineup.global_transform
	for i in a.size():
		var q=a[i]
		var car=Car.model(q.car,Garage.PAINTS[q.paint],.04).node
		lineup.add_child(car)
		car.position.x=(i-(a.size()-1)*.5)*3.45
		car.rotation.y=PI-.34
		Build.box(lineup,Vector3(.09,.018,5.5),Vector3(car.position.x-1.73,-.004,0),Build.flat(Color.WHITE,.75))
	Build.box(lineup,Vector3(26,.15,18),Vector3(0,-.083,0),Build.flat(Color("494a4e"),.64))
	m.cam.fov=43
	m.cam.look_at_from_position(t*Vector3(-3,1.55+a.size()*.33,5.4+a.size()*1.78),t*Vector3(.7,.7,-.7))
func crowd():   # who else came: parked cars with an open space in front of them, people standing about, lamps over the rows
	var c=Node3D.new()
	c.name="Crowd"
	lineup.add_child(c)
	var white=Build.flat(Color.WHITE,.75)
	var ids=["e36","corolla80","golf4","lada2107b","mazda3","w124"]
	var phone=Prefs.phone_like() or Prefs.d.quality==0
	for i in 3 if phone else 6:
		var car=Car.model(ids[i],Garage.PAINTS[(i*3+1)%Garage.PAINTS.size()],.12).node
		c.add_child(car)
		car.position=Vector3([-5.6,6.9,-9.2,10.5,-12.8,14.1][i],0,-7.4)
		car.rotation.y=PI+[.10,-.16,.22,-.05,.12,-.2][i]
	for i in 10: Build.box(c,Vector3(.09,.018,5.2),Vector3(-14.6+i*3.45,-.004,-7.4),white)
	Build.box(c,Vector3(44,.15,11),Vector3(0,-.084,-7.4),Build.flat(Color("494a4e"),.64))
	var rng=RandomNumberGenerator.new()
	rng.seed=26
	for q in [[-3.4,-4.4,3],[4.4,-3.7,3],[-7.6,-3.6,2],[8.6,-4.0,3],[.6,-6.6,2]]:   # small groups that look at each other
		for k in q[2]:
			var a=TAU*k/q[2]+rng.randf()
			var man=MeshInstance3D.new()
			man.mesh=Walkers.figure(Person.LOOKS[rng.randi()%5],1+rng.randi()%3)
			man.position=Vector3(q[0]+sin(a)*.62,0,q[1]+cos(a)*.62)
			man.rotation.y=a+PI
			c.add_child(man)
	for x in [-9.,9.]:
		Build.box(c,Vector3(.13,6.2,.13),Vector3(x,3.1,-10.4),Build.flat(Color("2b2d31"),.5,.6))
		Build.box(c,Vector3(1.5,.07,.24),Vector3(x,6.2,-10.0),Build.flat(Color("2b2d31"),.5,.6))
		var lamp=SpotLight3D.new()
		lamp.position=Vector3(x*.8,6.1,-6.5)
		lamp.rotation.x=-PI/2
		lamp.spot_range=11
		lamp.spot_angle=62
		lamp.light_color=Color(1,.86,.68)
		lamp.light_energy=6. if Weather.night>.5 else 1.4
		c.add_child(lamp)
func close_meet():
	room.close()
	room=null
	displayed=[]
	lineup.queue_free()
	home()
const OPENS := ["evo9","carens","corolla22","cerato","elantra","sunny17","sunny16","sentra","aveo","lancermid"]
var on_lift:=""
func open_car(id,back): way_back=back; service(id)
func opens():   # the cut for the other cars makes the paint program longer, and phones have refused longer ones (shaders/car_common.gdshaderinc)
	return ["evo9"] if RenderingServer.get_current_rendering_method()=="mobile" else OPENS
func service(id:=""):
	if not opens().has(id): id=""
	if id=="": id=Prefs.d.car if opens().has(Prefs.d.car) else on_lift if opens().has(on_lift) else opens()[0] if opens().size()==1 else "carens"
	on_lift=id
	m._page(.02,"service")
	m._head(Garage.SPECS[id].title,way_back if way_back.is_valid() else home)
	m._preview(id,true)
	var v=m._box(60,195,425)
	var kit=(preload("res://visual/service.gd") if id=="evo9" else preload("res://visual/doors.gd")).new()
	kit.name="Service"
	if id!="evo9":
		kit.id=id
		kit.coat=Garage.PAINTS[Prefs.d["paint" if m.who==0 else "paint2"]]
	m.show_car.add_child(kit)
	kit.build(m.show_car,m.cam)
	for i in 4: if i<3 or id!="lancermid": m._btn(v,["الكبوت والموتور","الأبواب الأمامية","الأبواب الخلفية","الشنطة"][i],kit.toggle.bind(i),i==0)
	m._btn(v,"اقفل الكل",kit.reset)
	if opens().size()>1: m._btn(v,"عربية تانية",func(): service(OPENS[(OPENS.find(id)+1)%OPENS.size()]))
const PLACES := [["مدخل أكتوبر",170.],["جامعة ماست",5050.],["مول العرب",6210.],["المحطة",6740.],["ممشى زايد",7065.],["أركان",9670.],["هايبر وان",11650.],["ميدان لبنان",29200.]]
func map_page():
	m._page(.37,"map")
	var v=m._mid(630)
	m._text(v,"انتقال على المحور",43,m.YELLOW,true,true)
	for spot in PLACES:
		m._btn(v,spot[0],jump.bind(spot[1]))
	m._btn(v,"كمل السواقة",m._resume,true)
func jump(s):
	var race=m.race
	var world=m.world
	var piece=world.piece_at(s)
	if not world.pieces.has(piece):
		m._page(.78,"loading_map")
		m._text(m._mid(560),"بنجهّز الطريق…",36,m.YELLOW,true)
		world.hold=true
		world.wanted.clear()
		world.wanted.append(piece)
		world._start()
		while not world.pieces.has(piece) and not m.quitting:
			await get_tree().process_frame
			world._step(true)
		world.hold=false
		if m.quitting or not m.race: return
	var r=race.racers[0]
	r.s=s
	race.reset(r)
	r.car.put(race.lane.frame(s,-1.8))
	r.car.reset_physics_interpolation()
	race.traffic.place[r.car]=[s,-1.8]
	m._resume()
