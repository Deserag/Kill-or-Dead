extends SubViewportContainer

const Models = preload("res://models.gd")
const Arena = preload("res://arena.gd")
var stage = Arena.new()
var fighter
var selected = 0
var viewport = SubViewport.new()

func _ready():
	custom_minimum_size = Vector2(370,470)
	viewport.size = Vector2i(370,470)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	add_child(viewport)
	viewport.add_child(stage)
	var camera = Camera3D.new()
	stage.add_child(camera)
	camera.position = Vector3(0,1.43,-4.8)
	camera.look_at(Vector3.UP*1.08)
	camera.near = .5
	camera.far = 12
	viewport.msaa_3d = Viewport.MSAA_4X
	camera.fov = 33
	var key = DirectionalLight3D.new()
	stage.add_child(key)
	key.rotation_degrees = Vector3(-35,153,0)
	key.light_color = Color("fff3dc")
	key.light_energy = 1.6
	var rim = DirectionalLight3D.new()
	stage.add_child(rim)
	rim.rotation_degrees = Vector3(-24,-45,0)
	rim.light_color = Color("ffb580")
	rim.light_energy = .84
	for i in 2:
		var disk = MeshInstance3D.new()
		disk.mesh = CylinderMesh.new()
		disk.mesh.height = 0.1
		disk.mesh.radial_segments = 24
		disk.position.y = -0.07-i*0.1
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color("403448") if i==0 else Color("fc5533")
		disk.material_override = mat
		stage.add_child(disk)
	select(0)

func select(kind):
	selected = kind
	if fighter:
		fighter.queue_free()
	fighter = Node3D.new()
	stage.add_child(fighter)
	Models.populate(stage,fighter,1,kind,false)

func _process(_dt):
	fighter.rotation.y = -.32
	Models.animate(fighter,1,selected,Time.get_ticks_msec()*.001,false)
