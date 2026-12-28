extends RefCounted
static func fit(n:Node3D):
	var wheels=n.get_meta("wheels")
	var red=Build.flat(Color("ac2118"),.35,.45)
	for i in 4:
		var w=n.get_node_or_null(["FL","FR","RL","RR"][i])
		if not w: continue
		var r:float=wheels[i][1]*(.55 if i<2 else .497)
		var side=signf(w.position.x)
		var offset=w.get_aabb().size.x*side*.245
		var shape=CylinderMesh.new()
		shape.top_radius=r
		shape.bottom_radius=r
		shape.height=.019
		shape.radial_segments=36
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://visual/disc.gdshader")
		mat.set_shader_parameter("radius",r)
		var disc=Build.add(w,shape,mat,Vector3(offset,0,0))
		disc.name="Rotor"
		disc.rotation.z=PI*.5
		disc.visibility_range_end=25
		disc.cast_shadow=0
		var mount=Node3D.new()
		w.add_child(mount)
		mount.name="Carrier"
		var pad=Build.box(mount,Vector3(.053,.82*r,.34*r),Vector3(offset,.13*r,r*.829),red)
		pad.visibility_range_end=25
		pad.cast_shadow=0
