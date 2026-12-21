extends Node3D

const NAMES = ["Сосновый бор", "Спираль", "Соляной карьер"]
const GOLD = Color("ffc65c")
var ropes = []
var materials = {}
var stone: Color
var top: Color

func brick(parent, pos, size, tint, solid=false):
	var mesh = MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.scale = size
	if not materials.has(tint):
		var mat = StandardMaterial3D.new()
		mat.albedo_color = tint
		materials[tint] = mat
	mesh.material_override = materials[tint]
	if solid:
		var body = StaticBody3D.new()
		var hit = CollisionShape3D.new()
		hit.shape = BoxShape3D.new()
		hit.shape.size = size
		body.add_child(hit)
		parent.add_child(body)
		body.position = pos
		body.add_child(mesh)
	else:
		parent.add_child(mesh)
		mesh.position = pos
	return mesh

func platform(x,y,z,w=4,d=4):
	brick(self,Vector3(x,y-0.4,z),Vector3(w,0.8,d),stone,true)
	brick(self,Vector3(x,y,z),Vector3(w+0.03,0.05,d+0.03),top)

func cable(a,b):
	ropes.append([a,b])
	var beam = brick(self,(a+b)/2,Vector3(0.11,0.11,a.distance_to(b)),GOLD)
	beam.look_at(b)
	for end in [a,b]:
		brick(self,end,Vector3.ONE*0.36,GOLD)
		brick(self,end-Vector3.UP,Vector3(0.14,2,0.14),GOLD)

func build(index):
	stone = [Color("354943"),Color("384661"),Color("844941")][index]
	top = [Color("466662"),Color("48779b"),Color("a75244")][index]
	var sky = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = [Color("481936"),Color("211632"),Color("701933")][index]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c2a9eb")
	env.ambient_light_energy = 0.62
	sky.environment = env
	add_child(sky)
	var sun = DirectionalLight3D.new()
	sun.light_color = Color("ffa089")
	add_child(sun)
	sun.rotation_degrees = Vector3(-54,-32,0)
	platform(0,0,0,44,44)
	for side in [-1,1]:
		brick(self,Vector3(22*side,2,0),Vector3(1,4,44),stone,true)
		brick(self,Vector3(0,2,22*side),Vector3(44,4,1),stone,true)
		brick(self,Vector3(7*side,2.5,2),Vector3(1,5,14),stone,true)
		brick(self,Vector3(7*side,2,2),Vector3(1.02,0.17,14),GOLD)
		platform(4*side,1.3,5)
		platform(4*side,2.6,0)
		platform(4*side,3.9,-5)
		platform(4*side,5.2,-16,6,6)
		cable(Vector3(4*side,5.9,-5),Vector3(4*side,7.2,-16))
	match index:
		0:
			for i in 30:
				var p = Vector3((11+i%3*4)*(-1 if i%2 else 1),0,-18+floor(i/6.0)*8+i%4)
				brick(self,p+Vector3.UP*2,Vector3(1,4,1),Color("674332"),true)
				for j in 3:
					var crown = MeshInstance3D.new()
					crown.mesh = CylinderMesh.new()
					crown.mesh.radial_segments = 6
					crown.mesh.top_radius = 0
					crown.mesh.bottom_radius = 3-j*0.6
					crown.mesh.height = 4
					crown.material_override = materials[stone if j==0 else top]
					add_child(crown)
					crown.position = p+Vector3.UP*(4+j*1.6+i%3)
		1:
			for i in 22:
				var angle = i*PI/10
				platform(round(16*cos(angle)),1.2*(i+1),round(16*sin(angle)),4.6,4.6)
			cable(Vector3(16,3.2,0),Vector3(-16,15.2,0))
			cable(Vector3(-16,15.2,0),Vector3(16,27.2,0))
		2:
			for side in [-1,1]:
				for i in 6:
					platform(side*(10+i*2),1.25*(i+1),0,2,34-i*3)
			cable(Vector3(-20,9.5,8),Vector3(20,9.5,8))
