extends CharacterBody3D

var eye = Camera3D.new()
var rope = []
var along = 0.0
var push_off = Vector3.ZERO
var wall_time = 0.0
var status = ""
var gun
var flash
var recoil = 0.0

func setup(arena,weapon):
	var collider = CollisionShape3D.new()
	collider.shape = CapsuleShape3D.new()
	collider.shape.height = 1.8
	collider.shape.radius = 0.38
	collider.position.y = 0.9
	add_child(collider)
	add_child(eye)
	eye.position.y = 1.55
	eye.fov = 82
	eye.current = true
	gun = Node3D.new()
	eye.add_child(gun)
	var dark = Color("243144")
	arena.brick(gun,Vector3(0,-0.07,0.08),Vector3(0.075,0.19,0.095),dark)
	arena.brick(gun,Vector3.ZERO,Vector3(0.13,0.12,0.36),Color("477581"))
	arena.brick(gun,Vector3(0,0.065,0),Vector3(0.025,0.012,0.21),arena.GOLD)
	for i in weapon+1:
		arena.brick(gun,Vector3((i-weapon*0.5)*0.065,0,-0.22),Vector3(0.06,0.07,0.2),dark)
	flash = arena.brick(gun,Vector3(0,0,-0.35),Vector3.ONE*0.09,arena.GOLD)
	flash.hide()

func attach(cables):
	if rope:
		rope = []
		return
	var best = 2.2
	for line in cables:
		var point = Geometry3D.get_closest_point_to_segment(global_position+Vector3.UP*2,line[0],line[1])
		var dist = point.distance_to(global_position+Vector3.UP*2)
		if dist < best:
			best = dist
			rope = line
			along = point.distance_to(line[0])

func step(dt,speed,jump,axis_override=null):
	recoil = max(0.0,recoil-dt)
	gun.position = Vector3(0.24,-0.21,-0.49+recoil)
	flash.visible = recoil>0.045
	var axis = Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).normalized()
	if axis_override != null:
		axis = axis_override
	var wish = basis*Vector3(axis.x,0,axis.y)
	if rope and not jump:
		var line = rope[1]-rope[0]
		var direction = line.normalized()
		along = clamp(along+dt*speed*1.5*wish.dot(direction.normalized()),0,line.length())
		position = rope[0]+direction*along-Vector3.UP*2
		velocity = Vector3.ZERO
		status = "Канат   •   WASD движение   E отпустить"
		return
	status = ""
	velocity.x = wish.x*speed
	velocity.z = wish.z*speed
	velocity.y -= dt*22
	if is_on_floor() or rope:
		wall_time = 0
		if jump:
			velocity.y = 9.6
		rope = []
	elif is_on_wall_only() and wall_time<1.6 and axis.y<0:
		var normal = get_wall_normal()
		var tangent = wish.slide(normal)
		if tangent.length()>0.4:
			status = "Бег по стене   •   Пробел оттолкнуться"
			wall_time += dt
			velocity = tangent.normalized()*speed*1.25-normal*2
			velocity.y = -0.5
			if jump:
				push_off = normal*12
				velocity.y = 9.5
	velocity += push_off
	push_off = push_off.move_toward(Vector3.ZERO,dt*36)
	move_and_slide()
	if position.y < -6:
		position = Vector3(0,1,10)
		velocity = Vector3.ZERO
