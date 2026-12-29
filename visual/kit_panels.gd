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
