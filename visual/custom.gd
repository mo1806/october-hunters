extends RefCounted
const Bmw=preload("res://visual/bmw_kit.gd")
const TABS=["باكدجات","الموتور","الثبات","البودي","الدهان","العجل والنور","الصوت","قطع BMW","اللوجو","الوقفة"]
# where the wheels stand: 0 leaves it to the car (a lowered one takes them in, Car.settle), then as it was built, and a centimetre or a degree at a time
const OFF=["تلقائي","أصلي","بره ١ سم","بره ٢ سم","بره ٣ سم","بره ٤ سم","بره ٥ سم","بره ٦ سم","بره ٧ سم","جوه ٧ سم","جوه ٦ سم","جوه ٥ سم","جوه ٤ سم","جوه ٣ سم","جوه ٢ سم","جوه ١ سم"]
const LEAN=["تلقائي","عدلة","١°","٢°","٣°","٤°","٥°","٦°","٧°","٨°","٩°","١٠°","١١°","١٢°","١٣°","١٤°","١٥°"]
const COLORS=["أصلي","أسود","أبيض","أزرق","برتقالي","أحمر","نعناعي","بنفسجي","دهبي","سماوي","فوشيا","زيتي","ليموني","فضي","نبيتي","بترولي","نحاسي"]
const HEX=["ffffff","11141b","f1f2f5","1742d3","f86414","d71931","12d5af","6124c4","e4b44b","17c7ff","ef318a","495b33","cefc38","aebaca","680d27","00606c","ba5934"]
const SETS=[
	[],
	[["turbo","التيربو",["أصلي","شارع","سباق","ضغط عالي"],1100],["ecu","برمجة الموتور",["أصلية","مرحلة ١","مرحلة ٢","مرحلة ٣"],430],["intake","سحب الهوا",["عادي","فلتر سبور","سحب بارد"],260],["pipe","تدفق الشكمان",["أصلي","سبور","مفتوح"],350],["gear","الفتيس",["أصلي","سريع","قصير","سرعة قصوى"],750],["nitro","شحنة النيترو",["أصلية","نص تانك","ممتلئة"],300]],
	[["spring","العفشة",["أصلية","رياضية","حلبة","مريحة"],550],["rubber","الكاوتش",["عادي","رياضي","شبه أملس","دريفت"],440],["brakes","الفرامل",["عادية","أداء عالي","سيراميك"],380],["assist","مانع الانزلاق",["المصنع","خفيف","قوي","مقفول"],140],["damper","المساعدين",["أصلي","ناعم","ناشف"],240]],
	[["wing","الجناح",["أصلي","صغير","سبور","GT","دورين"],0],["lip","الكسّاحة",["أصلية","شارع","حلبة","زعانف"],0],["sill","العتب",["أصلي","كاربون","خط لون","سباق"],0],["diff","الديفيوزر",["أصلي","٣ ريش","٥ ريش","٧ ريش"],0],["tips","مخارج الشكمان",["أصلية","مفرد","مزدوج","رباعي","وسطي"],0],["edge","لون التطعيم",COLORS,0]],
	[["paint","لون البودي",COLORS,0],["finish","الخامة",["الجراج","لامع","مط","ساتان","معدني","متغيّر","كاربون"],0],["wrap","الرسمة",["الجراج","سادة","خطين","خط جانبي","لونين","مربعات","لهب","رالي","برق","شطرنج","تمويه","موجة","سباق","هندسي"],0],["ink","لون الرسمة",COLORS,0],["roof","السقف",["أصلي","أسود","كاربون","لون الرسمة"],0],["glass","الفاميه",["أصلي","خفيف","غامق","أزرق","برونزي"],0]],
	[["rim","لون الجنط",COLORS,0],["spokes","تصميم الجنط",["أصلي","٥ أذرع","٧ أذرع","مزدوج","توربين","BBS RS","BBS LM","Volk TE37","BBS CH-R","BBS Super RS","Volk CE28","Volk ZE40","Volk G25","Enkei RPF1","Enkei 92","Work Meister S1","Work Equip 01","SSR Professor","Advan GT","Watanabe RS","OZ Ultraleggera","OZ Rally","OZ Superturismo","Fuchs","AMG Monoblock","Vossen CVT","Rotiform BLQ","HRE P101","Ronal Turbo"],0],["ring","حافة الجنط",COLORS,0],["caliper","الكاليبر",COLORS,0],["neon","نيون أرضي",COLORS,0],["power","قوة النيون",["متوسط","خافت","قوي"],0]],
	[["engine","صوت الموتور",["الأصلي","٤ سلندر","٦ سلندر","V8","٥ سلندر","بوكسر"],0],["tone","نغمة الشكمان",["تلقائي","سبور","عميق","حاد","مفتوح"],0],["whistle","صفارة التيربو",["مقفولة","خفيفة","متوسطة","قوية"],0],["valve","تنفيس التيربو",["أصلي","هسيس","متقطّع","رفرفة"],0],["burble","فرقعة الشكمان",["مقفولة","مفردة","مزدوجة","متتالية"],0]],
	Bmw.ROWS,
	[["logo","لوجو الزجاج الوراني",["من غير","أبيض كامل","أبيض وأحمر"],0],["logo_at","المكان",["في النص","فوق شمال ٤٥°","فوق يمين ٤٥°"],0],["logo_size","الحجم",["٢٠٪","٣٠٪","٤٠٪","٥٠٪","٦٠٪","٧٠٪","٨٠٪","٩٠٪","١٠٠٪"],0]],
	[["low","ارتفاع العربية",["الجراج","منخفض","عالي","أصلي"],0],["air","إير ساسبنشن",["من غير","مركّب"],0],["off_f","بُعد العجل قدام",OFF,0],["off_r","بُعد العجل ورا",OFF,0],["lean_f","ميلان العجل قدام",LEAN,0],["lean_r","ميلان العجل ورا",LEAN,0]]]
const PRESETS=["شارع أكتوبر","نص الليل","حلبة","دريفت","رالي","دهب وأسود","ثلج","الصاروخ"]
const PACKS=[
	{"paint":5,"wrap":2,"ink":1,"turbo":1,"gear":1,"spring":1,"pipe":1,"wing":2,"tips":2,"spokes":1,"lip":1,"sill":1,"rim":1,"valve":1,"whistle":1,"caliper":5},
	{"paint":7,"finish":5,"ink":9,"wrap":9,"wing":3,"glass":3,"tips":4,"diff":2,"spokes":3,"rim":1,"ring":9,"edge":9,"sill":2,"low":1,"neon":9,"engine":2,"tone":2,"burble":2,"turbo":2,"valve":3,"whistle":2},
	{"paint":2,"roof":2,"wrap":12,"ink":5,"edge":5,"lip":3,"wing":3,"gear":2,"turbo":2,"ecu":2,"brakes":2,"spring":2,"rubber":2,"damper":2,"sill":3,"diff":3,"tips":3,"rim":1,"spokes":2,"caliper":5,"engine":4,"tone":3,"valve":1,"burble":1},
	{"paint":4,"wrap":8,"ink":1,"turbo":2,"rubber":3,"assist":3,"valve":3,"whistle":3,"burble":3,"tone":4,"engine":2,"wing":4,"sill":2,"edge":2,"lip":2,"diff":2,"tips":1,"rim":2,"spokes":4,"neon":4,"pipe":2},
	{"paint":3,"wrap":7,"ink":12,"low":2,"spring":3,"rubber":1,"brakes":1,"turbo":1,"valve":2,"whistle":2,"wing":2,"rim":8,"spokes":3,"diff":1,"engine":5,"burble":2,"tips":1,"roof":3},
	{"paint":1,"edge":8,"ink":8,"wrap":3,"finish":4,"glass":4,"sill":2,"rim":8,"spokes":3,"neon":8,"power":1,"engine":3,"tone":2,"tips":3,"lip":2,"diff":2,"wing":1},
	{"paint":13,"finish":3,"ink":9,"wrap":11,"edge":9,"wing":1,"tips":2,"lip":1,"ring":9,"sill":2,"neon":9,"glass":3,"spokes":2,"caliper":9,"engine":4,"tone":1,"valve":1},
	{"paint":10,"finish":5,"roof":2,"wrap":13,"ink":12,"edge":12,"turbo":3,"ecu":3,"intake":2,"pipe":2,"gear":3,"nitro":2,"brakes":2,"rubber":2,"spring":2,"wing":4,"diff":3,"tips":3,"sill":3,"lip":3,"rim":1,"spokes":4,"caliper":12,"neon":12,"engine":3,"tone":4,"valve":3,"whistle":3,"burble":3}]
static func normalize(raw):
	var a={}
	for tab in SETS:
		for q in tab: a[q[0]]=clampi(int(raw.get(q[0],0)),0,q[2].size()-1)
	return a
static func small(raw):   # as kept and sent: the changed parts alone
	var a={}
	if raw is Dictionary:
		for k in raw:
			if not (raw[k] is int or raw[k] is float):return a
		var full=normalize(raw)
		for k in full:
			if full[k]:a[k]=full[k]
	return a
# ---- money: nothing that changes a car is free. Coins for the first step of a part on a small car; dearer cars take dearer parts
const COST={"turbo":6000,"ecu":2600,"intake":1300,"pipe":1900,"gear":3600,"nitro":1600,"spring":3000,"rubber":2400,"brakes":2800,"assist":900,"low":900,"damper":1600,"air":18000,
	"wing":1900,"lip":1300,"sill":1100,"diff":1200,"tips":800,"edge":600,"paint":1800,"finish":2000,"wrap":1500,"ink":600,"roof":1000,"glass":700,
	"rim":900,"spokes":2400,"ring":500,"caliper":600,"neon":1600,"power":200,"engine":1700,"tone":700,"whistle":800,"valve":900,"burble":1000,"logo":650,   # the same for every car and both colours; its place and size are free
	"m_front":3200,"m_rear":2800,"m_wing":3600,"m_hood":4200,"m_top":2600,"m_eyes":1300,"m_col":900,"m_pipe":1500,
	"s_paint":1800,"s_matt":2000,"s_rim":900,"s_low":900,"s_art":1500,"s_horn":500}
const STEPS=["turbo","ecu","intake","pipe","gear","rubber","brakes","nitro","wing","lip"]   # a higher step is a better part; elsewhere the choices are equals
static func cost(key,level,id,career):
	if level<=0 or not COST.has(key):return 0
	if key=="logo":return COST.logo
	if key=="roof" and level==2 and id=="f80":return 0   # the M3 left the factory with it
	var worth=maxf(4000.,Wallet.value(id))
	var k=clampf(sqrt(worth/9000.),.8,3.)*(1.+.8*(level-1) if key in STEPS else 1.)
	return int(snappedf(COST[key]*.65*k/(Wallet.RISE if career else 1.),50.))
static func missing(a,owned):   # the parts that are not paid yet
	var list=[]
	for k in a:
		if k=="logo" and (owned.has("logo1") or owned.has("logo2")):continue   # paid once, then either colour
		if a[k] and COST.has(k) and not owned.has(k+str(a[k])):list.append(k+str(a[k]))
	return list
static func price(a,owned,id,career):
	var total=0
	for q in missing(a,owned):total+=cost(q.rstrip("0123456789"),int(q.lstrip("abcdefghijklmnopqrstuvwxyz_")),id,career)
	return total
# ---- an electric car has no exhaust, no turbo and no gearbox: those parts do not exist for it
const PETROL=["turbo","intake","pipe","gear","tips","tone","whistle","valve","burble","engine"]
static func suits(id,key):return not (key in PETROL and Garage.spec(id).get("kind","")=="e" or key=="tips" and own_pipe(id) or key=="wing" and id=="p930" or key=="diff" and id=="sunny13")   # the tail of the 911 is its engine lid, the Sunny has a diffuser of its own
# Cars whose model has its own pipes keep them: ours would stand on top of them. The Evo's own can be taken off (visual/kit_panels.gd)
static func own_pipe(id):
	var d=preload("res://visual/exhaust.gd").table.get(id,{})
	return id!="evo9" and (d.get("own",false) or d.get("bore",false))
# Air suspension: how far this body may come down and still not lie on the road
static func air_drop(id):
	var p=preload("res://visual/aero.gd").profiles.get(id,{})
	var low=.18
	for k in ["sill","front","rear"]:
		for q in p.get(k,[]):low=minf(low,q[1])
	return clampf(low-.05,.05,.11)
static func fitting(id,a):
	var b=a.duplicate()
	for k in ["tips","wing","diff"]:
		if b.has(k) and not suits(id,k):b[k]=0
	for k in PETROL:
		if b.has(k) and not suits(id,k):b[k]=0
	return b
static func stance(a):   # for each axle: metres out, radians the top leans in; null = left to the car
	var o=[]
	for k in ["off_f","off_r"]:
		var i=int(a.get(k,0))
		o.append(null if i==0 else (i-1)*.01 if i<9 else (i-OFF.size())*.01)
	for k in ["lean_f","lean_r"]:
		var i=int(a.get(k,0))
		o.append(null if i==0 else deg_to_rad(i-1))
	return o
static func rgb(i):return Color(HEX[i])
static func torque(a):return (1.+[0.,.20,.30,.40][a.turbo])*(1.+.043*a.ecu)*(1.+.022*a.intake)*(1.+.03*a.pipe)
static func grip(a):return [1.,1.055,1.11,.87][a.rubber]
static func brake(a):return [1.,1.13,1.25][a.brakes]
static func trim(t,a):
	var tr=t.duplicate()
	if a.low:tr.low=a.low%3
	return tr
static func planted(a,low):   # how much steadier (or looser) the car gets at speed
	return [0.,.13,.21,-.10][a.spring]+[0.,-.09,.10][a.damper]+[0.,.05,-.08][low]+[0.,.04,.07,-.06][a.rubber]+[0.,.02,.05,.10,.12][a.wing]+(.05+.01*a.m_wing if a.m_wing else 0.)+.012*(a.lip+a.diff)+.04*a.air
static func tune(s,a,low,condition=100):   # the car's own numbers with the parts on; also what the workshop shows before anything is bought
	var k=torque(a)*(.76+.0024*condition)
	s.torque*=k
	if s.has("hp"):s.hp*=k
	s.final*=[1.,1.085,1.18,.91][a.gear]
	if a.gear:s.shift=minf(s.get("shift",.22),1.)*[1.,.55,.45,.65][a.gear]
	s.mu*=grip(a)
	s.brake*=brake(a)
	s.stop=[1.,1.05,1.10][a.brakes]
	s.calm=clampf(s.get("calm",.7)+planted(a,low),.02,1.)
	s.down=s.get("down",0.)+[0.,.10,.20,.38,.48][a.wing]+.07*a.m_wing+.03*a.lip+.02*a.diff
	s.cda=s.get("cda",.68)+[0.,.006,.016,.04,.05][a.wing]+(.03 if a.m_wing>3 else 0.)
	s.bar=s.get("bar",.9)*[1.,1.25,1.5,.8][a.spring]
	s.damp=s.get("damp",1.)*[1.,.82,1.19][a.damper]
	if s.has("lim") and a.ecu>1 and s.kind!="e":s.erase("lim")   # the electronic limiter: a petrol car loses it from step 2 on, the electric one stays locked
	return s
static func result(id,a,low):   # what the parts really do
	a=fitting(id,a)
	var s=Garage.spec(id).duplicate(true)
	s.final=Bench.final(s,Bench.R)
	tune(s,a,low)
	var b=Bench.run(s,s.final)
	b.hp=s.get("hp",0.);b.nm=s.torque;b.calm=s.calm;b.mu=s.mu;b.brake=s.brake*s.stop
	return b
static func apply(c,a,condition,low=0):
	a=fitting(c.id,a)
	if a.low:low=a.low%3
	c.spec=tune(c.spec.duplicate(true),a,low,condition)
	c.mu_=c.spec.mu
	c.calm=c.spec.calm
	c.peak_=deg_to_rad(lerpf(10.,6.4,c.calm))
	c.tc_=[c.tc_,.25,.92,0.][a.assist]
	if a.nitro:c.nitro=[.35,.5,1.][a.nitro]
	for wheel in c.wheels:
		var k=[1.,1.24,1.46,.87][a.spring]
		wheel.k*=k
		wheel.rest/=k
		wheel.c*=sqrt(k)
static func _plain(ms,a):	# phones: the short paint program knows six drawings, matt, metal and one colour
	for mat in ms:
		if mat.get_meta("kind","")!="paint":continue
		if a.wrap>6:mat.set_shader_parameter("art",[2.,2.,4.,4.,3.,2.,5.][mini(a.wrap-7,6)])
		if a.finish==3:mat.set_shader_parameter("matt",1.)
		if not mat.has_meta("metal0"):mat.set_meta("metal0",mat.get_shader_parameter("metal"))
		mat.set_shader_parameter("metal",.72 if a.finish in [4,5] else mat.get_meta("metal0"))
		if a.finish==6:mat.set_shader_parameter("paint",Color(.13,.13,.135))
# panes the models came without, seen only once the rest is black: corners seen from outside, clockwise from the bottom left; true = on both sides
const GAPS={
	"logan":[[false,Vector3(.17,1.13,-.845),Vector3(.17,1.435,-.385),Vector3(-.17,1.435,-.385),Vector3(-.17,1.13,-.845)]],
	"jact5":[[false,Vector3(.57,1.30,-.835),Vector3(.57,1.39,-.665),Vector3(.45,1.39,-.68),Vector3(.45,1.30,-.85)]],
	"formentor":[[true,Vector3(.615,1.17,1.36),Vector3(.555,1.345,1.36),Vector3(.555,1.345,1.03),Vector3(.615,1.17,1.03)]]}
static func _gaps(n,id,mat):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for g in GAPS[id]:
		for side in ([1.,-1.] if g[0] else [1.]):
			var p=g.slice(1).map(func(v):return v*Vector3(side,1,1))
			var out=(p[2]-p[0]).cross(p[1]-p[0]).normalized()
			if out.dot(p[0]-Vector3(0,.9,.2))<0:
				out=-out
				p.reverse()
			for k in [0,1,2,0,2,3]:
				st.set_normal(out)
				st.set_uv(Vector2.ZERO)
				st.add_vertex(p[k])
	var m=MeshInstance3D.new()
	m.name="Film"
	m.mesh=st.commit()
	m.material_override=mat
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	m.visibility_range_end=n.get_node("Body").visibility_range_end
	n.add_child(m)
static func dress(n,ms,id,a):
	if a.is_empty():return
	a=fitting(id,a)
	var old=n.get_node_or_null("Custom")
	if old:old.free()
	old=n.get_node_or_null("Film")
	if old:old.free()
	for mat in ms:
		var kind=mat.get_meta("kind","")
		if kind in ["paint","far"] and a.paint:mat.set_shader_parameter("paint",rgb(a.paint))
		if kind=="paint":
			if a.wrap:mat.set_shader_parameter("art",float(a.wrap-1))
			if a.finish:mat.set_shader_parameter("matt",float(a.finish==2))
			mat.set_shader_parameter("finish",a.finish)
			mat.set_shader_parameter("top_style",a.roof)
			mat.set_shader_parameter("roof_y",n.get_meta("size").y*.83)
			mat.set_shader_parameter("ink_custom",rgb(a.ink) if a.ink else Color(0,0,0,0))
		if kind=="glass" and a.glass:
			mat.shader=preload("res://shaders/car_film.gdshader") if a.glass==2 else preload("res://shaders/car_glass.gdshader")
			mat.set_shader_parameter("alpha",[.5,.56,.46,.61,.62][a.glass])
			var q=preload("res://visual/logo.gd").of(id)
			if a.glass==2:mat.set_shader_parameter("pane_low",0. if q.is_empty() or id in ["carens","punto","gclass"] else q.at[0]+q.up[0]*q.from-.01)   # those three: the side or rear glass goes lower, and their lamps are no glass
			if a.glass==2 and GAPS.has(id) and not n.has_node("Film"):_gaps(n,id,mat)
			mat.set_shader_parameter("tint",Color(["151719","29333a","000000","164264","603821"][a.glass]))
		if a.rim and Car.is_rim(mat):
			var col=rgb(a.rim)
			mat.set_shader_parameter("rim",Vector4(col.r,col.g,col.b,1.))
	if RenderingServer.get_current_rendering_method()=="mobile":_plain(ms,a)
	preload("res://visual/logo.gd").fit(n,ms,id,a)
	a=Bmw.fit(n,ms,id,a)
	var aero=preload("res://visual/aero.gd").new()
	if Bmw.has(id):aero.carbon=Bmw.coat(ms,a)   # one colour for all that is fitted
	aero.build(n,id,a,HEX)
