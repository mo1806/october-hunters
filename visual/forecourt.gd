extends Node3D
# All moving pieces stay below this node so the static district batch cannot absorb them.
var bays:=[]
var serving:=false
var active_car:Node3D
var original:Node3D
var clock:=0.
var near_check:=0.
var nearby:=false
var hose_mat:=Build.flat(Color("131820"),.75)
var grip_mat:=Build.flat(Color("23a55d"),.35)
func setup():
	name="Forecourt"
	process_mode=Node.PROCESS_MODE_ALWAYS
	for j in 3:
		var root:=Node3D.new()
		add_child(root)
		root.position.x=-12+12*j
		var v:Node3D=Car.model(["aveo","corolla22","e36"][j],Garage.PAINTS[j+1],.15).node
		root.add_child(v)
		v.rotation.y=PI
		var worker=Build.add(root,Person.still(Person.LOOKS[j],0),null)
		worker.visibility_range_end=110.
		var lines=[]
		for k in 14:
			var h=Build.add(root,Cabin.tube(.028,.028,1.,8),hose_mat)
			h.visibility_range_end=75.
			lines.append(h)
		var nozzle=Build.box(root,Vector3(.28,.13,.11),Vector3.ZERO,grip_mat)
		var bay={"car":v,"worker":worker,"lines":lines,"nozzle":nozzle,"last":-1.,"z":8.3}
		bays.append(bay)
		place(bay,8.3,1.)
func place(bay,z,connect_to):
	var v:Node3D=bay.car
	var size:Vector3=v.get_meta("size")
	var x:=maxf(2.68,size.x*.5+1.62)
	v.position=Vector3(x,.123,z)
	var r:float=v.get_meta("wheels")[0][1]
	for n in ["FL","FR","RL","RR"]:
		var wheel=v.get_node_or_null(n)
		if wheel: wheel.rotation.x=(z-8.3)/r
	bay.z=z
	if is_equal_approx(connect_to,bay.last):return
	bay.last=connect_to
	bay.worker.position=Vector3(.85+.45*connect_to,.133,8.12)
	bay.worker.rotation.y=lerpf(-2.6,2.59,connect_to)
	var from=Vector3(.54,1.65,7.19)
	var tip=Vector3(.62,1.26,7.24).lerp(Vector3(x-size.x*.433,.13+size.y*.50,8.3-size.z*.297),connect_to)
	bay.nozzle.position=tip-Vector3(.07,0,0)
	bay.nozzle.rotation.z=lerpf(1.25,.38,connect_to)
	var prev=from
	for j in bay.lines.size():
		var u=(j+1.)/bay.lines.size()
		var pt=from.lerp(tip,u)+Vector3(.2,-.94+.21*connect_to,.37)*sin(PI*u)
		var delta=pt-prev
		var link=bay.lines[j]
		link.transform=Transform3D(Basis(Quaternion(Vector3.UP,delta.normalized())).scaled_local(Vector3(1.,delta.length()+.007,1.)),(pt+prev)*.5)
		prev=pt
func arrive(id,paint):
	serving=true
	original=bays[1].car
	original.hide()
	var mo=Car.model(id,Garage.PAINTS[paint],.08)
	active_car=mo.node
	original.get_parent().add_child(active_car)
	Car.fit(active_car,mo.mats,Prefs.trim(id))
	active_car.rotation.y=PI
	if id in ["cerato","carens"]: preload("res://visual/kia.gd").showroom(active_car,id)
	bays[1].car=active_car
	bays[1].last=-1.
	place(bays[1],-3.,0.)
func depart():
	active_car.queue_free()
	bays[1].car=original
	original.show()
	bays[1].last=-1.
	serving=false
func _process(d):
	if get_tree().paused and not serving: return
	near_check-=d
	if near_check<=0:
		near_check=.4
		var c=get_viewport().get_camera_3d()
		nearby=c and c.global_position.distance_squared_to(global_position)<210.*210.
	if not nearby and not serving:return
	clock+=d
	for j in 3:
		if j==1 and serving: continue
		var t=fmod(clock+float([5,10,18][j]),23.)
		var entry=smoothstep(0.,4.,t)
		var leaving=smoothstep(14.,20.,t)
		var bay=bays[j]
		# Reverse back onto the forecourt. Never cross the race pit wall at z=12.
		bay.car.visible=true
		place(bay,lerpf(-5.,8.3,entry*(1.-leaving)),smoothstep(4.,5.,t)*(1.-smoothstep(12.8,13.8,t)))
