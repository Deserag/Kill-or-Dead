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
var weapon_type = 0
var swing_time = 0.0
var swing_duration = .36
var swing_side = 1
var recoil = 0.0
var arena_ref
var wall_running = false
var wall_roll = 0.0
var lift_time = 0.0
var launch_velocity = Vector3.ZERO
var kick = 0.0
var kick_speed = 0.0
var side_kick = 0.0
var mantle = Vector3.ZERO
var mantle_up = 0.0
var loading = false
var tilt = 0.0
var stride = 0.0

func setup(arena,weapon,kind):
	arena_ref = arena
	var collider = CollisionShape3D.new()
	collider.shape = CapsuleShape3D.new()
	collider.shape.height = 1.8
	collider.shape.radius = 0.38
	collider.position.y = 0.9
	add_child(collider)
	add_child(eye)
	eye.position.y = 1.55
	eye.near = .1
	eye.far = 210
	eye.fov = 82
	eye.current = true
	equip(arena,weapon,kind)

func equip(arena,weapon,kind):
	if gun:
		gun.queue_free()
	gun = Node3D.new()
	eye.add_child(gun)
	weapon_type = weapon
	swing_time = 0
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
		g.rod(Vector3(0,-.23,.063),Vector3(0,.11 if weapon==3 else .24,.016),.026,.018,steel)
		if weapon!=3:
			g.rod(Vector3(-.1,.068,.024),Vector3(.1,.068,.024),.023,.023,bone)
		match weapon:
			3:
				# Broad parallel edges, a raised central ridge and a short point.
				g.shell(Vector3(0,.1,.02),.145,.024,.038,bone)
				var ring = [Vector3(-.059,0,0),Vector3(0,0,.022),Vector3(.059,0,0),Vector3(0,0,-.022)]
				var base = Vector3(0,.12,.02)
				var shoulder = Vector3(.012,.5,-.05)
				var point = Vector3(.023,.6,-.077)
				for i in 4:
					var j = (i+1)%4
					var color = Color("e2e8ee") if i%2==0 else Color("8ba3bf")
					var a = base+ring[i]
					var b = base+ring[j]
					var c = shoulder+ring[i]*.87
					var d = shoulder+ring[j]*.87
					g.triangle(a,b,c,color)
					g.triangle(b,d,c,color)
					g.triangle(c,d,point,color)
			4:
				g.shell(Vector3(0,.267,-.012),.21,.087,.11,steel)
				for side in [-1,1]:
					g.shell(Vector3(side*.176,.267,-.012),.064,.108,.13,bone)
				g.shell(Vector3(0,.265,-.012),.054,.102,.127,glow)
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

func shoot(code):
	if melee:
		swing_side *= -1
		swing_duration = .46 if weapon_type==4 else .33
		swing_time = swing_duration
	var strength = 1.65 if code.left(6) in ["FI-005","FI-012","FI-016"] else 1.0
	recoil = .115 if melee else .082
	kick_speed = 2.8*strength
	side_kick = .022*strength*(1 if sin(stride+float(Time.get_ticks_msec())*.01)>0 else -1)

# Sweep the complete capsule up, over the lip and down before accepting a climb.
func try_climb(normal):
	if abs(normal.y)>.15 or normal.dot(basis.z)<.55:
		return false
	var raised = global_transform
	var up = Vector3.UP*1.35
	var forward = -normal*.94
	if test_move(raised,up):
		return false
	raised.origin += up
	if test_move(raised,forward):
		return false
	raised.origin += forward
	var hit = KinematicCollision3D.new()
	if not test_move(raised,-up,hit) or hit.get_normal().y<.8:
		return false
	mantle_up = 1.35+hit.get_travel().y+.035
	mantle = forward
	velocity = Vector3.ZERO
	return true

func step(dt,speed,jump,axis_override=null):
	wall_running = false
	wall_roll = move_toward(wall_roll,0,dt*.7)
	eye.rotation.z = wall_roll
	kick_speed -= (kick*390+kick_speed*28)*dt
	kick = clampf(kick+kick_speed*dt,0,.135)
	side_kick = move_toward(side_kick,0,dt*.19)
	recoil = max(0.0,recoil-dt)
	tilt = move_toward(tilt,1 if loading else 0,dt*5)
	var gait = minf(1,get_real_velocity().length()*.14) if is_on_floor() else 0.0
	stride += gait*dt*9
	gun.position = Vector3(.24+.011*gait*sin(stride),-.21-.069*tilt+.008*gait*cos(stride*2),-.49+kick)
	flash.visible = recoil>0.04 and not melee
	gun.rotation.x = -kick*11 if melee else kick*1.22
	gun.rotation.y = side_kick
	gun.rotation.z = (.16 if melee else -.045)+tilt*.73
	if melee and swing_time>0:
		swing_time = maxf(0,swing_time-dt)
		var t = 1-swing_time/swing_duration
		var arc = .28*sin(PI*t/.22) if t<.22 else -sin(PI*(t-.22)/.78)
		if weapon_type in [3,8]:
			gun.rotation.z += arc*1.38*swing_side
			gun.rotation.y += arc*.64*swing_side
			gun.position.x += arc*.23*swing_side
		else:
			gun.rotation.x += arc*1.24
			gun.position.y += arc*.08
		gun.position.z += arc*.12
	var axis = Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))).normalized()
	if axis_override != null:
		axis = axis_override
	var wish = basis*Vector3(axis.x,0,axis.y)
	if mantle!=Vector3.ZERO:
		status = "Подъём"
		var delta = Vector3.UP*minf(mantle_up,dt*9) if mantle_up>0 else mantle.limit_length(dt*8)
		if move_and_collide(delta):
			mantle = Vector3.ZERO
		elif mantle_up>0:
			mantle_up = maxf(0,mantle_up-delta.y)
		else:
			mantle = mantle.move_toward(Vector3.ZERO,dt*8)
		return
	lift_time = maxf(0,lift_time-dt)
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
	if not rope and is_on_floor() and arena_ref.lift_at(position):
		launch_velocity = arena_ref.launch_at(position)
		velocity = launch_velocity
		lift_time = 2.4
		wall_time = 0
		status = "Прыжковая площадка"
	elif is_on_floor() or rope:
		wall_time = 0
		if jump:
			velocity.y = jump_speed
		rope = []
	elif is_on_wall_only() and axis.y<0:
		var normal = get_wall_normal()
		var tangent = wish.slide(normal)
		if (jump or Input.is_physical_key_pressed(KEY_SPACE)) and try_climb(normal):
			return
		if tangent.length()>0.4 and wall_time<wall_limit and not jump:
			wall_running = true
			wall_roll = move_toward(wall_roll,normal.dot(basis.x)*.115,dt*1.7)
			var rise = velocity.y
			status = "Бег по стене   •   Пробел оттолкнуться"
			wall_time += dt
			velocity = tangent.normalized()*speed*1.25-normal*2
			velocity.y = maxf(rise,1.8-wall_time*1.4)
		elif jump and wall_time<wall_limit:
			push_off = normal*12
			velocity.y = jump_speed
			wall_time = 0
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
	if lift_time>0 and not is_on_floor():
		velocity.x = launch_velocity.x
		velocity.z = launch_velocity.z
	velocity += push_off
	push_off = push_off.move_toward(Vector3.ZERO,dt*36)
	move_and_slide()
	if not arena_ref.is_spiral and position.y < -6:
		position = Vector3(0,1,10)
		velocity = Vector3.ZERO
