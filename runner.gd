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
var loading = false
var tilt = 0.0
var stride = 0.0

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
	melee = weapon in [3,4,5,6,8]
	var dark = Color("292130")
	var tint = Color(preload("res://models.gd").TINT[kind])
	var bone = Color("d7c6a9")
	var glow = Color("ff6322")
	var steel = Color("685c74")
	var g = preload("res://forge.gd").new()
	g.rod(Vector3(.08,-.24,.24),Vector3(0,-.093,.07),.08,.055,tint)
	g.shell(Vector3(0,-.086,.066),.064,.076,.087,dark)
	for j in 3:
		g.shell(Vector3(-.052,-.06-j*.03,.042),.024,.016,.045,bone)
	if melee:
		g.rod(Vector3(0,-.23,.063),Vector3(0,.24,0),.026,.018,steel)
		g.rod(Vector3(-.1,.068,.024),Vector3(.1,.068,.024),.023,.023,bone)
		match weapon:
			3:
				g.rod(Vector3(0,.07,.02),Vector3(0,.47,-.047),.065,0,bone,4,.46)
				g.rod(Vector3(-.016,.07,.047),Vector3(0,.45,-.04),.025,0,glow,4)
			4:
				g.rod(Vector3(0,.234,-.163),Vector3(0,.234,.117),.105,.091,steel,8)
				for z in [-.15,.064]:
					g.rod(Vector3(0,.234,z),Vector3(0,.234,z+.038),.114,.114,glow,8)
			5,6:
				var crystal = Color("c975ff") if weapon==5 else Color("ff184d")
				g.rod(Vector3(0,.176,0),Vector3(0,.31,0),.016,.072,crystal,5)
				g.rod(Vector3(0,.31,0),Vector3(0,.42,0),.072,0,crystal,5)
				for side in [-1,1]:
					g.rod(Vector3(0,.145,0),Vector3(.118*side,.35,0),.043,0,bone)
			8:
				for side in [-1,1]:
					var tip = Vector3(.123*side,.34,0)
					g.rod(Vector3(0,.2,0),tip,.046,.023,steel)
					g.rod(tip,Vector3(.074*side,.18,0),.027,0,bone)
	else:
		g.rod(Vector3(0,0,.12),Vector3(0,0,-.21),.089,.068,steel,8)
		g.shell(Vector3(0,.025,.042),.078,.06,.076,dark)
		g.shell(Vector3(0,.088,.054),.03,.016,.041,bone)
		for i in 4:
			g.shell(Vector3(-.069,.042,.08-i*.031),.011,.023,.009,glow)
		var length = [.39,.32,.56,0,0,0,0,.295][weapon]
		for i in (2 if weapon in [1,2] else 1):
			var x = (i-.5)*.084 if weapon in [1,2] else 0
			g.rod(Vector3(x,0,-.14),Vector3(x,0,-length),.045,.033,dark,8)
			for j in (6 if weapon==2 else 2):
				var z = -length+.016+j*.035
				g.rod(Vector3(x,0,z),Vector3(x,0,z+.017),.048,.048,Color("59ffed") if weapon==2 else bone,8)
		if weapon==7:
			g.rod(Vector3(-.069,-.05,0),Vector3(-.15,-.05,0),.096,.085,steel,10)
		if weapon==0:
			g.rod(Vector3(0,.108,0),Vector3(0,.108,-.14),.044,.049,dark,8)
			g.rod(Vector3(0,.108,0),Vector3(0,.108,.004),.032,.032,glow,8)
	var shell = MeshInstance3D.new()
	shell.mesh = g.bake()
	gun.add_child(shell)
	flash = arena.brick(gun,Vector3(0,0,-.57 if weapon==2 else -.39),Vector3.ONE*.083,arena.GOLD)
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
	tilt = move_toward(tilt,1 if loading else 0,dt*5)
	var gait = minf(1,get_real_velocity().length()*.14) if is_on_floor() else 0.0
	stride += gait*dt*9
	gun.position = Vector3(.24+.011*gait*sin(stride),-.21-.069*tilt+.008*gait*cos(stride*2),-.49+recoil)
	flash.visible = recoil>0.045 and not melee
	gun.rotation.x = -recoil*12 if melee else recoil*.95
	gun.rotation.z = (.16 if melee else -.045)+tilt*.73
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
