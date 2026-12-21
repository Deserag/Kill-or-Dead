extends Node3D

var meshes = {}
var extent = 22.0
var decks = []
var pads = []
var walls = []
var elapsed = 0.0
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
		extent = 44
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

# Four rotated approaches. The inset stripe marks the landing edge of each deck.
func deck(pos,width,depth,trim):
	platform(pos.x,pos.y,pos.z,width,depth)
	decks.append(pos)
	brick(self,pos-Vector3.UP*.23,Vector3(width+.06,.12,depth+.06),trim)
	brick(self,pos+Vector3.UP*.035,Vector3(width-.6,.025,depth-.6),stone)

func spiral():
	platform(0,0,0,88,88)
	for i in 4:
		var out = [Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT,Vector3.BACK][i]
		var along = out.cross(Vector3.UP)
		var trim = CYAN if i%2==0 else CORAL
		var size = func(w,d): return out.abs()*w+along.abs()*d
		var edge = out*44
		brick(self,edge+Vector3.UP*9,size.call(1,88)+Vector3.UP*18,NAVY,true)
		for height in [1,17]:
			brick(self,edge+Vector3.UP*height,size.call(1.1,88)+Vector3.UP*.16,trim)
		for j in range(-3,4):
			var rib = edge+along*j*12
			brick(self,rib+Vector3.UP*10,size.call(1.7,1.8)+Vector3.UP*20,stone)
			brick(self,rib-out*.9+Vector3.UP*12,size.call(.12,.34)+Vector3.UP*10,trim)
		var signpost = Label3D.new()
		add_child(signpost)
		signpost.position = out*43+Vector3.UP*10+along*6
		signpost.look_at(Vector3.UP*10,Vector3.UP,true)
		signpost.text = "0%d"%(i+1)
		signpost.font_size = 128
		signpost.pixel_size = .043
		signpost.modulate = trim
		signpost.outline_size = 0
		# Ground markings lead from the open court to a jump pad and a wall.
		for j in 6:
			brick(self,out*(3+j)+Vector3.UP*.04-along*6,size.call(.55,.28)+Vector3.UP*.025,trim)
		var pad = out*9-along*6
		pads.append(pad)
		brick(self,pad+Vector3.UP*.05,Vector3(3,.09,3),trim)
		brick(self,pad+Vector3.UP*.11,Vector3(2.6,.04,2.6),NAVY)
		for j in 3:
			brick(self,pad+Vector3.UP*.15+along*(j-1)*.62,size.call(1+j*.42,.22)+Vector3.UP*.04,trim)
		var wall = AnimatableBody3D.new()
		add_child(wall)
		wall.sync_to_physics = false
		wall.position = out*12-along*14+Vector3.UP*8
		var hit = CollisionShape3D.new()
		hit.shape = BoxShape3D.new()
		hit.shape.size = size.call(1,14)+Vector3.UP*9
		wall.add_child(hit)
		brick(wall,Vector3.ZERO,hit.shape.size,NAVY)
		for y in [-4.3,0,4.3]:
			brick(wall,Vector3.UP*y,size.call(1.05,14.05)+Vector3.UP*.14,trim)
		for j in 5:
			brick(wall,along*(j-2)*2.8,size.call(1.04,.09)+Vector3.UP*8.4,stone)
		walls.append(wall)
		deck(out*8-along*16+Vector3.UP*6,5,5,trim)
		deck(out*10-along*24+Vector3.UP*7,7,6,trim)
		for j in 6:
			var at = out*(24+2*sin(j*PI*.5))+along*(5-4.8*j)+Vector3.UP*(1.55*(j+1))
			deck(at,5,4.6,trim)
		var summit = out*24-along*26+Vector3.UP*10.85
		deck(summit,10,9,trim)
		cable(summit+Vector3.UP*2.15,out*10-along*24+Vector3.UP*9.15)
		cable(summit+Vector3.UP*2.15,-along*24+out*5+Vector3.UP*3.7)
		# Low cover and outer flanking line.
		for j in [-1,1]:
			var cover = out*34+along*12*j
			deck(cover+Vector3.UP*2.5,6,6,trim)
			brick(self,cover+Vector3.UP*.85,Vector3(5,1.7,5),NAVY,true)
	advance(0)

func advance(dt):
	elapsed += dt
	for i in walls.size():
		walls[i].position.y = 8+3.3*sin(elapsed*.86+i*PI*.5)

func lift_at(pos):
	if pos.y<-.1 or pos.y>.23:
		return false
	for pad in pads:
		if abs(pos.x-pad.x)<1.5 and abs(pos.z-pad.z)<1.5:
			return true
	return false
