extends Node3D

var meshes = {}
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
	env.background_color = [Color("240f26"),Color("211632"),Color("39152b")][index]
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
	stadium(index)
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

# Decorative geometry has no colliders. One mesh for the entire skyline.
func stadium(index):
	var g = preload("res://forge.gd").new()
	var rng = RandomNumberGenerator.new()
	rng.seed = 308+index
	var accent = [Color("ff414c"),Color("c14cff"),Color("ff7838")][index]
	var center = Vector3(17,39,-104)
	for layer in 5:
		var p = center+Vector3.BACK*layer*.16
		var r = [25,22,20,19,18.3][layer]
		g.rod(p,p+Vector3.BACK*.06,r,r,[accent.darkened(.78),accent.darkened(.48),accent,Color("ffe486"),Color("130e21")][layer],64)
	for i in 550:
		var p = Vector3(rng.randf_range(-1,1),rng.randf_range(.04,1),rng.randf_range(-1,1)).normalized()*154
		g.rod(p,p+Vector3.UP*.19,rng.randf_range(.042,.19),0,Color("c7b9ef"),4)
	for i in 48:
		var angle = TAU*i/48
		var axis = Vector3(cos(angle),0,sin(angle))
		var tangent = axis.cross(Vector3.UP)
		for tier in 3:
			var p = axis*(34+tier*3)+Vector3.UP*(4+tier*2)
			var span = tangent*(2.32+tier*.2)
			g.rod(p-span,p+span,1.42,1.42,Color("271936"),6)
			var trim = p-axis*1.41
			g.rod(trim-span,trim+span,.07,.07,accent,4)
			for j in 5:
				var seat = p+span*(j*.38-.8)+Vector3.UP*1.2
				var head = seat+Vector3.UP*rng.randf_range(.46,1.08)
				g.rod(seat,head,.41,.19,Color("100c1e"),4)
				g.rod(head-axis*.2,head-axis*.24,.065,.067,accent,4)
		if i%4==0:
			var base = axis*39
			g.rod(base,base+Vector3.UP*19,2.7,.31,Color("191327"),5)
			g.rod(base+Vector3.UP*19,base+Vector3.UP*21,.32,0,accent,5)
		for radius in [3.7,9.3,18.6]:
			var p = axis*radius+Vector3.UP*.032
			var edge = tangent*radius*.0657
			g.rod(p-edge,p+edge,.024,.024,top.lightened(.18),4,.45)
	var skyline = MeshInstance3D.new()
	skyline.mesh = g.bake(true)
	skyline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(skyline)
