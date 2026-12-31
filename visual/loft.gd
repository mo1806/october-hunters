extends RefCounted
# Sweep cross-sections into one surface per finish. Normals use Godot's clockwise winding.
var surfaces={}
func tri(m,a:Vector3,b:Vector3,c:Vector3):
	var v=(c-a).cross(b-a)
	if v.length_squared()<1e-16:return
	if not surfaces.has(m):
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(m)
		surfaces[m]=st
	var s:SurfaceTool=surfaces[m]
	s.set_normal(v.normalized())
	s.set_uv(Vector2(a.x+a.y*.6,a.z+a.y*.8)*3.2)
	s.add_vertex(a)
	s.set_uv(Vector2(b.x+b.y*.6,b.z+b.y*.8)*3.2)
	s.add_vertex(b)
	s.set_uv(Vector2(c.x+c.y*.6,c.z+c.y*.8)*3.2)
	s.add_vertex(c)
func quad(m,a,b,c,d):
	tri(m,a,b,c)
	tri(m,a,c,d)
func sweep(m,sections,cap:=true,closed:=true):
	var n=sections[0].size()
	for i in range(1,sections.size()):
		var a=sections[i-1]
		var b=sections[i]
		for j in (n if closed else n-1):
			var k=(j+1)%n
			quad(m,a[j],a[k],b[k],b[j])
	if cap:
		var a=sections[0]
		var b=sections[-1]
		for j in range(1,n-1):
			tri(m,a[0],a[j+1],a[j])
			tri(m,b[0],b[j],b[j+1])
func plate(m,x,thickness,outline):
	var sections=[]
	for dx in [-.5,.5]:
		var line=[]
		for p in outline:line.append(Vector3(x+dx*thickness,p[0],p[1]))
		sections.append(line)
	sweep(m,sections)
func mesh():
	var out=ArrayMesh.new()
	for mat in surfaces:
		if mat is StandardMaterial3D:mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		var st:SurfaceTool=surfaces[mat]
		st.index()
		st.commit(out)
	return out
func install(parent,label,dist):
	if not surfaces.size():return
	var node=Build.add(parent,mesh(),null)
	node.name=label
	node.gi_mode=GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end=dist
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
