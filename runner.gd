extends CharacterBody3D

var gravity = 1.0
var magnetic = false
var ceiling_time = 0.0
var jump_speed = 9.6
var rope_speed = 1.0
var wall_limit = 1.6
var air_control = 1.0
var extra_jumps = 0
var remaining_jumps = 0
var dash_time = 0.0
var dash_count = 1
var dash_max = 1
var dash_recovery = 2.0
var float_time = 0.0
var drag_time = 0.0
var drag_goal = Vector3.ZERO
var eye = Camera3D.new()
var rope = []
var along = 0.0
var push_off = Vector3.ZERO
var wall_time = 0.0
var status = ""
var gun
var melee = false
var flash
var recoil = 0.0

func setup(arena,weapon,kind):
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
	equip(arena,weapon,kind)

func equip(arena,weapon,kind):
	if gun:
		gun.queue_free()
	gun = Node3D.new()
	eye.add_child(gun)
	melee = weapon in [3,4,5,6]
	var dark = Color("292130")
	var tint = Color(preload("res://models.gd").TINT[kind])
	arena.brick(gun,Vector3(0,-0.09,0.07),Vector3(0.11,0.14,0.14),tint)
	arena.brick(gun,Vector3(0,-0.07,0.08),Vector3(0.075,0.19,0.095),dark)
	if weapon in [3,4,5,6]:
		arena.brick(gun,Vector3(0,0.08,0),Vector3(0.04,0.43,0.04),dark)
		if weapon==3:
			arena.brick(gun,Vector3(0,0.24,0),Vector3(0.065,0.45,0.035),Color("ff4a42"))
		elif weapon==4:
			arena.brick(gun,Vector3(0,0.23,0),Vector3(0.19,0.13,0.22),arena.GOLD)
		else:
			arena.brick(gun,Vector3(0,0.25,0),Vector3.ONE*0.12,Color("be73ff") if weapon==5 else Color("ea2244")).rotation.z = 0.7
	else:
		arena.brick(gun,Vector3.ZERO,Vector3(0.13,0.12,0.36),Color("635471"))
		arena.brick(gun,Vector3(0,0.065,0),Vector3(0.025,0.012,0.21),arena.GOLD)
		for i in (2 if weapon==1 else 1):
			arena.brick(gun,Vector3((i-0.5 if weapon==1 else 0)*0.065,0,-0.22),Vector3(0.06,0.07,0.4 if weapon==2 else 0.2),dark)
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
	flash.visible = recoil>0.045 and not melee
	gun.rotation.x = -recoil*12 if melee else 0
	var axis = Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))).normalized()
	if axis_override != null:
		axis = axis_override
	var wish = basis*Vector3(axis.x,0,axis.y)
	if rope and not jump:
		var line = rope[1]-rope[0]
		var direction = line.normalized()
		along = clamp(along+dt*speed*1.5*rope_speed*wish.dot(direction.normalized()),0,line.length())
		position = rope[0]+direction*along-Vector3.UP*2
		velocity = Vector3.ZERO
		status = "Канат   •   WASD движение   E отпустить"
		return
	status = ""
	if not is_on_floor():
		wish *= air_control
	else:
		remaining_jumps = extra_jumps
	velocity.x = wish.x*speed
	velocity.z = wish.z*speed
	velocity.y -= dt*22*gravity
	if magnetic and is_on_ceiling() and ceiling_time<2 and not jump:
		velocity.y = 2.0
		ceiling_time += dt
	if is_on_floor():
		ceiling_time = 0
	if is_on_floor() or rope:
		wall_time = 0
		if jump:
			velocity.y = jump_speed
		rope = []
	elif is_on_wall_only() and wall_time<wall_limit and axis.y<0:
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
	elif jump and remaining_jumps>0:
		velocity.y = jump_speed
		remaining_jumps -= 1
	dash_time -= dt
	if dash_time<=0 and dash_count<dash_max:
		dash_count += 1
		dash_time = dash_recovery
	if float_time>0 and Input.is_physical_key_pressed(KEY_SPACE):
		velocity.y = 0
	float_time -= dt
	if drag_time>0:
		drag_time -= dt
		velocity = (drag_goal-position).limit_length(1)*23
		if position.distance_to(drag_goal)<1 or jump:
			drag_time = 0
	velocity += push_off
	push_off = push_off.move_toward(Vector3.ZERO,dt*36)
	move_and_slide()
	if position.y < -6:
		position = Vector3(0,1,10)
		velocity = Vector3.ZERO
