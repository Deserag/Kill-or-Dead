extends Node3D

var meshes = {}
var extent = 22.0
var decks = []
var pads = []
var walls = []
var elapsed = 0.0
var is_spiral = false
var graph = AStar3D.new()
var panels = []
var phase_slabs = []
var pad_links = []
var spawn_points = []
var spawn_nodes = []
const KILL_Y = -12.0
const CYAN = Color("51f3eb")
const CORAL = Color("ff794c")
const NAVY = Color("19233d")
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
		mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		if tint in [CYAN,CORAL]:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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
	if index==1:
		is_spiral = true
		extent = 68
		stone = Color("263651")
		top = Color("476183")
		sun.light_color = Color("ffe6cf")
		env.ambient_light_color = Color("c6dfff")
		env.background_color = Color("181934")
		spiral()
		stadium(index)
		return
	platform(0,0,0,44,44)
	stadium(index)
	for side in [-1,1]:
		brick(self,Vector3(22*side,2,0),Vector3(1,4,44),stone,true)
		brick(self,Vector3(0,2,22*side),Vector3(44,4,1),stone,true)
		brick(self,Vector3(7*side,2.5,2),Vector3(1,5,14),stone,true)
		brick(self,Vector3(7*side,2,2),Vector3(1.02,0.17,14.02),GOLD)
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
			var p = axis*((69 if index==1 else 34)+tier*3)+Vector3.UP*(4+tier*2)
			var span = tangent*((4.58 if index==1 else 2.32)+tier*.2)
			g.rod(p-span,p+span,1.42,1.42,Color("271936"),6)
			var trim = p-axis*1.41
			g.rod(trim-span,trim+span,.07,.07,accent,4)
			for j in 5:
				var seat = p+span*(j*.38-.8)+Vector3.UP*1.2
				var head = seat+Vector3.UP*rng.randf_range(.46,1.08)
				g.rod(seat,head,.41,.19,Color("100c1e"),4)
				g.rod(head-axis*.2,head-axis*.24,.065,.067,accent,4)
		if i%4==0:
			var base = axis*(75 if index==1 else 39)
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

# Modular, asymmetric platforms; stairs form the ground-only route graph.
func deck(pos,width,depth,trim=CYAN):
	var mesh = brick(self,pos-Vector3.UP*.4,Vector3(width,.8,depth),stone,true)
	phase_slabs.append(mesh.get_parent().get_rid())
	brick(self,pos+Vector3.UP*.025,Vector3(width,.05,depth),top)
	decks.append(pos)
	var id = graph.get_available_point_id()
	graph.add_point(id,pos+Vector3.UP*.85)
	for x in [-1,0,1]:
		for z in [-1,0,1]:
			spawn_points.append(pos+Vector3(x*width*.3,.85,z*depth*.3))
			spawn_nodes.append(id)
	return id

func link(a,b,from,to):
	# A shallow stepped flight with continuous sloped collision for capsule movement.
	var direction = (to-from)
	var horizontal = Vector3(direction.x,0,direction.z)
	var length = horizontal.length()
	var steps = maxi(1,ceili(absf(direction.y)/.24))
	var side = horizontal.normalized().cross(Vector3.UP)
	for i in steps:
		var t = (i+.5)/steps
		var point = from.lerp(to,t)
		var step = brick(self,point-Vector3.UP*.13,Vector3(10,.25,length/steps+.06),stone)
		step.look_at(point+horizontal)
	var ramp = brick(self,(from+to)/2-Vector3.UP*.25,Vector3(10,.5,direction.length()),stone,true).get_parent()
	ramp.look_at(ramp.position+direction)
	ramp.get_child(1).hide()
	var previous = a
	for point in [from,to]:
		var id = graph.get_available_point_id()
		graph.add_point(id,point+Vector3.UP*.85)
		graph.connect_points(previous,id)
		previous = id
	graph.connect_points(previous,b)

func moving_panel(origin,travel,offset):
	var body = AnimatableBody3D.new()
	add_child(body)
	body.sync_to_physics = false
	body.position = origin-Vector3.UP*.3
	var hit = CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(8,.6,8)
	body.add_child(hit)
	brick(body,Vector3.ZERO,hit.shape.size,stone)
	brick(body,Vector3.UP*.33,Vector3(7.6,.06,7.6),GOLD)
	panels.append([body,origin-Vector3.UP*.3,travel,offset])

func add_pad(from,to):
	pads.append(from)
	pad_links.append([from,to])
	brick(self,from+Vector3.UP*.06,Vector3(3,.12,3),CYAN)
	brick(self,from+Vector3.UP*.13,Vector3(2,.04,2),NAVY)

func spiral():
	# Central reactor; no floor across the abyss.
	brick(self,Vector3(0,20,-8),Vector3(10,48,10),NAVY,true)
	brick(self,Vector3(0,20,-13.1),Vector3(2,46,.2),CYAN)
	var positions = [Vector3(0,0,10),Vector3(28,4,10),Vector3(28,8,-20),Vector3(0,12,-20),Vector3(-28,16,-20),Vector3(-28,21,10),Vector3(-5,25,34)]
	var sizes = [Vector2(24,16),Vector2(16,16),Vector2(16,16),Vector2(18,16),Vector2(16,18),Vector2(16,16),Vector2(18,18)]
	for i in positions.size():
		deck(positions[i],sizes[i].x,sizes[i].y)
		if i>0:
			var dir = (positions[i]-positions[i-1])
			dir.y = 0
			dir = dir.normalized()
			var half_a = absf(dir.x)*sizes[i-1].x*.5+absf(dir.z)*sizes[i-1].y*.5
			var half_b = absf(dir.x)*sizes[i].x*.5+absf(dir.z)*sizes[i].y*.5
			# Final diagonal is a bridge via a separate horizontal landing.
			if i==6:
				continue
			# Deck node IDs are not necessarily consecutive after adding stairs.
			var a = graph.get_closest_point(positions[i-1]+Vector3.UP*.85)
			var b = graph.get_closest_point(positions[i]+Vector3.UP*.85)
			link(a,b,positions[i-1]+dir*half_a,positions[i]-dir*half_b)
	var final_landing = deck(Vector3(-28,25,34),16,12,GOLD)
	var previous = graph.get_closest_point(positions[5]+Vector3.UP*.85)
	link(previous,final_landing,Vector3(-28,21,18),Vector3(-28,25,28))
	link(final_landing,graph.get_closest_point(positions[6]+Vector3.UP*.85),Vector3(-20,25,34),Vector3(-14,25,34))
	# Offshoots and isolated parallel platforms connected by moving panels or pads.
	deck(Vector3(15,8,-20),6,12,GOLD)
	deck(Vector3(-14,16,-20),6,12,GOLD)
	deck(Vector3(8,4,30),12,10,GOLD)
	moving_panel(Vector3(0,0,18),Vector3(8,4,5),0.)
	moving_panel(Vector3(28,4,1),Vector3(0,4,-12),1.2)
	moving_panel(Vector3(-28,16,-8),Vector3(0,5,9),2.4)
	moving_panel(Vector3(-8,0,15),Vector3(0,12,0),.7)
	moving_panel(Vector3(16,8,-20),Vector3(-7,4,0),2.)
	add_pad(Vector3(8,0,10),Vector3(28,4,10))
	add_pad(Vector3(28,4,6),Vector3(28,8,-20))
	add_pad(Vector3(24,8,-20),Vector3(0,12,-20))
	add_pad(Vector3(-5,12,-20),Vector3(-28,16,-20))
	add_pad(Vector3(-28,16,-16),Vector3(-28,21,10))
	add_pad(Vector3(-24,21,15),Vector3(-5,25,34))
	add_pad(Vector3(0,0,15),Vector3(8,4,30))
	brick(self,Vector3(11,2,23),Vector3(.65,5,10),NAVY,true)
	for i in positions.size():
		var p = positions[i]
		# Wall runs have a clear lane beside the wall, not a blocking wall on the staircase.
		var wall = brick(self,p+Vector3(sizes[i].x*.5-1,3,-sizes[i].y*.5+3.5),Vector3(.8,6,7),NAVY,true)
		brick(self,p+Vector3(sizes[i].x*.5-1.42,5.5,-sizes[i].y*.5+3.5),Vector3(.1,.15,7),CYAN)
		walls.append(wall.get_parent())
	cable(Vector3(0,2,16),Vector3(8,6,30))
	cable(Vector3(28,6,10),Vector3(28,10,-20))
	cable(Vector3(-28,18,-20),Vector3(-28,23,10))
	advance(0)

func advance(dt):
	elapsed += dt
	for panel in panels:
		panel[0].position = panel[1]+panel[2]*(.5+.5*sin(elapsed*.5+panel[3]))

func launch_at(pos):
	for link_data in pad_links:
		var origin = link_data[0]
		if absf(pos.y-origin.y)<.3 and absf(pos.x-origin.x)<1.5 and absf(pos.z-origin.z)<1.5:
			var delta = link_data[1]-pos
			var time = 2.4
			return Vector3(delta.x/time,(delta.y+11*time*time)/time,delta.z/time)
	return Vector3.ZERO

func lift_at(pos):
	return launch_at(pos)!=Vector3.ZERO
