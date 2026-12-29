extends RefCounted
# Build once in unit tyre space. X runs from inner (-1) to outer (+1) sidewall.
const Loft=preload("res://visual/loft.gd")
var tool=Loft.new()
var polish=Build.flat(Color("c4c8d1"),.23,.79)
var dark=Build.flat(Color("21232a"),.41,.57)
var face
var pin

func lathe(mat,profile,steps:=64,origin:=Vector3.ZERO):
	var sections=[]
	for i in steps+1:
		var a=TAU*i/steps
		var line=[]
		for p in profile:line.append(origin+Vector3(p[0],p[1]*cos(a),p[1]*sin(a)))
		sections.append(line)
	tool.sweep(mat,sections,false,false)

func spoke(angle,style,fork):
	var sections=[]
	var chamfer=[]
	var width=[0.,.105,.076,.041,.035][style]
	for v in [[.167,.716,1.16],[.272,.78,1.],[.552,.946,.71],[.662,.933,.88]]:
		var r=v[0]
		var s=(r-.167)/.495
		var twist=[0.,-.068,.085,0.,.325][style]*s
		var rot=Basis(Vector3.RIGHT,angle+twist+fork*(.137+s*.056))
		var x=v[1]
		var b=width*v[2]
		var pts=[]
		for off in [[-.19,-.83],[-.055,-1.],[0.,-.66],[0.,.65],[-.048,1.],[-.19,.82]]:
			pts.append(rot*Vector3(x+off[0],r,b*off[1]))
		sections.append(pts)
		chamfer.append([pts[2]+Vector3.RIGHT*.001,pts[2].lerp(pts[1],.32)+Vector3.RIGHT*.001])
	tool.sweep(face,sections)
	tool.sweep(polish,chamfer,false,false)

func assemble(style):
	var rubber=Build.shader("res://visual/tyre.gdshader",{})
	lathe(rubber,[[-.92,.686],[-.986,.78],[-1.,.862],[-.96,.946],[-.88,.981],[-.73,1.],[.73,1.],[.88,.981],[.96,.946],[1.,.862],[.986,.78],[.914,.704],[.86,.689]])
	lathe(dark,[[-.91,.699],[-.93,.635],[.745,.635],[.88,.653],[.93,.693]])
	lathe(face,[[.734,.636],[.874,.637],[.953,.656],[.965,.688],[.946,.708],[.876,.714]])
	lathe(pin,[[.958,.673],[.974,.679],[.974,.691],[.955,.702],[.94,.702]])
	lathe(face,[[.19,0.],[.192,.148],[.52,.205],[.703,.205],[.744,.182],[.76,.114],[.73,0.]])
	lathe(dark,[[.761,0.],[.79,.074],[.781,.092],[.744,.1]],32)
	lathe(polish,[[.782,.076],[.798,.079],[.794,.087],[.768,.092]],32)
	for i in 5:
		var origin=Basis(Vector3.RIGHT,TAU*i/5.)*Vector3(0,.142,0)
		lathe(dark,[[.753,.036],[.767,.031],[.77,0.]],12,origin)
		lathe(polish,[[.76,.021],[.812,.021],[.821,.014],[.821,0.]],6,origin)
	var count=[0,5,7,5,14][style]
	for i in count:
		var angle=TAU*i/count
		if style==3:
			spoke(angle,style,-1.)
			spoke(angle,style,1.)
		else:spoke(angle,style,0.)
	return tool.mesh()

func fit(n,a,colors,width):
	var wh=n.get_meta("wheels")
	face=Build.flat(Color(colors[a.rim]).lightened(.115) if a.rim==1 else (Color(colors[a.rim]) if a.rim else Color("afb6bf")),.255,.656)
	pin=Build.flat(Color(colors[a.ring]),.25,.47) if a.ring else polish
	var pad=Build.flat(Color(colors[a.caliper]).darkened(.12) if a.caliper else Color("ac2118"),.32,.41)
	var pad_mesh=caliper_mesh(pad) if a.spokes else null
	var mesh
	if a.spokes:mesh=assemble(a.spokes)
	elif a.ring:
		lathe(pin,[[.93,.677],[1.,.687],[1.,.703],[.93,.714]])
		mesh=tool.mesh()
	for i in 4:
		var wheel=n.get_node_or_null(["FL","FR","RL","RR"][i])
		if not wheel:continue
		var old=wheel.get_node_or_null("WheelKit")
		if old:old.free()
		if not wheel.has_meta("stock_layers"):wheel.set_meta("stock_layers",wheel.layers)
		wheel.layers=wheel.get_meta("stock_layers")
		var r=wh[i][1]
		var side=signf(wheel.position.x)
		var half_width=clampf(width-absf(wh[i][0].x)-.008,r*.295,r*.363)
		var stock=wheel.get_aabb()
		if wheel.has_node("Carrier"):
			var carrier=wheel.get_node("Carrier")
			var disc=wheel.get_node("Rotor")
			var caliper=carrier.get_child(0)
			if not caliper.has_meta("stock_pad"):caliper.set_meta("stock_pad",caliper.mesh)
			caliper.material_override=null if a.spokes else pad
			caliper.mesh=pad_mesh if a.spokes else caliper.get_meta("stock_pad")
			caliper.scale=Vector3(side,disc.mesh.top_radius,disc.mesh.top_radius) if a.spokes else Vector3.ONE
			var depth=half_width*.163 if a.spokes else stock.size.x*.245
			disc.position.x=side*depth
			caliper.position.x=side*depth
		if not mesh:continue
		var node=Build.add(wheel,mesh,null)
		node.name="WheelKit"
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode=GeometryInstance3D.GI_MODE_DYNAMIC
		node.visibility_range_end=Car.NEAR
		if a.spokes:
			# Keep the original wheel node as the suspension and steering pivot.
			wheel.layers=0
			node.scale=Vector3(side*half_width,r,r)
		else:
			node.position.x=stock.get_center().x
			node.scale=Vector3(side*stock.size.x*.51,r,r)

func caliper_mesh(pad):
	var shape=Loft.new()
	shape.plate(pad,0.,.053,[[-.55,-.12],[-.47,-.206],[.23,-.18],[.31,-.09],[.29,.026],[.18,.129],[-.12,.177],[-.43,.11],[-.55,.014]])
	shape.plate(pad,.027,.009,[[-.43,-.101],[.215,-.104],[.182,.024],[-.107,.113],[-.404,.035]])
	for i in 3:
		var y=-.22+i*.085
		shape.plate(dark,.032,.003,[[y,-.11],[y+.039,-.11],[y+.008,.043],[y-.031,.043]])
	return shape.mesh()
