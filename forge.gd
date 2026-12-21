extends RefCounted

# Bake faceted parts in vertex colours, one surface per moving group.
var surface = SurfaceTool.new()

func _init():
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func triangle(a,b,c,tint):
	var normal = (b-a).cross(c-a).normalized()
	surface.set_color(tint)
	surface.set_normal(normal)
	surface.add_vertex(a)
	surface.add_vertex(c)
	surface.add_vertex(b)

func rod(a:Vector3,b:Vector3,r,end,tint,count=6,depth=1.0,cap_start=true,cap_end=true):
	var axis = (b-a).normalized()
	var x = axis.cross(Vector3.BACK if abs(axis.z)<.94 else Vector3.UP).normalized()
	var z = axis.cross(x)*depth
	var previous = x
	for i in range(1,count+1):
		var angle = TAU*i/count
		var point = x*cos(angle)+z*sin(angle)
		var p = a+r*previous
		var q = a+r*point
		var u = b+end*previous
		var v = b+end*point
		triangle(p,q,u,tint)
		if cap_start:
			triangle(a,q,p,tint)
		if end>0:
			triangle(q,v,u,tint)
			if cap_end:
				triangle(b,u,v,tint)
		previous = point

func shell(p,w,h,d,c):
	var edge = Vector3.UP*h*.58
	rod(p-edge,p+edge,w,w,c,8,d/w,false,false)
	rod(p+edge,p+Vector3.UP*h,w,w*.56,c,8,d/w,false,true)
	rod(p-Vector3.UP*h,p-edge,w*.56,w,c,8,d/w,true,false)

func bake(unlit=false):
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if unlit:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.set_material(mat)
	return surface.commit()
