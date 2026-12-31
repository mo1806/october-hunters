extends RefCounted
# A few imported models welded factory accessories to Body. Only change a private
# mesh copy, keeping surface IDs, normal data, index buffers and all LODs.
static var variants={}
static func swap(n,id,a):
	var shell=n.get_node("Body")
	if id not in ["evo9","p3008","cerato"]:return
	if not shell.has_meta("base_panels"):shell.set_meta("base_panels",shell.mesh)
	var original:ArrayMesh=shell.get_meta("base_panels")
	var active=a.tips if id=="evo9" else a.spokes
	if id=="cerato":active=a.sill or a.spokes
	if not active:
		shell.mesh=original
		return
	if not variants.has(id):
		var copy=original.duplicate()
		for i in {"evo9":[2],"p3008":[1,2,3],"cerato":[0,1]}[id]:
			if original.surface_get_format(i)&Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES:return
			var v:PackedVector3Array=original.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			if id=="cerato":
				# Clear the ragged scanned opening beneath each rolled lip.
				var axles=n.get_meta("wheels")
				if v.size()!=[14481,48288][i]:return
				for j in v.size():
					var pt=v[j]
					if absf(pt.x)<.71 or pt.y>.75:continue
					var hub=axles[0 if pt.z<0 else 2][0]
					var ray=Vector3(0,pt.y-hub.y,pt.z-hub.z)
					var r=ray.length()
					if r<.232 or r>.426:continue
					ray/=r
					var radius=.356+.014*(1.-ray.y)
					v[j]+=ray*maxf(0.,radius-r)*smoothstep(.232,.295,r)
			elif id=="p3008":
				# These three surfaces contain only static wheel parts.
				if v.size()!=[0,1501,5946,1024][i]:return
				v.fill(Vector3.ZERO)
			else:
				if v.size()!=3745:return
				for j in v.size():
					var pt=v[j]
					if pt.z>2.02 and Vector2(pt.x-.512,pt.y-.337).length()<.064:
						v[j]=Vector3(.512,.337,2.025)
			copy.surface_update_vertex_region(i,0,v.to_byte_array())
		variants[id]=copy
	shell.mesh=variants[id]
# ---- a new wing takes the place of the one the car came with, on the boot lid under it (tools/spoiler_find.gd)
const LID={"evo9":[2.02,1.078,1.074,1.069],"lancermid":[2.02,1.042,1.039,1.036],"lacetti":[1.955,.967,.963,.959]}
static var old:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/spoilers.json"))
static var cut={}
static func bare(n,id,off):
	if not LID.has(id):return
	var shell=n.get_node("Body")
	if shell.has_meta("with_wing"):   # as it was before the last look
		if shell.mesh==shell.get_meta("without_wing"):shell.mesh=shell.get_meta("with_wing")
		shell.remove_meta("with_wing")
	if not off:return
	var from:ArrayMesh=shell.mesh
	if not cut.has(from):
		var copy=from.duplicate()
		for form in old[id].values():
			for s in form:
				var i=int(s)
				var list=form[s]
				if i>=from.get_surface_count() or from.surface_get_format(i)&Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES:continue
				var v:PackedVector3Array=from.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
				if v.size()!=int(list[0]):continue   # the other form of this body: near or light
				for k in range(1,list.size(),2):
					for j in range(int(list[k]),int(list[k+1])+1):v[j]=Vector3(0,.6,1.4)
				copy.surface_update_vertex_region(i,0,v.to_byte_array())
		cut[from]=copy
	shell.set_meta("with_wing",from)
	shell.set_meta("without_wing",cut[from])
	shell.mesh=cut[from]
