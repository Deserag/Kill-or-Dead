extends Node3D

const Arena = preload("res://arena.gd")
const Runner = preload("res://runner.gd")
const PORT = 27840
const HEROES = ["Моховик   /   +50 здоровья", "Стриж   /   +30% скорости", "Искра   /   +35% урона"]
const GUNS = ["Импульсная винтовка", "Двустволка"]
const SKILLS = ["Закалка   +30 HP", "Порыв   +20% скорости", "Панцирь   −40% урона", "Разгон   +40% урона"]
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
var wave = 0
var remaining = 0
var spawn_timer = 0.0
var tick = 0.0
var serial = 0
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
	bg.color = Color("101c29")
	var center = CenterContainer.new()
	bg.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box = VBoxContainer.new()
	center.add_child(box)
	box.custom_minimum_size.x = 480
	box.add_theme_constant_override("separation",8)
	label(box,"KILL / OR DEAD",46,Arena.GOLD)
	label(box,"01    АРЕНА                 02    СУЩЕСТВО                 03    ОРУЖИЕ",14,Color("79dfd4"))
	map_choice = options(box,Arena.NAMES)
	hero = options(box,HEROES)
	weapon = options(box,GUNS)
	low = CheckBox.new()
	low.text = "Экономный режим   /   70% разрешения 3D"
	low.button_pressed = true
	box.add_child(low)
	button(box,"Одиночный забег",start.bind(0))
	button(box,"Создать игру для двоих",start.bind(1))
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
	var cross = label(hud,"+",26)
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel = PanelContainer.new()
	hud.add_child(panel)
	var skills = VBoxContainer.new()
	panel.add_child(skills)
	label(skills,"  ЭВОЛЮЦИЯ    /    TAB",23,Arena.GOLD)
	label(skills,"  Одно очко за волну. Бой продолжается.  ",16)
	for i in 4:
		if i==2:
			label(skills,"  Второй уровень соответствующей ветки",15)
		skill_buttons.append(button(skills,SKILLS[i],learn.bind(i)))
	button(skills,"Закрыть",toggle)
	button(skills,"В главное меню",reset)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.hide()
	multiplayer.connected_to_server.connect(func(): register.rpc_id(1,hero.selected,weapon.selected))
	multiplayer.connection_failed.connect(failed)
	multiplayer.server_disconnected.connect(reset)
	multiplayer.peer_disconnected.connect(func(id): heroes.erase(id))
	hud.visibility_changed.connect(func(): bg.visible = not hud.visible)
	var args = OS.get_cmdline_user_args()
	if args:
		test = args[0]
		if test=="host":
			map_choice.select(1)
			start(1)
		elif test=="client":
			address.text = "127.0.0.1"
			hero.select(2)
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
		network = ENetMultiplayerPeer.new()
		var result
		if mode==1:
			result = network.create_server(PORT,1)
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
	add_hero(1,hero.selected,weapon.selected)
	begin(map_choice.selected)
	if mode==0:
		next_wave()
	else:
		readout.text = "Ждём второго игрока   •   UDP 27840"

func add_hero(id,kind,gun):
	var hp = 150 if kind==0 else 100
	heroes[id] = {"kind":kind,"gun":gun,"hp":hp,"maxhp":hp,"pos":Vector3(0 if id==1 else 2,0.2,10),"loot":[], "skills":[],"points":max(0,wave-1),"cool":0.0,"hit":0.0}

@rpc("any_peer","reliable")
func register(kind:int,gun:int):
	var id = multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or heroes.has(id) or kind<0 or kind>=3 or gun<0 or gun>=2:
		return
	add_hero(id,kind,gun)
	begin.rpc_id(id,map_choice.selected)
	if wave==0:
		next_wave()

@rpc("authority","reliable")
func begin(index):
	arena = Arena.new()
	add_child(arena)
	arena.build(index)
	player = Runner.new()
	add_child(player)
	player.setup(arena,weapon.selected)
	player.position = Vector3(0 if multiplayer.is_server() else 2,0.2,10)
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
		if event.keycode in [KEY_ESCAPE,KEY_TAB]:
			toggle()
		elif not menu_open and event.keycode==KEY_SPACE:
			jumping = true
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
	if not multiplayer.is_server() or index<0 or index>=4:
		return
	var h = heroes.get(max(1,multiplayer.get_remote_sender_id()))
	if not h or h.points<=0 or index in h.skills or (index>=2 and not index-2 in h.skills):
		return
	h.points -= 1
	h.skills.append(index)
	if index==0:
		h.maxhp += 30
		h.hp += 30

func next_wave():
	wave += 1
	remaining = (4+wave*2)*heroes.size()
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
	if not multiplayer.is_server() or ended or not aim.is_finite():
		return
	var id = max(1,multiplayer.get_remote_sender_id())
	var h = heroes.get(id)
	if not h or h.hp<=0 or h.cool>0:
		return
	h.cool = 0.55 if h.gun else 0.13
	var origin = h.pos+Vector3.UP*1.55
	var closest = 60.0
	var target = -1
	for key in foes:
		var offset = foes[key].pos-origin
		var distance = offset.length()
		if offset.dot(aim.normalized())<=0 or offset.cross(aim.normalized()).length()>0.74+distance*(0.14 if h.gun else 0.012):
			continue
		if h.gun and distance>15:
			continue
		var query = PhysicsRayQueryParameters3D.create(origin,foes[key].pos,1,[player.get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			continue
		if distance<closest:
			target = key
			closest = distance
	if target!=-1:
		var damage = (76 if h.gun else 21)*(1.35 if h.kind==2 else 1.0)*(1.4 if 3 in h.skills else 1.0)
		foes[target].hp -= damage*(1.0+0.12*h.loot.count(1))
		if foes[target].hp<=0:
			foes.erase(target)

func simulate(dt):
	var alive = []
	for h in heroes.values():
		h.cool -= dt
		h.hit -= dt
		if h.hp>0:
			alive.append(h)
	if not alive:
		finish(false)
		return
	spawn_timer -= dt
	if remaining>0 and spawn_timer<=0:
		serial += 1
		var point = Vector3(sin(serial*2.4)*18,3+serial%4,cos(serial*2.4)*18)
		foes[serial] = {"pos":point,"hp":35+wave*7}
		remaining -= 1
		spawn_timer = 0.8
	for enemy in foes.values():
		var victim = alive[0]
		for h in alive:
			if enemy.pos.distance_squared_to(h.pos)<enemy.pos.distance_squared_to(victim.pos):
				victim = h
		var goal = victim.pos+Vector3.UP*1.25
		enemy.pos = enemy.pos.move_toward(goal,dt*(2.2+wave*0.35))
		if enemy.pos.distance_to(goal)<1.15 and victim.hit<=0:
			victim.hp = max(0,victim.hp-(6 if 2 in victim.skills else 10))
			victim.hit = 0.65
	if remaining==0 and foes.is_empty():
		if wave==5:
			finish(true)
		else:
			next_wave()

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
func snapshot(team,swarm,round_number,left):
	heroes = team
	foes = swarm
	wave = round_number
	remaining = left

func sync_models(data,models,is_enemy,dt):
	for key in models.keys():
		if not data.has(key):
			models[key].queue_free()
			models.erase(key)
	for key in data:
		if not is_enemy and key==multiplayer.get_unique_id():
			continue
		if not models.has(key):
			var body = Node3D.new()
			add_child(body)
			models[key] = body
			body.position = data[key].pos
			if is_enemy:
				arena.brick(body,Vector3.ZERO,Vector3.ONE*0.98,Color("ac2944")).rotation.z = PI/4
				arena.brick(body,Vector3.ZERO,Vector3(1.45,0.23,1.15),Arena.GOLD)
			else:
				var tint = [Color("89cc54"),Color("33cedd"),Arena.GOLD][data[key].kind]
				arena.brick(body,Vector3.UP*0.85,Vector3(0.85,1.4,0.8),tint)
				for side in [-1,1]:
					arena.brick(body,Vector3(side*0.27,1.6,0),Vector3(0.2,0.45,0.25),tint)
		models[key].position = models[key].position.lerp(data[key].pos,min(1.0,dt*22))
		if not is_enemy:
			models[key].visible = data[key].hp>0

func _physics_process(dt):
	if not playing or ended:
		return
	var id = multiplayer.get_unique_id()
	var h = heroes.get(id)
	tick -= dt
	if h and h.hp>0:
		player.step(dt,(9.1 if h.kind==1 else 7.0)*(1.2 if 1 in h.skills else 1.0)*(1.0+0.1*h.loot.count(2)),jumping)
		jumping = false
		if multiplayer.is_server():
			h.pos = player.position
		elif tick<=0:
			pose.rpc_id(1,player.position)
		if not menu_open and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and player.recoil<=0:
			var aim = -player.eye.global_basis.z
			if multiplayer.is_server():
				shoot(aim)
			else:
				shoot.rpc_id(1,aim)
			player.recoil = 0.09
	if multiplayer.is_server() and wave:
		simulate(dt)
		if network and tick<=0:
			snapshot.rpc(heroes,foes,wave,remaining)
	if tick<=0:
		tick = 0.05
		if h and wave:
			readout.text = "HP %d / %d     •     Волна %d / 5     •     Осталось %d     •     Очки %d [Tab]\n%s" % [h.hp,h.maxhp,wave,remaining+foes.size(),h.points,player.status if h.hp else "Возвращение на следующей волне"]
			if h.loot:
				readout.text += "\nПоследняя находка   /   "+REWARDS[h.loot.back()]
			for teammate in heroes:
				if teammate!=id:
					readout.text += "\nНапарник   /   %d HP" % heroes[teammate].hp
			for i in 4:
				skill_buttons[i].disabled = ended or h.points<=0 or i in h.skills or (i>=2 and not i-2 in h.skills)
				skill_buttons[i].text = ("✓  " if i in h.skills else "")+SKILLS[i]
	sync_models(foes,visuals,true,dt)
	sync_models(heroes,avatars,false,dt)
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
		foes[99] = {"pos":h.pos+Vector3(0,1.55,-4),"hp":20}
		shoot(Vector3.FORWARD)
		assert(foes.is_empty())
		remaining = 0
		simulate(0.016)
		assert(wave==2 and h.points==1)
		buy(2)
		assert(h.skills.is_empty())
		buy(0)
		assert(h.maxhp==180+15*h.loot.count(3) and h.points==0 and h.loot.size()==1)
		wave = 5
		remaining = 0
		simulate(0.016)
		assert(ended)
		print("PASS smoke")
		get_tree().quit()
	elif heroes.size()==2 and avatars.size()==1 and foes.size()>0:
		if test=="client":
			assert(id!=1 and h.kind==2 and arena.ropes.size()==4)
			if player.position.x<2.5:
				player.position.x = 3
			if h.pos.x>2.5:
				print("PASS client")
				test = ""
				get_tree().quit()
		elif test=="host":
			for other in heroes:
				if other!=1 and heroes[other].pos.x>2.5:
					print("PASS host")
					test = ""
					await get_tree().create_timer(0.5).timeout
					get_tree().quit()
