extends RefCounted
# Dimensions are baked from the original bodies by dev/fit_sections. No ray tests during play.
const Loft=preload("res://visual/loft.gd")
static var profiles:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/fit.json"))
var kit=Loft.new()
var carbon=Build.flat(Color("262932"),.31,.47)
var alloy=Build.flat(Color("cad0d7"),.24,.78)
var shadow=Build.flat(Color("0b0d11"),.79,.08)
var accent
var fit
var w:float

func build(n,id,a,colors):
	if not profiles.has(id):return
	var root=Node3D.new()
	root.name="Custom"
	n.add_child(root)
	fit=profiles[id]
	w=fit.width
	accent=Build.flat(Color("db2531") if a.edge==0 else Color(colors[a.edge]),.28,.36)
	var wh=n.get_meta("wheels")
	preload("res://visual/kit_panels.gd").swap(n,id,a)
	if id in ["cerato","carens"] and (a.sill or a.spokes):arches(id,wh)
	if a.spokes:wheel_wells(wh)
	if a.wing:wing(a.wing)
	if a.lip:splitter(a.lip,wh[0])
	if a.sill:skirts(a.sill,wh)
	if a.diff:diffuser(a.diff,a.tips)
	if a.tips:pipes(n,a.tips,a.diff)
	elif n.has_meta("exhaust_tip"):n.remove_meta("exhaust_tip")
	kit.install(root,"BodyKit",Car.NEAR)
	preload("res://visual/alloys.gd").new().fit(n,a,colors,w)
	if a.neon:
		var color=Color(colors[a.neon])
		for side in [-1,1]:
			var lamp=OmniLight3D.new()
			root.add_child(lamp)
			lamp.position=Vector3(.69*w*side,.17,0)
			lamp.light_color=color
			lamp.light_energy=[1.9,.75,3.7][a.power]
			lamp.omni_range=1.83
			lamp.light_specular=.04
			lamp.distance_fade_enabled=true
			lamp.distance_fade_begin=17
			lamp.distance_fade_length=11

func wing(style):
	var roof=fit.mount=="roof"
	var factory=fit.mount=="factory"
	var pad=fit.wing
	var span=w*[0.,.76,.82,.968,.99][style]
	var height=[0.,.042,.117,.219,.256][style]
	var offset=.059
	if roof:
		span*=.86
		height*=.49
		offset=.138
	if factory:
		height=[0.,.018,.025,.034,.115][style]
		offset=.044
	var center=pad[2]+height
	var back=pad[0]+offset
	var chord=[0.,.127,.164,.215,.228][style]
	# The upper face of each foot follows the measured slope of its mounting surface.
	for side in [-1.,1.]:
		var x=side*.421
		var y=center-.014
		var z=back-.018
		kit.plate(carbon,x,.071,[[pad[1]-.024,pad[0]-.074],[pad[1]+.009,pad[0]-.062],[pad[3]+.011,pad[0]+.062],[pad[3]-.024,pad[0]+.07]])
		kit.plate(carbon,x,.021,[[pad[1],pad[0]-.051],[y+.012,z-.031],[y+.018,z+.072],[pad[3],pad[0]+.048]])
		if style==4 and not factory:
			kit.plate(carbon,x,.017,[[y-height*.54,z-.024],[y-height*.29,z],[y-height*.32,z+.102],[y-height*.48,z+.092]])
	for layer in (2 if style==4 else 1):
		var blade=[]
		var trim=[]
		var c=chord*(1.-.39*layer)
		for i in range(-16,17):
			var u=i/16.
			var x=u*span
			var y=center+.022*u*u-height*.4*layer
			var z=back+.044*u*u+.052*layer
			var length_=c*(1.-u*u*.16)
			var line=[]
			for p in [[-.5,-.012],[-.44,-.002],[-.19,.005],[.31,.013],[.5,.023],[.49,.009],[.14,-.009],[-.24,-.021],[-.44,-.02]]:
				line.append(Vector3(x,y+p[1],z+length_*p[0]))
			blade.append(line)
			trim.append([Vector3(x,y+.0235,z+length_*.5),Vector3(x,y+.012,z+length_*.5+.002)])
		kit.sweep(carbon,blade)
		kit.sweep(accent,trim,false,false)
	if style<3:return
	for side in [-1.,1.]:
		var x=side*span
		var y=center+.021
		var z=back+.044
		var bottom=y-maxf(.068,height*.49)
		kit.plate(carbon,x,.012,[[y-.036,z-.115],[y+.031,z-.092],[y+.066,z+.095],[y+.056,z+.139],[bottom+.018,z+.112],[bottom,z+.032]])
		kit.plate(accent,x+side*.0066,.0017,[[y+.019,z-.073],[y+.034,z-.04],[y+.058,z+.116],[y+.046,z+.12]])

func splitter(style,axle):
	var base=[]
	var edge=[]
	var lip=[0.,.041,.077,.092][style]
	var wheel_limit=-axle[0].z+axle[1]+.052
	for i in range(-16,17):
		var u=absf(i/16.)
		var x=i/16.*w*.95
		var p=fit.front[absi(i)]
		var y=maxf(.078,lerpf(fit.front[7][1],p[1],.34+.53*pow(u,6))-.036)
		var z=-maxf(wheel_limit,p[0])
		var toe=z-lip*(1.-.25*u*u)
		var inner=minf(-wheel_limit,z+.142)
		base.append([Vector3(x,y+.026,inner),Vector3(x,y+.083,z+.046),Vector3(x,y+.062,z+.003),
			Vector3(x,y+.031,z-.012),Vector3(x,y+.025,toe+.007),Vector3(x,y+.016,toe),
			Vector3(x,y+.003,toe+.004),Vector3(x,y,inner)])
		edge.append([Vector3(x,y+.018,toe-.001),Vector3(x,y+.007,toe+.001)])
	kit.sweep(carbon,base)
	if style>1:kit.sweep(accent,edge,false,false)
	if style!=3:return
	# Recess the roots into the bumper, sweep the dive planes back around the corners.
	for side in [-1.,1.]:
		for tier in 2:
			var fin=[]
			for k in range(11,17):
				var t=(k-11)/5.
				var p=fit.front[k]
				var z=-maxf(wheel_limit,p[0])
				var y=p[1]+.058+.071*tier+.052*t
				var x=side*w*.95*k/16.
				var ext=sin(PI*t*.79)*(.09-.016*tier)
				var tip=Vector3(x+side*ext,y+.023*t,z-.019-ext*.68)
				var seat=Vector3(x-side*.049,y,z+.063)
				fin.append([seat,tip,tip-Vector3.UP*.007,seat-Vector3.UP*.016])
			kit.sweep(carbon,fin)

func skirts(style,axles):
	var front=axles[0][0].z+axles[0][1]+.067
	var rear=axles[2][0].z-axles[2][1]-.067
	for side in [-1.,1.]:
		var base=[]
		var edge=[]
		for i in 11:
			var z=lerpf(front,rear,i*.1)
			var p=fit.sill[i]
			var y=maxf(.078,p[1]-.038)
			var x=p[0]
			var tip=x+.043+pow(i*.1,6)*.028
			var line=[]
			for v in [[x-.119,.003],[x-.084,.097],[x-.014,.079],[x+.005,.034],[tip,.023],[tip,.01],[tip-.024,0]]:
				line.append(Vector3(side*v[0],y+v[1],z))
			base.append(line)
			edge.append([Vector3(side*(tip+.001),y+.022,z),Vector3(side*(tip+.001),y+.011,z)])
		kit.sweep(carbon,base)
		if style>1:kit.sweep(accent,edge,false,false)
		if style==3:
			var y=base[-1][4].y
			var x=base[-1][4].x-side*.027
			kit.plate(carbon,x,.015,[[y-.012,rear-.223],[y+.083,rear-.051],[y+.09,rear-.016],[y-.011,rear]])

func diffuser(style,tips):
	var shell=[]
	var line=[]
	for i in range(-16,17):
		var p=fit.rear[absi(i)]
		var z=p[0]+.017
		var x=w*.84*i/16.
		var y=maxf(.125,lerpf(fit.rear[7][1],p[1],.49)-.015)
		shell.append([Vector3(x,y+.078,z-.074),Vector3(x,y+.051,z-.003),Vector3(x,y+.031,z+.003),
			Vector3(x,y-.016,z-.009),Vector3(x,y-.04,z-.173),Vector3(x,y+.012,z-.233)])
		line.append([Vector3(x,y+.051,z-.001),Vector3(x,y+.041,z+.002)])
	kit.sweep(carbon,shell)
	kit.sweep(accent,line,false,false)
	for i in range(-style,style+1):
		var x=i*w*.445/style
		if tips==4:
			if i==0:
				var mid=fit.rear[0]
				kit.plate(carbon,0.,.01,[[mid[1]+.005,mid[0]-.155],[mid[1]+.006,mid[0]+.008],[mid[1]-.077,mid[0]+.002],[mid[1]-.081,mid[0]-.108]])
				continue
			x=signf(i)*(.095+absf(i)*.102)
		var p=fit.rear[roundi(absf(x)*16./(.84*w))]
		var z=p[0]+.024
		var y=maxf(.133,p[1]-.016)
		kit.plate(carbon,x,.014,[[y,z-.211],[y+.025,z-.024],[y+.009,z+.011],[maxf(.074,y-.084),z-.021],[maxf(.075,y-.081),z-.151]])

func pipes(n,tips,diff):
	var xs=[[],[-w*.65],[-w*.65,w*.65],[-w*.73,-w*.595,w*.595,w*.73],[-.059,.059]][tips]
	var r=minf(.049,w*.061) if tips==3 else (.05 if tips==4 else .055)
	for x in xs:
		var t=absf(x)*16./(.84*w)
		var p=fit.rear[int(t)]
		var q=fit.rear[int(t)+1]
		var z=lerpf(p[0],q[0],t-int(t))+.066
		var y=maxf(.078+r,lerpf(p[1],q[1],t-int(t))-(.037 if diff else .026))
		var mouth=Vector3(x,y,z)
		n.set_meta("exhaust_tip",mouth)
		var rings=[]
		# Bent inlet, recessed bore, polished rolled lip and a slash-cut outlet.
		for step in [[.69,-.292,.084],[.78,-.127,.013],[.95,-.083,0],[1.,-.009,0],[.99,-.003,0],[.94,0,0],[.87,-.002,0],[.85,-.017,0],[.74,-.123,.013],[0.,-.127,.013]]:
			var ring=[]
			for i in 33:
				var ang=TAU*i/32.
				var tilt=.012*sin(ang) if step[1]>-.08 else 0.
				ring.append(mouth+Vector3(cos(ang)*r*step[0],sin(ang)*r*step[0]+step[2],step[1]+tilt))
			rings.append(ring)
		for i in 9:kit.sweep(alloy if i>=3 and i<=6 else (carbon if i<3 else shadow),[rings[i],rings[i+1]],false,false)

# Return the scanned Kia arches to a continuous rolled edge. Keep the liner
# fixed to the body as the steering and suspension move inside it.
func arches(id,axles):
	var cerato=id=="cerato"
	var liner=Build.flat(Color("15171a"),.82,.05)
	for i in 4:
		var hub=axles[i][0]
		var side=signf(hub.x)
		var r=axles[i][1]
		var band=[]
		var inside=[]
		var width=.845 if cerato else .88
		var reach=.053 if cerato else (.059 if i<2 else .047)
		for j in 49:
			var t=lerpf(-.314,PI+.314,j/48.)
			var up=sin(t)
			var x=width+reach*up-.015*maxf(0.,-up)
			var ray=Vector3(0,up,cos(t))
			var c=Vector3(side*x,hub.y,hub.z)
			var out=Vector3.RIGHT*side
			var inner=r+.021+.012*(1.-up)
			if not cerato:inner+=.017
			var taper=clampf(minf(j,48-j)*.24,.25,1.)
			var edge=c+ray*inner
			band.append([edge-out*.036,edge+out*.016,edge+out*.022+ray*.007,
				edge+out*.018+ray*.026*taper,edge+out*.006+ray*.045*taper,edge-out*.031+ray*.049*taper])
			inside.append([edge-out*.014,edge-out*.256,edge-out*.256-ray*.15])
		kit.sweep(carbon,band)
		kit.sweep(liner,inside,false,false)

func wheel_wells(axles):
	# Hide light leaks behind the tyres without covering the rotating hubs.
	for axle in axles:
		var hub=axle[0]
		var r=axle[1]
		var side=signf(hub.x)
		var back=Vector3(hub.x-side*r*.435,hub.y,hub.z)
		var liner=[]
		for i in 25:
			var t=PI*i/24.
			var radial=Vector3(0,sin(t),cos(t))
			liner.append([back+radial*r*.52,back+radial*r*1.55])
		kit.sweep(shadow,liner,false,false)
