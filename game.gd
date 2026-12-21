extends Node3D

const Arena = preload("res://arena.gd")
const Runner = preload("res://runner.gd")
const PORT = 27840
const State = preload("res://state.gd")
const Kit = preload("res://arsenal.gd")
const Models = preload("res://models.gd")
const SKILLS = Kit.PATHS
var preview
var path_choice
var constructs = {}
var machines = {}
var construct_id = 0
var roster_ready = false
var test_slot = 0
var deployed_in_test = false
var cross
var last_hits = 0
var hud_flash = 0.0
var arena
var player
var panel
var hud
var readout
var address
var map_choice
var hero
var weapon
var low
var info
var heroes = {}
var avatars = {}
var foes = {}
var visuals = {}
var bonus = 0
const REWARDS = ["", "Клык   +12% урона", "Перо   +10% скорости", "Кора   +15 HP"]
var boss_pending = false
var wave = 0
var remaining = 0
var spawn_timer = 0.0
var tick = 0.0
var serial = 0
var local_fire = 0.0
var playing = false
var jumping = false
var ended = false
var menu_open = false
var skill_buttons = []
var network
var joining = false
var test = ""

func label(parent,caption,size=18,color=Color.WHITE):
	var node = Label.new()
	node.text = caption
	node.add_theme_font_size_override("font_size",size)
	node.add_theme_color_override("font_color",color)
	node.add_theme_color_override("font_outline_color",Color("101d2c"))
	node.add_theme_constant_override("outline_size",4)
	parent.add_child(node)
	return node

func button(parent,caption,callback):
	var btn = Button.new()
	btn.text = caption
	btn.custom_minimum_size = Vector2(0,39)
	btn.pressed.connect(callback)
	parent.add_child(btn)
	return btn

func options(parent,items):
	var select = OptionButton.new()
	for item in items:
		select.add_item(item)
	select.custom_minimum_size.y = 36
	parent.add_child(select)
	return select

func _ready():
	var layer = CanvasLayer.new()
	add_child(layer)
	var bg = ColorRect.new()
	layer.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("160e20")
	var center = CenterContainer.new()
	bg.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var row = HBoxContainer.new()
	center.add_child(row)
	preview = preload("res://roster.gd").new()
	row.add_child(preview)
	var box = VBoxContainer.new()
	row.add_child(box)
	box.custom_minimum_size.x = 480
	box.add_theme_constant_override("separation",5)
	label(box,"KILL / OR DEAD     α",46,Arena.GOLD)
	label(box,"01    АРЕНА                 02    СУЩЕСТВО                 03    ОРУЖИЕ      04    ПУТЬ",14,Color("f88365"))
	map_choice = options(box,Arena.NAMES)
	hero = options(box,Kit.HEROES)
	hero.item_selected.connect(preview.select)
	weapon = options(box,Kit.WEAPONS)
	path_choice = options(box,SKILLS)
	low = CheckBox.new()
	low.text = "Экономный режим   /   70% разрешения 3D"
	low.button_pressed = true
	box.add_child(low)
	button(box,"Одиночный забег",start.bind(0))
	button(box,"Создать игру до 6 игроков",start.bind(1))
	address = LineEdit.new()
	address.placeholder_text = "IP ведущего     •     UDP 27840"
	box.add_child(address)
	button(box,"Присоединиться",start.bind(2))
	info = label(box,"Карту выбирает ведущий.  Esc — меню в игре.",16)
	button(box,"Выход",get_tree().quit)
	hud = Control.new()
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.hide()
	readout = label(hud,"")
	readout.position = Vector2(22,16)
	cross = label(hud,"+",26)
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel = PanelContainer.new()
	hud.add_child(panel)
	var skills = VBoxContainer.new()
	panel.add_child(skills)
	label(skills,"  ЭВОЛЮЦИЯ    /    TAB",23,Arena.GOLD)
	label(skills,"  +1 путь за волну. Бой продолжается.  ",16)
	for i in SKILLS.size():
		skill_buttons.append(button(skills,SKILLS[i],learn.bind(i)))
	button(skills,"Закрыть",toggle)
	button(skills,"В главное меню",reset)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.hide()
	multiplayer.connected_to_server.connect(func(): register.rpc_id(1,hero.selected,weapon.selected,path_choice.selected))
	multiplayer.connection_failed.connect(failed)
	multiplayer.server_disconnected.connect(reset)
	multiplayer.peer_disconnected.connect(remove_hero)
	hud.visibility_changed.connect(func(): bg.visible = not hud.visible)
	var args = OS.get_cmdline_user_args()
	if args:
		test = args[0]
		if test=="host":
			map_choice.select(1)
			start(1)
		elif test=="client":
			address.text = "127.0.0.1"
			test_slot = int(args[1])
			hero.select(test_slot%5)
			path_choice.select(test_slot%5)
			start(2)
		elif test=="smoke":
			start(0)

func reset():
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if network:
		network.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	get_tree().reload_current_scene.call_deferred()

func failed():
	joining = false
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	info.text = "Не удалось подключиться. Проверьте адрес и порт."

func start(mode):
	if joining:
		return
	if mode:
		multiplayer.server_relay = false
		network = ENetMultiplayerPeer.new()
		var result
		if mode==1:
			result = network.create_server(PORT,5)
		else:
			if not address.text.strip_edges().is_valid_ip_address():
				info.text = "Введите IP ведущего"
				return
			result = network.create_client(address.text.strip_edges(),PORT)
		if result!=OK:
			failed()
			return
		multiplayer.multiplayer_peer = network
		if mode==2:
			info.text = "Подключение…"
			joining = true
			return
	add_hero(1,hero.selected,weapon.selected,path_choice.selected)
	begin(map_choice.selected,heroes[1].pos)
	if mode==0:
		next_wave()
	else:
		readout.text = "Ждём игроков  •  1/6   •   UDP 27840"

func remove_hero(id):
	heroes.erase(id)
	for key in constructs.keys():
		if constructs[key].owner==id:
			constructs.erase(key)

func add_hero(id,kind,gun,path):
	var hp = Kit.HP[kind]
	heroes[id] = {"kind":kind,"gun":gun,"hp":hp,"maxhp":hp,"pos":Vector3(0,0.2,10),"loot":[],"skills":[path],"points":max(0,wave-1),"cool":0.0,"hit":0.0,"deploy":0.0,"hits":0}

@rpc("any_peer","reliable")
func register(kind:int,gun:int,path:int):
	var id = multiplayer.get_remote_sender_id()
	if ended and multiplayer.is_server():
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	if not multiplayer.is_server() or heroes.has(id) or heroes.size()>=6:
		return
	if kind<0 or kind>=Kit.HEROES.size() or gun<0 or gun>=Kit.WEAPONS.size() or path<0 or path>=SKILLS.size():
		return
	add_hero(id,kind,gun,path)
	heroes[id].pos.x = [0,-2,2,-4,4,0][heroes.size()-1]
	if heroes.size()==6:
		heroes[id].pos.z = 13
	begin.rpc_id(id,map_choice.selected,heroes[id].pos)
	if test=="host" and heroes.size()==6:
		next_wave()

@rpc("authority","reliable")
func begin(index,spawn_point):
	preview.queue_free()
	arena = Arena.new()
	add_child(arena)
	arena.build(index)
	player = Runner.new()
	add_child(player)
	player.setup(arena,weapon.selected,hero.selected)
	player.position = spawn_point
	get_viewport().scaling_3d_scale = 0.7 if low.button_pressed else 1.0
	hud.show()
	playing = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	print("Arena ",index," peer ",multiplayer.get_unique_id())

func toggle():
	if ended:
		return
	menu_open = not menu_open
	panel.visible = menu_open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu_open else Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event):
	if not playing or ended:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ENTER and multiplayer.is_server() and wave==0 and heroes.size()>=2:
			next_wave()
		elif event.keycode in [KEY_ESCAPE,KEY_TAB]:
			toggle()
		elif not menu_open and event.keycode==KEY_SPACE:
			jumping = true
		elif not menu_open and event.keycode==KEY_Q:
			if multiplayer.is_server():
				deploy()
			else:
				deploy.rpc_id(1)
		elif not menu_open and event.keycode==KEY_E:
			player.attach(arena.ropes)
	if event is InputEventMouseMotion and not menu_open:
		player.rotate_y(-event.relative.x*0.0026)
		player.eye.rotation.x = clamp(player.eye.rotation.x-event.relative.y*0.0026,-1.5,1.5)

func learn(index):
	if multiplayer.is_server():
		buy(index)
	else:
		buy.rpc_id(1,index)

@rpc("any_peer","reliable")
func buy(index:int):
	if not multiplayer.is_server() or index<0 or index>=SKILLS.size():
		return
	var h = heroes.get(max(1,multiplayer.get_remote_sender_id()))
	if not h or h.points<=0 or index in h.skills:
		return
	h.points -= 1
	h.skills.append(index)

func next_wave():
	wave += 1
	remaining = (6+wave*2)+4*(heroes.size()-1)
	if wave in [3,5]:
		boss_pending = true
	spawn_timer = 1.0
	if wave>1:
		bonus = randi_range(1,3)
		for h in heroes.values():
			h.loot.append(bonus)
			if bonus==3:
				h.maxhp += 15
			h.points += 1
			h.hp = min(h.maxhp,h.hp+35)
		spawn_timer = 6.0

@rpc("any_peer","call_remote","unreliable_ordered",1)
func pose(pos:Vector3):
	var id = multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and heroes.has(id) and pos.is_finite() and pos.length()<55 and heroes[id].hp>0:
		heroes[id].pos = pos

@rpc("any_peer","call_remote","unreliable",2)
func shoot(aim:Vector3):
	if not multiplayer.is_server() or ended or not aim.is_finite() or aim.is_zero_approx():
		return
	var id = max(1,multiplayer.get_remote_sender_id())
	var h = heroes.get(id)
	if not h or h.hp<=0 or h.cool>0:
		return
	h.cool = Kit.DELAY[h.gun]
	var origin = h.pos+Vector3.UP*1.55
	var targets = []
	aim = aim.normalized()
	for key in foes:
		var enemy = foes[key]
		var offset = enemy.pos-origin
		var distance = offset.length()
		var radius = 1.65 if enemy.kind>=6 else 0.68
		if distance>Kit.REACH[h.gun] or (distance>0.8 and offset.dot(aim)<=0):
			continue
		if offset.cross(aim).length()>radius+distance*Kit.SPREAD[h.gun]:
			continue
		if visible_from(origin,enemy.pos):
			targets.append([distance,key])
	targets.sort_custom(func(a,b): return a[0]<b[0])
	if targets.is_empty():
		return
	h.hits += 1
	var power = Kit.damage(h)
	if 2 in h.skills and 4 in h.skills and h.hp>4:
		h.hp -= 4
	if h.gun==6:
		h.hp = min(h.maxhp,h.hp+5)
	var first = foes[targets[0][1]].pos
	for i in min(Kit.LIMIT[h.gun],targets.size()):
		hurt(targets[i][1],power,id)
	if h.gun==5 or (h.gun in [3,4] and 2 in h.skills and 3 in h.skills):
		for key in foes.keys():
			if foes[key].pos.distance_to(first)<5 and visible_from(first,foes[key].pos):
				hurt(key,24,id)

func visible_from(origin,target):
	var ray = PhysicsRayQueryParameters3D.create(origin,target,1,[player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func spawn(kind,pos):
	serial += 1
	var hp = Kit.HEALTH[kind]*(1.0+(heroes.size()-1)*(0.65 if kind>=6 else 0.12))
	foes[serial] = {"kind":kind,"pos":pos,"hp":hp,"timer":3.0}

func hurt(key,power,id):
	if not foes.has(key):
		return
	var enemy = foes[key]
	enemy.hp -= power
	if enemy.hp>0:
		return
	foes.erase(key)
	var h = heroes[id]
	if h.kind==4:
		h.hp = min(h.maxhp,h.hp+4)
	if 4 in h.skills:
		make_device(id,1,enemy.pos)
	if enemy.kind==4 and foes.size()<46:
		for side in [-1,1]:
			spawn(1,enemy.pos+Vector3.RIGHT*side)

func make_device(id,kind,pos):
	for key in constructs.keys():
		var old = constructs[key]
		if old.owner==id and old.kind==kind:
			constructs.erase(key)
	construct_id += 1
	constructs[construct_id] = {"kind":kind,"pos":pos,"owner":id,"time":10.0 if kind==0 else 6.0,"delay":0.0}

@rpc("any_peer","reliable")
func deploy():
	var id = max(1,multiplayer.get_remote_sender_id())
	var h = heroes.get(id)
	if not multiplayer.is_server() or not h or ended or h.hp<=0 or h.deploy>0 or 0 not in h.skills:
		return
	make_device(id,0,h.pos+Vector3.UP*0.8)
	h.deploy = 12.0

func update_devices(dt):
	for key in constructs.keys():
		if not constructs.has(key):
			continue
		var d = constructs[key]
		var h = heroes.get(d.owner)
		d.time -= dt
		if not h or h.hp<=0 or d.time<=0:
			constructs.erase(key)
			continue
		if d.kind==1:
			d.pos = h.pos+Vector3(1,1.8,0)
		d.delay -= dt
		if d.delay>0:
			continue
		d.delay = 0.38 if d.kind==0 else 0.65
		var closest = 18.0
		var target = -1
		for enemy in foes:
			var dist = foes[enemy].pos.distance_to(d.pos)
			if dist<closest and visible_from(d.pos,foes[enemy].pos):
				closest = dist
				target = enemy
		if target!=-1:
			var power = 18.0
			if d.kind==0 and h.kind==3:
				power *= 1.5
			if 0 in h.skills and 4 in h.skills:
				power *= 1.5
			hurt(target,power,d.owner)

func simulate(dt):
	var alive = []
	for h in heroes.values():
		h.cool -= dt
		h.hit -= dt
		h.deploy -= dt
		if h.hp>0:
			alive.append(h)
	if not alive:
		finish(false)
		return
	spawn_timer -= dt
	if remaining>0 and spawn_timer<=0 and foes.size()<46:
		if boss_pending:
			spawn(6 if wave==3 else 7,Vector3(0,4,-15))
			boss_pending = false
		var angle = (serial+1)*2.4
		spawn(Kit.WAVES[wave-1].pick_random(),Vector3(sin(angle)*18,3+serial%4,cos(angle)*18))
		remaining -= 1
		spawn_timer = 0.75/sqrt(heroes.size())
	update_devices(dt)
	for key in foes.keys():
		var enemy = foes[key]
		var victim = alive[0]
		for h in alive:
			if enemy.pos.distance_squared_to(h.pos)<enemy.pos.distance_squared_to(victim.pos):
				victim = h
		var goal = victim.pos+Vector3.UP*1.25
		var dist = enemy.pos.distance_to(goal)
		enemy.timer -= dt
		var kind = enemy.kind
		var speed = Kit.PACE[kind]
		if kind==6 and enemy.timer<=0 and foes.size()<46:
			enemy.timer = 5
			spawn(1,enemy.pos+Vector3.RIGHT)
			spawn(1,enemy.pos-Vector3.RIGHT)
		if kind==7:
			if enemy.timer<=0:
				enemy.timer = 4
				enemy.rush = goal
			if enemy.timer>3.4:
				speed = 19
				goal = enemy.rush
		if kind==5 and dist<9 and visible_from(enemy.pos,goal):
			speed = 0
			if enemy.timer<=0:
				enemy.timer = 2.5
				strike(victim,kind)
		if dist>1.0 or kind==7 and speed>10:
			enemy.pos = enemy.pos.move_toward(goal,dt*speed)
		if dist<1.15:
			if kind==3 and victim.hit<=0:
				enemy.hp = min(90,enemy.hp+8)
			strike(victim,kind)
	if remaining==0 and foes.is_empty():
		if wave==5:
			finish(true)
		else:
			next_wave()

func strike(h,kind):
	if h.hit<=0:
		h.hp = max(0,h.hp-roundi(Kit.HIT[kind]*(0.8 if 3 in h.skills else 1.0)))
		h.hit = 0.65

func finish(won):
	if network:
		result_screen.rpc(won)
	else:
		result_screen(won)

@rpc("authority","call_local","reliable")
func result_screen(won):
	ended = true
	panel.show()
	for btn in skill_buttons:
		btn.disabled = true
	panel.get_child(0).get_child(0).text = "ПОБЕДА" if won else "ЗАБЕГ ОКОНЧЕН"
	panel.get_child(0).get_child(1).text = "Волн в забеге   /   5"
	panel.get_child(0).get_child(-2).hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

@rpc("authority","call_remote","unreliable_ordered",3)
func snapshot(bytes:PackedByteArray,round_number:int,left:int):
	var frame = State.decode(bytes)
	heroes = frame[0]
	foes = frame[1]
	constructs = frame[2]
	wave = round_number
	remaining = left

func sync_models(data,models,category,dt):
	for key in models.keys():
		if not data.has(key):
			models[key].queue_free()
			models.erase(key)
	for key in data:
		if category==1 and key==multiplayer.get_unique_id():
			continue
		var item = data[key]
		if not models.has(key):
			var body = Node3D.new()
			add_child(body)
			models[key] = body
			body.position = item.pos
			Models.populate(arena,body,category,item.kind)
		var model = models[key]
		model.position = model.position.lerp(item.pos,min(1.0,dt*22))
		if category==1:
			model.visible = item.hp>0
		elif category==0:
			model.rotation.y = atan2(player.position.x-model.position.x,player.position.z-model.position.z)
		else:
			model.rotate_y(dt*2)

func _physics_process(dt):
	if not playing or ended:
		return
	var id = multiplayer.get_unique_id()
	var h = heroes.get(id)
	tick -= dt
	local_fire -= dt
	if h and h.hits!=last_hits:
		last_hits = h.hits
		hud_flash = 0.12
	hud_flash -= dt
	cross.text = "×" if hud_flash>0 else "+"
	if h and h.hp>0:
		player.step(dt,Kit.SPEED[h.kind]*(1.0+0.1*h.loot.count(2)),jumping)
		jumping = false
		if multiplayer.is_server():
			h.pos = player.position
		elif tick<=0:
			pose.rpc_id(1,player.position)
		if not menu_open and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and local_fire<=0:
			var aim = -player.eye.global_basis.z
			if multiplayer.is_server():
				shoot(aim)
			else:
				shoot.rpc_id(1,aim)
			local_fire = Kit.DELAY[h.gun]
			player.recoil = 0.09
	if multiplayer.is_server():
		if wave:
			simulate(dt)
		if network and tick<=0 and not ended:
			snapshot.rpc(State.encode(heroes,foes,constructs),wave,remaining)
	if tick<=0:
		tick = 0.05
		if h and not wave:
			readout.text = "Команда %d / 6    •    %s" % [heroes.size(),"Enter • начать от 2 игроков" if id==1 else "Ожидание ведущего"]
		if h and wave:
			readout.text = "HP %d / %d     •     Волна %d / 5     •     Осталось %d     •     Очки %d [Tab]\n%s" % [h.hp,h.maxhp,wave,remaining+foes.size(),h.points,player.status if h.hp else "Возвращение на следующей волне"]
			if h.loot:
				readout.text += "\nПоследняя находка   /   "+REWARDS[h.loot.back()]
			readout.text += "\n%d/6    %s    %s" % [heroes.size(),Kit.WEAPONS[h.gun],Kit.title(h.skills)]
			if 0 in h.skills:
				readout.text += "\nQ • Турель    %d с" % ceili(max(0,h.deploy))
			for enemy in foes.values():
				if enemy.kind>=6:
					readout.text += "\n%s    %d HP" % [Kit.ENEMIES[enemy.kind],ceili(enemy.hp)]
			for i in SKILLS.size():
				skill_buttons[i].disabled = ended or h.points<=0 or i in h.skills
				skill_buttons[i].text = ("✓  " if i in h.skills else "")+SKILLS[i]
	sync_models(foes,visuals,0,dt)
	sync_models(heroes,avatars,1,dt)
	sync_models(constructs,machines,2,dt)
	if test and wave and h and OS.is_debug_build():
		run_checks(id,h)

func run_checks(id,h):
	if test=="smoke":
		for index in [1,2]:
			var sample = Arena.new()
			add_child(sample)
			sample.build(index)
			assert(sample.ropes.size()>=3)
			sample.free()
		player.position = Vector3(6.11,2,2)
		player.step(0.016,7,false,Vector2(0.7,-0.7))
		player.step(0.016,7,false,Vector2.UP)
		assert(player.wall_time>0)
		player.step(0.016,7,true,Vector2.UP)
		assert(player.velocity.x<0 and player.velocity.y>0)
		player.push_off = Vector3.ZERO
		player.position = Vector3(4,3.98,-5)
		player.attach(arena.ropes)
		assert(not player.rope.is_empty())
		player.step(0.016,7,true)
		assert(player.rope.is_empty() and player.velocity.y>0)
		player.position = Vector3(0,0.2,10)
		h.pos = player.position
		var team = {}
		var mob = {}
		var devices = {}
		for i in 6:
			team[i] = h.duplicate(true)
			team[i].skills = [0,1,2,3,4]
			team[i].loot = [1,2,3,1]
		for i in 48:
			mob[i] = {"pos":Vector3(-21.75,22,12),"hp":5100,"kind":i%8}
		for i in 12:
			devices[i] = mob[i]
		var frame = State.encode(team,mob,devices)
		var groups = State.decode(frame)
		assert(frame.size()<1200 and groups[1][47].pos==mob[47].pos and groups[0][5].loot==team[5].loot and groups[2].size()==12)
		print("Max snapshot bytes ",frame.size())
		for kind in 5:
			var model = Node3D.new()
			add_child(model)
			Models.populate(arena,model,1,kind)
			model.free()
		for gun in Kit.WEAPONS.size():
			h.gun = gun
			h.cool = 0
			spawn(0,h.pos+Vector3(0,1.55,-3))
			shoot(Vector3.FORWARD)
			assert(foes.get(serial,{"hp":0}).hp<52)
			foes.clear()
		deploy()
		assert(constructs.size()==1)
		spawn(0,h.pos+Vector3(0,1.55,-3))
		update_devices(0.1)
		assert(foes[serial].hp==34)
		foes.clear()
		remaining = 0
		simulate(0.016)
		assert(wave==2 and h.points==1)
		buy(0)
		assert(h.points==1)
		buy(4)
		assert(h.points==0 and h.loot.size()==1)
		spawn(4,h.pos)
		hurt(serial,200,1)
		assert(constructs.size()==2 and foes.size()==2)
		h.points = 2
		buy(2)
		buy(3)
		assert(Kit.title(h.skills).split(" • ").size()==3)
		foes.clear()
		spawn(2,h.pos+Vector3(0,1.55,-2))
		spawn(2,h.pos+Vector3(2,1.55,-2))
		h.gun = 3
		h.cool = 0
		h.loot.clear()
		var hp_before = h.hp
		shoot(Vector3.FORWARD)
		assert(h.hp==hp_before-4 and foes[serial].hp<155)
		for key in constructs:
			constructs[key].delay = 0
		var before = foes[serial-1].hp
		update_devices(0.1)
		assert(not foes.has(serial-1) or foes[serial-1].hp<=before-27)
		foes.clear()
		constructs.clear()
		next_wave()
		spawn_timer = 0
		simulate(0.01)
		assert(foes[serial-1].kind==6)
		remaining = 0
		simulate(3.1)
		assert(foes.size()==4)
		foes.clear()
		wave = 4
		next_wave()
		spawn_timer = 0
		simulate(0.01)
		assert(foes[serial-1].kind==7)
		remaining = 0
		simulate(3.1)
		assert(foes[serial-1].has("rush"))
		remaining = 0
		foes.clear()
		simulate(0.016)
		assert(ended)
		print("PASS smoke")
		get_tree().quit()
	elif heroes.size()==6 and avatars.size()==5 and foes.size()>0:
		if test=="client":
			assert(id!=1 and h.kind==test_slot%5 and arena.ropes.size()==4)
			player.position.x = test_slot
			if test_slot==5 and not deployed_in_test:
				deployed_in_test = true
				deploy.rpc_id(1)
		elif test=="host" and not roster_ready:
			var slots = {}
			for member in heroes.values():
				if member.pos.x>=0:
					slots[roundi(member.pos.x)] = true
			if slots.size()==6 and constructs.size()==1:
				roster_ready = true
				await get_tree().create_timer(0.35).timeout
				test_done.rpc()
				print("PASS host")
				await get_tree().create_timer(0.6).timeout
				get_tree().quit()

@rpc("authority","reliable")
func test_done():
	if OS.is_debug_build() and test=="client":
		assert(heroes.size()==6 and foes.size()>0 and avatars.size()==5 and machines.size()==1)
		print("PASS client ",test_slot)
		test = ""
		get_tree().quit()
