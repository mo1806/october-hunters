extends SceneTree
# Bake edge-preserving normals on scanned body panels. Leave windows, trim, UVs
# and lamp boundaries alone. Re-run this after replacing either car asset.
func _initialize():
	for id in ["cerato","carens"]:
		var n=load("res://assets/cars/"+id+".scn").instantiate()
		var mesh:Mesh=n.get_node("Body").mesh
		var a=mesh.surface_get_arrays(1)
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var ns:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		print(id," ",ix.size()," ",mesh.get("_surfaces")[1].keys())
		var original=ns.duplicate()
		var links:Array[PackedInt32Array]=[]
		links.resize(v.size())
		for j in range(0,ix.size(),3):
			for k in 3:
				var i=ix[j+k]
				var b=ix[j+(k+1)%3]
				if original[i].dot(original[b])<.84: continue
				links[i].append(b)
				links[b].append(i)
		for k in 5:
			var smooth=ns.duplicate()
			for j in v.size():
				var total=ns[j]*3.+original[j]*.8
				for i in links[j]:
					var w=smoothstep(.84,.994,original[j].dot(original[i]))
					total+=ns[i]*w*clampf(.048/(.001+v[j].distance_to(v[i])),.1,1.5)
				smooth[j]=total.normalized()
			ns=smooth
		var resource=Resource.new()
		a[Mesh.ARRAY_NORMAL]=ns
		var out=ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},mesh.surface_get_format(1)&Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		var data:PackedByteArray=out.get("_surfaces")[0].vertex_data
		var prior:PackedByteArray=mesh.get("_surfaces")[1].vertex_data
		print("layout ",mesh.surface_get_format(1)," ",out.surface_get_format(0)," ",prior.size()," ",data.size())
		if data.size()!=prior.size(): quit(1); return
		resource.set_meta("vertices",data)
		resource.set_meta("format",mesh.surface_get_format(1))
		resource.set_meta("count",ix.size())
		print(ResourceSaver.save(resource,"res://visual/"+id+"_panels.res",ResourceSaver.FLAG_COMPRESS))
		n.free()
	quit()
