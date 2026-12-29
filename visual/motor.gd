extends RefCounted
# Shared mix for the bench and on-road Voice.
static var cache:={}
static func clip(key:String,loop:=false):
	if not cache.has(key):
		var a=load("res://visual/motors/"+key+".wav")
		if a:a=a.duplicate()   # through the importer: the wav itself is not in a finished build
		if a and loop:
			a.loop_mode=AudioStreamWAV.LOOP_FORWARD
			a.loop_end=int(a.get_length()*a.mix_rate)
		cache[key]=a
	return cache[key]
var bank=[]
var vehicle
var setup:Dictionary
var bank_id:int
var ev:=false
var lift:=0.
var cool:=0.
func connect_to(host,eng,settings,spec):
	setup=settings
	ev=spec.get("kind","")=="e"
	if host is Voice:vehicle=host.car
	bank_id=0 if ev else setup.get("engine",0)
	for j in 2:
		if bank_id>0: eng[j].stream=clip("motor%d_%d"%[bank_id,j],true)
		else: eng[j].stream=Voice.sound("eng_"+spec.get("sound","four")+["_low","_high"][j])
	for k in ["spool","pop","valve"]:
		var a=AudioStreamPlayer.new()
		host.add_child(a)
		a.bus="Cars"
		bank.append(a)
		if k=="spool" and not ev and setup.get("whistle",0)>0:
			a.stream=clip(k,true)
			a.volume_db=-70
			a.play()
func release(x:float):
	if ev or cool>0 or x<.36: return
	cool=.48
	if vehicle and setup.burble and x>.64:vehicle.set_meta("backfire",Time.get_ticks_msec()+65+30*setup.burble)
	for j in [1,2]:
		var choice=setup.get("burble" if j==1 else "valve",0)
		if choice==0: continue
		var p=bank[j]
		p.stream=clip(("pop" if j==1 else "valve")+str(choice-1))
		p.pitch_scale=.77+x*.29
		p.volume_db=(-10 if j==1 else -14)+linear_to_db(x)
		p.play()
func process(eng,rpm,redline,gas,d):
	var x=clampf(rpm/redline,0,1)
	if ev:
		Voice.whirr(eng,x,gas)
		return
	var pipe=setup.get("tone",0)
	if not pipe and setup.get("pipe",0):pipe=1 if setup.pipe==1 else 4
	var mix=smoothstep(.33,.70,x)
	var amp=(.5+.5*gas)*(.45+.55*x)*.74*[1.,1.02,1.08,.95,1.08][pipe]
	for j in 2:
		var tune=[[1.,1.],[.83,.88],[.69,.83],[1.08,1.145],[.79,1.06]][pipe][j]
		eng[j].pitch_scale=clampf(rpm/[2200.,5200.][j]*tune,.28,3.65)
		eng[j].volume_db=linear_to_db(maxf(.0008,amp*sqrt(mix if j else 1.-mix)))
	cool=maxf(0.,cool-d)
	if lift>.58 and gas<.48:release(x)
	lift=gas if gas>lift or gas<.48 else lift
	if bank[0].playing:
		bank[0].pitch_scale=.48+1.21*x
		bank[0].volume_db=linear_to_db(maxf(.0005,setup.whistle*.057*gas*x*x))
