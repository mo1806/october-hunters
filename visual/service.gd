extends Node3D
# Local cut lines for the lab's baked Evo IX. The source scene remains immutable.
const AT:=[Vector3.ZERO,Vector3(0,1.00,-1.016),Vector3(0,1.074,1.60),Vector3(-.821,.73,-.818),Vector3(.821,.73,-.818),Vector3(-.821,.73,.256),Vector3(.821,.73,.256)]
const SETS:=[[1],[3,4],[5,6],[2]]
var hinges:=[]
var opened:=[false,false,false,false]
var car:Node3D
var camera:Camera3D
var rubber:=Build.flat(Color("14171d"),.72)
var steel:=Build.flat(Color("bcc3c6"),.29,.81)
var alloy:=Build.flat(Color("5f666b"),.46,.65)
var red:=Build.flat(Color("ba2420"),.38,.32)
var gold:=Build.flat(Color("edb83f"),.35,.38)
var movements:={}
var motor:=Node3D.new()
var boot:=Node3D.new()
# The imported model shares materials across adjacent panels. Its indexed islands
# preserve the manufactured seams, including the glazing, wing and mirror shells.
static var panels:={}
func root_of(parents:PackedInt32Array,j:int):
	while parents[j]!=j:
		parents[j]=parents[parents[j]]
		j=parents[j]
	return j
func section(bounds:AABB,i:int):
	var p=bounds.get_center()
	var x=absf(p.x)
	var lo=bounds.position
	var hi=bounds.end
	if i==1: return 0
	if hi.z<-.95 and lo.y>.699 and x<.55 and lo.z> -2.17: return 1
	if lo.z>1.535 and lo.y>.72 and (x<.517 or lo.y>1.03) and hi.y>.746: return 2
	if bounds.size.z<1.235 and lo.y>.313 and hi.y<1.46 and x>.616 and lo.z>-.91 and hi.z<1.265:
		if x<.786 and hi.y<.945: return 0
		if absf(p.z-.255)<.056 and lo.y>.965: return 0
		return (3 if p.z<.254 else 5)+int(p.x>0)
	return 0
func parts(v:PackedVector3Array,idx:PackedInt32Array,i:int):
	var key=[i,v.size()]   # the lightest graphics level has a body of its own
	if panels.has(key): return panels[key]
	var parents=PackedInt32Array(range(v.size()))
	for j in range(0,idx.size(),3):
		var a=root_of(parents,idx[j])
		parents[root_of(parents,idx[j+1])]=a
		parents[root_of(parents,idx[j+2])]=a
	var bounds={}
	for j in v.size():
		var a=root_of(parents,j)
		if not bounds.has(a): bounds[a]=AABB(v[j],Vector3.ZERO)
		else: bounds[a]=bounds[a].expand(v[j])
	var positions={}
	for a in bounds: positions[a]=section(bounds[a],i)
	var groups:=[]
	for k in AT.size(): groups.append(PackedInt32Array())
	for j in range(0,idx.size(),3):
		var k=positions[root_of(parents,idx[j])]
		groups[k].append(idx[j])
		groups[k].append(idx[j+1])
		groups[k].append(idx[j+2])
	panels[key]=groups
	return groups
func build(c,cam):
	car=c
	camera=cam
	for n in c.get_children():
		if n is Person: n.hide()
	var body:MeshInstance3D=car.get_node("Body")
	var meshes:=[]
	for pivot in AT:
		var h=Node3D.new()
		add_child(h)
		hinges.append(h)
		h.position=pivot
		var mesh=ArrayMesh.new()
		meshes.append(mesh)
		Build.add(h,mesh,null,-pivot)
	for i in body.mesh.get_surface_count():
		var a=body.mesh.surface_get_arrays(i)
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		var groups=parts(v,idx,i)
		for k in groups.size():
			if groups[k].is_empty(): continue
			var b=a.duplicate(false)
			b[Mesh.ARRAY_INDEX]=groups[k]
			var mesh:ArrayMesh=meshes[k]
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,b)
			mesh.surface_set_material(mesh.get_surface_count()-1,body.get_active_material(i))
	body.hide()
	if c.has_node("Plate1"): c.get_node("Plate1").reparent(hinges[2],true)
	for j in [3,4,5,6]:
		var side=signf(AT[j].x)
		var width=1.035 if j<5 else .685
		var door=hinges[j]
		Build.box(door,Vector3(.055,.52,width),Vector3(-side*.042,-.072,width*.52),rubber)
		Build.box(door,Vector3(.078,.078,width*.57),Vector3(-side*.09,-.064,width*.54),alloy)
		Build.box(door,Vector3(.046,.038,.118),Vector3(-side*.092,.087,.29),steel)
	Build.box(self,Vector3(1.48,.53,.11),Vector3(0,.679,-1.005),rubber)
	Build.box(self,Vector3(1.18,.04,.45),Vector3(0,.954,-.786),rubber)
	Build.box(motor,Vector3(.73,.042,.063),Vector3(0,.651,-2.026),rubber)
	for side in [-1,1]:
		Build.box(motor,Vector3(.127,.183,.71),Vector3(side*.602,.614,-1.412),rubber)
		Build.box(self,Vector3(.051,.32,.795),Vector3(side*.58,.841,1.797),rubber)
	Build.box(self,Vector3(1.18,.11,.08),Vector3(0,.709,2.14),rubber)
	car.get_node("Shade").hide()
	add_child(motor)
	motor.position=Vector3(0,-.014,.048)
	motor.scale.x=.954
	motor.hide()
	add_child(boot)
	Build.box(boot,Vector3(1.24,.09,.67),Vector3(0,.7,1.795),rubber)
	Build.box(boot,Vector3(1.25,.31,.055),Vector3(0,.85,1.49),rubber)
	for s in [-1,1]:
		Build.box(boot,Vector3(.055,.28,.69),Vector3(s*.61,.82,1.8),rubber)
		Build.box(self,Vector3(.46,.16,.46),Vector3(s*.34,.435,.0),rubber)
		Build.box(self,Vector3(.46,.62,.13),Vector3(s*.34,.753,.23),rubber).rotation.x=.16
		Build.box(self,Vector3(.26,.21,.12),Vector3(s*.34,1.135,.3),rubber)
	Build.box(self,Vector3(1.44,.07,1.84),Vector3(0,.254,.06),rubber)
	Build.box(self,Vector3(1.3,.26,.25),Vector3(0,.745,-.645),rubber)
	engine()
	reset()
func pipe(a:Vector3,b:Vector3,r:float,mat):
	var mesh=CylinderMesh.new()
	mesh.top_radius=r
	mesh.bottom_radius=r
	mesh.height=a.distance_to(b)
	mesh.radial_segments=20
	var tube=Build.add(motor,mesh,mat,(a+b)*.5)
	tube.quaternion=Quaternion(Vector3.UP,a.direction_to(b))
func engine():
	Build.box(motor,Vector3(1.32,.15,1.16),Vector3(0,.503,-1.44),rubber)
	Build.box(motor,Vector3(.63,.18,.42),Vector3(-.04,.65,-1.36),alloy)
	Build.box(motor,Vector3(.64,.098,.262),Vector3(-.04,.78,-1.31),red)
	Build.box(motor,Vector3(.49,.015,.085),Vector3(-.04,.834,-1.31),rubber)
	Build.box(motor,Vector3(1.14,.16,.09),Vector3(0,.65,-1.955),alloy)
	Build.box(motor,Vector3(.245,.18,.34),Vector3(.446,.68,-1.32),rubber)
	Build.box(motor,Vector3(.242,.022,.056),Vector3(.446,.779,-1.19),red)
	for i in 4:
		var x=-.238+i*.124
		var last=Vector3(x,.865,-1.32)
		for j in 7:
			var u=(j+1.)/7
			var p=Vector3(lerpf(x,-.33,u),.867+sin(u*PI)*.028,-1.32-u*(.079+.018*i))
			pipe(last,p,.009,rubber)
			last=p
		pipe(Vector3(x,.87,-1.32),Vector3(x,.85,-1.32),.022,rubber)
	for i in 10:
		Build.box(motor,Vector3(.009,.034,.28),Vector3(.353+.021*i,.781,-1.37),rubber)
	for i in 26:
		Build.box(motor,Vector3(.014,.015,.086),Vector3(-.534+.042*i,.734,-1.957),steel)
	for s in [-1,1]:
		pipe(Vector3(s*.53,.55,-1.054),Vector3(s*.53,.807,-1.054),.118,alloy)
		pipe(Vector3(s*.53,.808,-1.054),Vector3(s*.53,.836,-1.054),.051,steel)
		pipe(Vector3(s*.595,.59,-1.85),Vector3(s*.595,.62,-1.12),.039,rubber)
		for i in 6:
			var p=Vector3(-.327+i*.115,.829,-1.31+.104*s)
			pipe(p,p+Vector3.UP*.011,.012,steel)
	for i in 4:
		var x=-.238+i*.124
		pipe(Vector3(x,.83,-1.306),Vector3(x,.864,-1.306),.029,alloy)
		pipe(Vector3(x,.738,-1.48),Vector3(x,.693,-1.63),.047,steel)
		pipe(Vector3(x,.693,-1.63),Vector3(x*.49,.57,-1.73),.047,steel)
	pipe(Vector3(-.3,.729,-1.37),Vector3(-.47,.702,-1.44),.066,rubber)
	pipe(Vector3(-.47,.702,-1.44),Vector3(-.47,.685,-1.785),.068,steel)
	pipe(Vector3(-.47,.685,-1.785),Vector3(.35,.65,-1.82),.061,steel)
	for i in 8:
		var p=Vector3(-.47,.702,-1.438-.018*i)
		pipe(p,p+Vector3.FORWARD*.011,.075,rubber)
	pipe(Vector3(.39,.562,-1.66),Vector3(.39,.735,-1.66),.11,alloy)
	pipe(Vector3(.39,.735,-1.66),Vector3(.39,.763,-1.66),.049,gold)
	pipe(Vector3(-.53,.843,-1.05),Vector3(.53,.843,-1.05),.023,steel)
func view(eye:Vector3,target:Vector3,fov):
	camera.fov=fov
	camera.look_at_from_position(car.global_transform*eye,car.global_transform*target)
func move(i,on):
	opened[i]=on
	if i==0:
		if on: motor.show()
		else: get_tree().create_timer(.56).timeout.connect(hide_engine)
	for j in SETS[i]:
		if movements.has(j): movements[j].kill()
		var a=Vector3(1.08,0,0) if j==1 else Vector3(-1.16,0,0) if j==2 else Vector3(0,signf(AT[j].x)*.9,0)
		var tween=create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		movements[j]=tween
		tween.tween_property(hinges[j],"rotation",a if on else Vector3.ZERO,.56)
func toggle(i):
	if opened[i]: reset(); return
	move(i,true)
	if i==0: view(Vector3(-1.2,2.54,-3.71),Vector3(-.25,.91,-1.36),39)
	elif i==3: view(Vector3(2,2.1,4.63),Vector3(.41,.87,1.18),40)
	else: view(Vector3(-5.81,2.0,-2.1 if i==1 else 2.1),Vector3(-.19,.73,.72 if i==1 else -.72),39)
func hide_engine():
	if not opened[0]: motor.hide()
func reset():
	for i in 4:
		if opened[i]: move(i,false)
	view(Vector3(-4.5,1.57,-4.95),Vector3(-.74,.69,.3),40)
