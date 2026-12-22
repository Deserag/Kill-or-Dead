extends Node3D

const Enemy = preload("res://enemy_catalog.gd")
const Arena = preload("res://arena.gd")
const Runner = preload("res://runner.gd")
const PORT = 27840
const State = preload("res://state.gd")
const Kit = preload("res://arsenal.gd")
const Models = preload("res://models.gd")
const SKILLS = Kit.PATHS
var eco = preload("res://economy.gd").new()
var store_ui = preload("res://exchange.gd").new()
var phase = "lobby"
var phase_time = 0.0
var drops = {}
var coins = {}
var drop_id = 0
var my_data = {}
var private_tick = 0.0
var display_gun = ""
var preview
var path_choice
var constructs = {}
var machines = {}
var construct_id = 0
var deployed_shop = false
var built_test = false
var roster_ready = false
var test_slot = 0
var deployed_in_test = false
var cross
var last_hits = 0
var bolt_material = StandardMaterial3D.new()
var bolts = {}
var bolt_id = 0
var damage_note
var note_time = 0.0
var damage_edge = ColorRect.new()
var previous_hp = -1
var previous_shield = -1
var hud_flash = 0.0
var arena
var player
var panel
var hud
var readout
var timer_label
var ammo_label
var health
var details
var pages = {}
var paths_panel
var solo_start
var solo_back

func surface(color,padding=10):
	var style = StyleBoxFlat.new()
	style.bg_color = Color(color)
	style.set_corner_radius_all(7)
	style.set_content_margin_all(padding)
	return style

func page(row,key):
	var box = VBoxContainer.new()
	row.add_child(box)
	box.custom_minimum_size.x = 448
	box.add_theme_constant_override("separation",10)
	pages[key] = box
	return box

func navigate(key):
	for name in pages:
		pages[name].visible = name==key
	if key=="home":
		pages.home.get_child(1).grab_focus()

func primary(btn):
	btn.add_theme_stylebox_override("normal",surface("ffc65c"))
	btn.add_theme_stylebox_override("hover",surface("ffe09c"))
	for state in ["font_color","font_hover_color","font_focus_color"]:
		btn.add_theme_color_override(state,Color("171422"))
	btn.custom_minimum_size.y = 52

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
var boss_pending = false
var mini_spawned = 0
var swarm_frame = 0
var incoming_frame = -1
var incoming_swarm = {}
var incoming_parts = 0
var pickup_frame = -1
var pickup_parts = 0
var incoming_pickups = {}
var wave = 0
const DURATIONS = [45,50,55,60,60]
const DIFFICULTIES = ["I · Разминка","II · Натиск","III","IV","V","VI"]
const HP_SCALE = [0.85,1.15,1.50]
const CROWD_SCALE = [0.70,1.0,1.25]
var difficulty_choice
var difficulty = 1
const MAX_FOES = 56
var reinforcements_enabled = true
var spawn_index = 0
var tracer
var tracer_time = 0.0
var sparks = []
var spark_slot = 0
var benchmark
var fps_label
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
	btn.add_theme_stylebox_override("normal",surface("302b40",7))
	btn.add_theme_stylebox_override("hover",surface("48405a",7))
	btn.add_theme_stylebox_override("pressed",surface("574661",7))
	btn.add_theme_stylebox_override("disabled",surface("211e30",7))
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

var sound = preload("res://sound.gd").new()
const Checkpoint = preload("res://checkpoint.gd")
var regular_game = OS.get_cmdline_user_args().is_empty()
var prefs = ConfigFile.new()
var audio_gate = {}

func preference(key,value):
	prefs.set_value("options",key,value)
	if OS.get_cmdline_user_args().is_empty():
		prefs.save("user://settings.cfg")

func _ready():
	add_child(sound)
	prefs.load("user://settings.cfg")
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
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",54)
	preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var home = page(row,"home")
	label(home,"KILL / OR DEAD",50,Arena.GOLD)
	var box = page(row,"solo")
	label(box,"Снаряжение",32,Arena.GOLD)
	label(box,"Арена",15)
	map_choice = options(box,Arena.NAMES)
	if regular_game:
		map_choice.select(1)
	label(box,"Сложность",15)
	difficulty_choice = options(box,DIFFICULTIES)
	difficulty_choice.select(1)
	for index in range(2,6):
		difficulty_choice.set_item_disabled(index,index>int(prefs.get_value("options","unlocked",1)))
	label(box,"Гладиатор",15)
	hero = options(box,Kit.HEROES)
	hero.item_selected.connect(preview.select)
	hero.item_selected.connect(func(i): sound.cue("voice%d"%i))
	label(box,"Оружие и путь",15)
	weapon = options(box,Kit.WEAPONS+["Крюк-кошка"])
	path_choice = options(box,SKILLS)
	var saved = Checkpoint.read_run() if regular_game else {}
	if saved:
		primary(button(home,"Продолжить   ·   Волна %d"%saved.wave,resume_run.bind(saved)))
	var play = button(home,"Играть",navigate.bind("solo"))
	if not saved:
		primary(play)
	button(home,"Сетевая игра",navigate.bind("net"))
	button(home,"Настройки",navigate.bind("options"))
	button(home,"Выход",end_check)
	solo_start = button(box,"Новый забег (заменит сохранение)" if saved else "Одиночный забег",start.bind(0))
	primary(solo_start)
	solo_back = button(box,"Назад",func():
		navigate("home" if solo_start.visible else "net")
		solo_start.show())
	var net = page(row,"net")
	label(net,"Сетевая игра",32,Arena.GOLD)
	button(net,"Снаряжение и карта",func():
		solo_start.hide()
		navigate("solo"))
	primary(button(net,"Создать игру до 6 игроков",start.bind(1)))
	address = LineEdit.new()
	address.placeholder_text = "IP ведущего     •     UDP 27840"
	net.add_child(address)
	button(net,"Присоединиться",start.bind(2))
	info = label(net,"Карту выбирает ведущий",16)
	button(net,"Назад",navigate.bind("home"))
	box = page(row,"options")
	label(box,"Настройки",32,Arena.GOLD)
	low = CheckBox.new()
	low.text = "Экономный режим   /   70% разрешения 3D"
	low.button_pressed = prefs.get_value("options","low",false)
	low.toggled.connect(func(on): preference("low",on))
	box.add_child(low)
	var mixer = HBoxContainer.new()
	box.add_child(mixer)
	label(mixer,"Звук",16)
	var volume = HSlider.new()
	volume.custom_minimum_size.x = 280
	volume.value = prefs.get_value("options","volume",70)
	mixer.add_child(volume)
	var percent = label(mixer,"%d%%"%volume.value,16)
	sound.gain(volume.value)
	volume.value_changed.connect(func(value):
		sound.gain(value)
		percent.text = "%d%%"%value
		preference("volume",value)
		sound.cue("chip",null,-14,140))
	label(box,"ЛКМ   Огонь           R   Перезарядка
Shift   Рывок          E   Канат
Q   Турель              ПКМ   Крюк
F   Постройка        G   Мост",17)
	button(box,"Назад",navigate.bind("home"))
	navigate("home")
	hud = Control.new()
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.hide()
	hud.add_child(damage_edge)
	damage_edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	damage_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tint = ShaderMaterial.new()
	tint.shader = preload("res://damage_edge.gdshader")
	damage_edge.material = tint
	damage_edge.modulate.a = 0
	damage_note = label(hud,"",16,Color("ffccad"))
	damage_note.position = Vector2(24,62)
	fps_label = label(hud,"",16)
	fps_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	fps_label.offset_top = -42
	fps_label.offset_left = 22
	fps_label.hide()
	readout = label(hud,"")
	readout.position = Vector2(24,18)
	health = ProgressBar.new()
	hud.add_child(health)
	health.position = Vector2(25,48)
	health.show_percentage = false
	health.add_theme_stylebox_override("background",surface("161326",0))
	health.add_theme_stylebox_override("fill",surface("62dfbd",0))
	health.size = Vector2(192,8)
	timer_label = label(hud,"",22,Arena.GOLD)
	timer_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	timer_label.offset_left = -250
	timer_label.offset_right = 250
	timer_label.offset_top = 16
	timer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ammo_label = label(hud,"",19)
	ammo_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ammo_label.offset_left = -316
	ammo_label.offset_right = -26
	ammo_label.offset_top = 18
	ammo_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cross = label(hud,"+",26)
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel = PanelContainer.new()
	hud.add_child(panel)
	var skills = VBoxContainer.new()
	panel.add_child(skills)
	panel.add_theme_stylebox_override("panel",surface("151322f9",22))
	skills.custom_minimum_size.x = 410
	label(skills,"Забег",26,Arena.GOLD)
	details = label(skills,"",16)
	paths_panel = VBoxContainer.new()
	skills.add_child(paths_panel)
	for i in SKILLS.size():
		skill_buttons.append(button(paths_panel,SKILLS[i],learn.bind(i)))
	primary(button(skills,"Вернуться",toggle))
	button(skills,"В главное меню",reset)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.hide()
	hud.add_child(store_ui)
	store_ui.setup(self)
	multiplayer.connected_to_server.connect(func(): register.rpc_id(1,hero.selected,weapon.selected,path_choice.selected))
	multiplayer.connection_failed.connect(failed)
	multiplayer.server_disconnected.connect(reset)
	multiplayer.peer_disconnected.connect(remove_hero)
	hud.visibility_changed.connect(func(): bg.visible = not hud.visible)
	var args = OS.get_cmdline_user_args()
	if args and OS.is_debug_build():
		seed(12212026)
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
		elif test=="playthrough":
			if "spiral" in args:
				map_choice.select(1)
			if OS.get_environment("KOD_RESTART_TEST")=="1":
				assert(not playing and not heroes and not foes)
				print("PASS playthrough")
				end_check()
			else:
				preload("res://tests.gd").playthrough.call_deferred(self)
		elif test=="restore":
			preload("res://tests.gd").restore.call_deferred(self)
		elif test=="layout":
			preload("res://tests.gd").layout.call_deferred(self,null)
		elif test=="load":
			preload("res://tests.gd").load_test.call_deferred(self)
		elif test=="benchmark":
			map_choice.select(1)
			low.button_pressed = false
			benchmark = preload("res://benchmark.gd").new()
			start(0)
			benchmark.setup(self)
		elif test=="parkour":
			preload("res://tests.gd").parkour.call_deferred(self)
		elif test=="smoke":
			start(0)

func reset():
	sound.silence()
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
	if joining or playing:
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
	begin(map_choice.selected,heroes[1].pos,difficulty_choice.selected)
	if mode==0:
		start_prep()
	else:
		readout.text = "Ждём игроков  •  1/6   •   UDP 27840"

func remove_hero(id):
	if not multiplayer.is_server():
		return
	heroes.erase(id)
	for key in constructs.keys():
		if constructs[key].owner==id:
			constructs.erase(key)

func add_hero(id,kind,gun,path):
	var hp = Kit.HP[kind]
	heroes[id] = {"kind":kind,"gun":gun,"hp":hp,"maxhp":hp,"pos":Vector3(0,0.2,10),"loot":[],"skills":[path],"points":max(0,wave-1),"cool":0.0,"hit":0.0,"deploy":0.0,"hits":0}

	heroes[id].rescue = 0.0
	eco.init_hero(heroes[id])

@rpc("any_peer","reliable")
func register(kind:int,gun:int,path:int):
	var id = multiplayer.get_remote_sender_id()
	if (ended or phase not in ["lobby","prep","shop"]) and multiplayer.is_server():
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	if not multiplayer.is_server() or heroes.has(id) or heroes.size()>=6:
		return
	if kind<0 or kind>=Kit.HEROES.size() or gun<0 or gun>=eco.START.size() or path<0 or path>=SKILLS.size():
		return
	add_hero(id,kind,gun,path)
	heroes[id].pos.x = [0,-2,2,-4,4,0][heroes.size()-1]
	if heroes.size()==6:
		heroes[id].pos.z = 13
	begin.rpc_id(id,map_choice.selected,heroes[id].pos,difficulty)
	send_profile(id)
	if test=="host" and heroes.size()==6:
		start_prep()
		start_fight()

@rpc("authority","reliable")
func begin(index,spawn_point,level=1):
	difficulty = clampi(level,0,5) if index==1 else clampi(level,0,2)
	preview.queue_free()
	arena = Arena.new()
	add_child(arena)
	arena.build(index)
	if arena.is_spiral and spawn_point.y<0:
		spawn_point = Vector3(0,1,10)
	player = Runner.new()
	add_child(player)
	player.setup(arena,weapon.selected,hero.selected)
	player.position = spawn_point
	tracer = arena.brick(self,Vector3.ZERO,Vector3.ONE,Arena.CYAN)
	tracer.hide()
	get_viewport().scaling_3d_scale = 0.7 if low.button_pressed else 1.0
	hud.show()
	playing = true
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if low.button_pressed else Viewport.MSAA_2X
	sound.cue("voice%d"%hero.selected)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	print("Arena ",index," peer ",multiplayer.get_unique_id())

func toggle():
	if ended:
		return
	menu_open = not menu_open
	panel.visible = menu_open
	draw_hud(personal())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu_open else Input.MOUSE_MODE_CAPTURED

func _input(event):
	if not playing or ended:
		if not playing and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE and not joining:
			if pages.solo.visible:
				solo_back.pressed.emit()
			else:
				navigate("home")
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k = event.physical_keycode if event.physical_keycode else event.keycode
		if k==KEY_F3:
			fps_label.visible = not fps_label.visible
		elif event.keycode==KEY_ENTER and not menu_open:
			request("ready")
			get_viewport().set_input_as_handled()
		elif k==KEY_TAB:
			get_viewport().set_input_as_handled()
		elif k==KEY_B and phase in ["prep","shop"]:
			open_shop(not store_ui.visible)
		elif k==KEY_ESCAPE:
			if store_ui.visible:
				open_shop(false)
			else:
				toggle()
			get_viewport().set_input_as_handled()
		elif not menu_open and not store_ui.visible:
			match k:
				KEY_SPACE: jumping = true
				KEY_Q:
					if multiplayer.is_server():
						deploy()
					else:
						deploy.rpc_id(1)
				KEY_E: player.attach(arena.ropes)
				KEY_R: request("reload")
				KEY_F: request("place")
				KEY_G: request("bridge")
				KEY_SHIFT:
					if player.dash_count>0 and player.dash_max>0:
						player.push_off = -player.basis.z*21
						player.dash_count -= 1
						if personal() and n(personal(),"UN-029"):
							player.float_time = 1
	if menu_open or store_ui.visible:
		return
	if event is InputEventMouseMotion:
		player.rotate_y(-event.relative.x*.0026)
		player.eye.rotation.x = clamp(player.eye.rotation.x-event.relative.y*.0026,-1.5,1.5)
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		if multiplayer.is_server():
			grapple(-player.eye.global_basis.z)
		else:
			grapple.rpc_id(1,-player.eye.global_basis.z)

func learn(index):
	if multiplayer.is_server():
		buy(index)
	else:
		buy.rpc_id(1,index)

@rpc("any_peer","reliable")
func buy(index:int):
	if not multiplayer.is_server() or phase not in ["prep","shop"] or index<0 or index>=SKILLS.size():
		return
	var h = heroes.get(max(1,multiplayer.get_remote_sender_id()))
	if not h or h.points<=0 or index in h.skills:
		return
	h.points -= 1
	h.skills.append(index)

func phase_name():
	return {"lobby":"Сбор","prep":"Подготовка","fight":"Бой","shop":"Лавка","end":"Финал"}[phase]

func open_shop(show_it):
	menu_open = false
	panel.hide()
	store_ui.visible = show_it
	store_ui.signature = ""
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if show_it else Input.MOUSE_MODE_CAPTURED

func request(action,i=0):
	if multiplayer.is_server():
		order(action,i)
	else:
		order.rpc_id(1,action,i)

@rpc("any_peer","reliable")
func order(action:String,i:int):
	if not multiplayer.is_server() or ended:
		return
	var id = max(1,multiplayer.get_remote_sender_id())
	var h = heroes.get(id)
	if not h:
		return
	h.message = ""
	if action=="ready":
		if phase=="lobby" and id==1 and heroes.size()>1:
			start_prep()
		elif phase in ["prep","shop"]:
			h.ready = not h.ready
			h.message = "Готовность подтверждена" if h.ready else "Готовность отменена"
	elif action=="select" and i>=0 and i<min(h.places,h.build.size()):
		h.selected = i
		h.stamp += 1
	elif action=="bridge":
		deploy_bridge(id)
	elif action=="place":
		place(id)
	elif action=="reload" and phase=="fight" and h.hp>0:
		var t = h.triggers[0]
		if t.ammo<t.mag and t.loading<=0:
			if n(h,"MO-019") and h.hp>5:
				var hp_before = h.hp
				h.hp -= 5
				damage_reason(heroes.find_key(h),"Мгновенная перезарядка",hp_before-h.hp)
				t.ammo = t.mag
			else:
				reload_weapon(h,t)
	elif action=="inspect" and i>=0 and i<h.bag.size():
		h.message = eco.item(h.bag[i]).effect
	elif phase=="shop" and not h.ready:
		match action:
			"buy":
				var hp_before = h.hp
				h.message = eco.purchase(h,i)
				damage_reason(id,"Покупка за здоровье",hp_before-h.hp)
			"roll": h.message = eco.roll(h,wave+1)
			"merge": h.message = eco.upgrade(h,i)
			"sell": h.message = eco.sell(h,i)
			"train": eco.train(h,i)
			"path":
				if i>=0 and i<5 and h.points>0 and i not in h.skills:
					h.skills.append(i)
					h.points -= 1
			"equip":
				if i>=0 and i<h.bag.size() and eco.item(h.bag[i]).weapon:
					h.main = h.bag[i]
					eco.rebuild(h)
			"lock":
				if i in h.locks:
					h.locks.erase(i)
				elif i>=0 and i<h.offers.size() and h.offers[i] and h.locks.size()<1+n(h,"EC-005"):
					h.locks.append(i)
			"convert":
				if n(h,"EC-017") and h.dna>=20 and not h.flags.has("convert"):
					h.dna -= 20
					h.fund += 8
					h.flags.convert = true
			"swap":
				if n(h,"EC-020") and not h.flags.has("swap"):
					for k in h.offers.size():
						if h.offers[k] and k not in h.locks:
							h.offers[k] = eco.pools[eco.rank(h.offers[k])].pick_random()
							h.flags.swap = true
							break
			"scrap":
				if n(h,"UN-016") and not h.flags.has("scrap") and i>=0 and i<h.bag.size() and eco.item(h.bag[i]).weapon and h.gear.size()>1:
					eco.erase(h,i)
					h.steel += 2
					h.flags.scrap = true
					eco.rebuild(h)
	send_profile(id)

func send_profile(id):
	if id!=1 and network and id in multiplayer.get_peers():
		var data = heroes[id].duplicate(true)
		for field in ["paid","aim","bars","flags","fire","idle","regen","clock","cash_rate","dna_rate","threat"]:
			data.erase(field)
		profile.rpc_id(id,data,phase,wave)

@rpc("authority","reliable")
func profile(data,stage,num):
	my_data = data
	wave = num
	change_phase(stage)

func change_phase(stage):
	if phase==stage:
		return
	clear_bolts()
	phase = stage
	sound.cue(stage,null,-11)
	jumping = false
	if stage!="end" and playing and not ended:
		open_shop(stage=="shop")
		if stage=="prep":
			store_ui.change(3)
	if stage=="shop":
		store_ui.change(0)
	if multiplayer.is_server():
		for id in heroes:
			send_profile(id)

func snapshot_run():
	return {"difficulty":difficulty,"wave":wave,"map":map_choice.selected,"hero":heroes[1],"devices":constructs,"counter":construct_id}

func resume_run(saved):
	if joining or playing:
		return
	map_choice.select(saved.map)
	hero.select(saved.hero.kind)
	weapon.select(saved.hero.gun)
	heroes[1] = saved.hero
	constructs = saved.devices
	construct_id = saved.counter
	wave = saved.wave-1
	begin(saved.map,saved.hero.pos,saved.get("difficulty",1))
	start_prep()

func start_prep():
	wave += 1
	for id in heroes:
		var h = heroes[id]
		if h.get("fell",false):
			h.fell = false
			h.pos = Vector3(0,1,10)
			if id==1:
				warp()
			else:
				warp.rpc_id(id)
	phase_time = 30 if wave in [1,3,5] else 20
	for h in heroes.values():
		h.ready = false
		h.score = 0.0
		h.kills = 0
		h.damage = 0
		h.love = -50*n(h,"TR-019")
		h.idle = 0
		h.message = ""
		h.flags.clear()
		h.bars = [[],[]]
		h.timers.clear()
		h.deploy = 0
		h.shield = h.maxshield
		h.hook = 0
		h.fire = false
		h.rescue = 0.0
		h.hook = 0.0
		h.clock = 0.0
		h.reward = false
		h.stamp += 1
	for key in constructs.keys():
		var d = constructs[key]
		if not d.has("slot") or not heroes.has(d.owner) or d.slot>=min(heroes[d.owner].places,heroes[d.owner].build.size()) or heroes[d.owner].build[d.slot]!=d.code:
			constructs.erase(key)
		else:
			d.delay = 0
			d.hp = 100
	if regular_game and not network and not Checkpoint.save_run(snapshot_run()):
		heroes[1].message = "Не удалось записать контрольную точку"
	change_phase("prep")

func start_fight():
	for h in heroes.values():
		h.ready = false
		h.fire = false
	phase_time = (Enemy.DURATIONS if arena.is_spiral else DURATIONS)[wave-1]
	reinforcements_enabled = true
	spawn_index = 0
	boss_pending = not arena.is_spiral and wave in [3,5]
	mini_spawned = 0
	spawn_timer = 0
	change_phase("fight")

func wave_count():
	return 10 if arena.is_spiral else 5

func end_wave():
	var left = 0
	for drop in drops.values():
		left += drop.amount
	drops.clear()
	eco.distribute(heroes,left)
	for h in heroes.values():
		h.message = "Вклад %d   /   Убийства %d   /   Урон %d   /   Доля остатка +%d   /   Любовь %d"%[h.score,h.kills,h.damage,h.award,h.love]
		h.fire = false
		if wave==wave_count():
			continue
		h.flags.clear()
		h.fund += min(20,max(0,floori(h.fund*.05)))*n(h,"EC-010")
		h.points += 1
		h.hp = min(h.maxhp,h.hp+35)
		h.bonus_hp -= 10*n(h,"CU-010")
		h.rolls = 0
		h.ready = false
		eco.rebuild(h)
		eco.roll(h,wave+1,true)
	if wave==wave_count():
		for id in heroes:
			send_profile(id)
		finish(true)
	else:
		change_phase("shop")

func update_phase(dt):
	if arena.is_spiral:
		for id in heroes:
			var h = heroes[id]
			if h.pos.y<Arena.KILL_Y and h.hp>0:
				h.pos = Vector3(0,1,10)
				if id==1:
					warp()
				else:
					warp.rpc_id(id)
	if phase=="fight":
		phase_time = maxf(0,phase_time-dt)
		simulate(dt)
		return
	if phase not in ["shop","prep"]:
		return
	var ready_count = 0
	for h in heroes.values():
		if h.ready:
			ready_count += 1
	if phase=="prep":
		phase_time -= dt
		for h in heroes.values():
			h.hook -= dt
		if phase_time<=0 or ready_count==heroes.size():
			start_fight()
	elif ready_count==heroes.size():
		start_prep()

func n(h,id):
	return h.counts.get(id,0)

func love(h,value):
	h.love = clamp(h.love+roundi(value*((1+.1*n(h,"BO-012")+.5*n(h,"TR-011")-.2*n(h,"TR-032")+.35*n(h,"TR-033")-.2*n(h,"TR-041")) if value>0 else 1+n(h,"TR-011"))),-100,100)
	if h.love==100 and not h.reward:
		h.reward = true
		h.fund += 15*n(h,"EC-018")
		if n(h,"UN-019"):
			for id in ["BO-001","BO-002","BO-003","BO-004","BO-005"]:
				if eco.room(h,eco.key(id)):
					h.bag.append(eco.key(id))
					h.paid.append(0)
					break

func drop_loot(pos,amount):
	var hit = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pos,pos-Vector3.UP*50,1,[player.get_rid()]))
	if hit:
		pos = hit.position+Vector3.UP*0.45
	for d in drops.values():
		if pos.distance_squared_to(d.pos)<2.25 or drops.size()>=48:
			d.amount += amount
			return
	drop_id += 1
	drops[drop_id] = {"pos":pos,"amount":amount,"kind":0}

func collect():
	for key in drops.keys():
		var d = drops[key]
		var winner
		var distance = INF
		for h in heroes.values():
			var dist = h.pos.distance_to(d.pos)
			if h.hp>0 and dist<distance and dist<=h.radius:
				winner = h
				distance = dist
		if winner:
			var owner = heroes.find_key(winner)
			if owner==1:
				sound.cue("chip",null,-17,130)
			elif network:
				hear.rpc_id(owner,"chip",d.pos,owner,-17)
			winner.fund += roundi(d.amount*winner.cash_rate)
			drops.erase(key)

func place(id):
	var h = heroes[id]
	if phase!="prep" and not (phase=="fight" and ((n(h,"UN-022") and not h.flags.has("moved")) or (n(h,"UN-021") and not h.flags.has("repair")))):
		return
	if h.selected>=min(h.places,h.build.size()):
		h.message = "Купите установку в лавке"
		return
	var pos = h.pos+Vector3.UP*0.8
	for k in constructs.keys():
		var d = constructs[k]
		if d.owner==id and d.get("slot",-1)==h.selected:
			constructs.erase(k)
	if phase=="fight":
		if n(h,"UN-022") and not h.flags.has("moved"):
			h.flags.moved = true
		else:
			h.flags.repair = true
	construct_id += 1
	var code = h.build[h.selected]
	constructs[construct_id] = {"kind":2,"pos":pos,"owner":id,"slot":h.selected,"time":9999.0,"delay":0.0,"code":code}
	h.message = "Установлено • "+eco.title(code)

# Only the host emits combat sounds. Throttle before transmission.
func broadcast_sound(key,pos,owner=0,level=-10,interval=90):
	var token = key+str(owner)
	var now = Time.get_ticks_msec()
	if audio_gate.get(token,0)>now:
		return
	audio_gate[token] = now+interval
	if network:
		hear.rpc(key,pos,owner,level)
	else:
		hear(key,pos,owner,level)

@rpc("authority","call_local","unreliable")
func hear(key:String,pos:Vector3,owner:int,level:int):
	if playing and not ended:
		sound.cue(key,null if multiplayer.get_unique_id()==owner else pos,level)

func reload_weapon(h,t):
	broadcast_sound("load",h.pos,heroes.find_key(h),-13,240)
	var row = eco.item(t.code)
	t.loading = row.reload*max(.15,1-.15*n(h,"MO-012")+.3*n(h,"TR-036"))/max(.25,1+.005*h.stats[1]+.06*n(h,"BO-040"))
	t.wait = 0.0
	if t.ammo==0:
		var hp_before = h.hp
		h.hp = max(1,h.hp-4*n(h,"CU-012"))
		damage_reason(heroes.find_key(h),"Проклятие перезарядки",hp_before-h.hp)
		if n(h,"MO-017"):
			for key in foes.keys():
				if foes[key].pos.distance_to(h.pos)<4:
					hurt(key,25,heroes.find_key(h))

func weapons_tick(h,id,dt):
	for index in min(h.slots,h.triggers.size()):
		var t = h.triggers[index]
		t.wait -= dt
		if t.loading>0:
			t.loading -= dt
			if t.loading<=0:
				t.ammo = t.mag
			continue
		if t.wait>0 or h.hp<=0:
			continue
		if h.fire:
			fire_weapon(id,h,t,h.aim,index==0)

func shatter(pos):
	# A fixed pool keeps simultaneous kills from allocating unbounded nodes.
	for i in 6:
		if spark_slot==sparks.size():
			var chip = arena.brick(self,pos,Vector3.ONE*.07,Arena.CORAL if i%2 else Arena.CYAN)
			sparks.append({"mesh":chip,"ttl":0.0,"velocity":Vector3.ZERO})
		var part = sparks[spark_slot]
		part.mesh.position = pos
		part.mesh.show()
		part.ttl = .24
		part.velocity = Vector3(sin(i*2.4)*3,1+i*.7,cos(i*2.4)*3)
		spark_slot = (spark_slot+1)%48

func animate_sparks(dt):
	for part in sparks:
		if part.ttl<=0:
			continue
		part.ttl -= dt
		part.velocity.y -= dt*16
		part.mesh.position += part.velocity*dt
		part.mesh.rotate_x(dt*11)
		part.mesh.scale = Vector3.ONE*maxf(.001,part.ttl*.47)
		part.mesh.visible = part.ttl>0

func show_shot(id,point):
	if id==1:
		trace(point)
	elif network and id in multiplayer.get_peers():
		trace.rpc_id(id,point)

@rpc("authority","call_remote","unreliable")
func trace(point:Vector3):
	if not playing or ended:
		return
	var start = player.eye.to_global(Vector3(.21,-.15,-.83))
	var line = point-start
	if line.length_squared()<.2 or line.dot(-player.eye.global_basis.z)<0:
		return
	tracer.position = start+line*.5
	tracer.look_at(point,Vector3.RIGHT if absf(line.normalized().y)>.98 else Vector3.UP)
	tracer.scale = Vector3(.016,.016,line.length())
	tracer.show()
	tracer_time = .048

func fire_weapon(id,h,t,aim,main_slot):
	var code = t.code
	var tag = code.left(6)
	var row = eco.item(code)
	var melee = row.mag==0
	var magic = tag.begins_with("MA")
	var bullet = tag.begins_with("FI")
	var voice = eco.START.find(tag)
	if voice<0:
		voice = 5 if magic else 3 if melee else 7 if bullet else 2
	broadcast_sound(sound.TYPES[voice],h.pos,id,-9 if main_slot else -16)
	var haste = 1.0-.15*n(h,"CU-002")-.12*n(h,"TR-026")-.1*n(h,"TR-049")
	if melee:
		haste += .005*h.stats[0]+.06*n(h,"BO-027")+.08*n(h,"MO-028")+.25*n(h,"TR-027")
	else:
		haste += .005*h.stats[1]+.4*n(h,"TR-014")+.6*n(h,"CU-012")
	t.seq += 1
	t.wait = row.interval/max(.25,haste-.1*n(h,"TR-007"))
	if tag=="FI-007" and t.mag-t.ammo>15:
		t.wait *= .5
	var first = t.ammo==t.mag
	var last = t.ammo==1
	if t.mag and randf()>=.15*n(h,"MO-018"):
		t.ammo -= 1
		if t.ammo==0:
			reload_weapon(h,t)
	var origin = h.pos+Vector3.UP*1.55
	var targets = []
	var spread = .82 if melee else (.19 if tag in ["FI-005","FI-012","FI-016"] else .025)
	if bullet and tag!="FI-003":
		spread += .005*n(h,"MO-024")
	var phase_shot = bullet and randf()<.25*n(h,"MO-010")
	if bullet and randf()<.1*n(h,"MO-008"):
		spread += .26
	var reach = row.reach*(1+.1*n(h,"MO-025")+.4*n(h,"TR-035"))
	if n(h,"CU-013"):
		reach = min(reach,8)
	for key in foes:
		var e = foes[key]
		var offset = e.pos-origin
		var dist = offset.length()
		if dist>reach or (dist>.8 and offset.dot(aim)<=0):
			continue
		if offset.cross(aim).length()>(1.65 if is_boss(e.kind) else .68)+dist*spread:
			continue
		if phase_shot or visible_from(origin,e.pos):
			targets.append([dist,key])
	if not targets:
		if main_slot and not melee:
			var ray = PhysicsRayQueryParameters3D.create(origin,origin+aim*reach,1,[player.get_rid()])
			var stop = get_world_3d().direct_space_state.intersect_ray(ray)
			show_shot(id,stop.position if stop else origin+aim*reach)
		return
	targets.sort_custom(func(a,b):return a[0]<b[0])
	if tag.begins_with("ME"):
		broadcast_sound("steel_hit",foes[targets[0][1]].pos,id,-10,100)
	if main_slot and not melee:
		show_shot(id,foes[targets[0][1]].pos)
	h.hits += 1
	var power = float(eco.scale(h,code))
	if melee:
		power *= 1+.1*n(h,"BO-018")-.15*n(h,"TR-027")+.9*n(h,"CU-013")+(.4 if 3 in h.skills else 0)
	elif bullet:
		power *= 1+.08*n(h,"BO-019")+.3*n(h,"TR-008")-.25*n(h,"TR-014")-.15*n(h,"TR-035")+(.3 if 1 in h.skills else 0)
	if magic:
		power *= 1+.1*n(h,"BO-020")+.5*n(h,"TR-018")
	else:
		power *= 1-.3*n(h,"TR-018")
	if tag.begins_with("TE"):
		power *= 1+.35*n(h,"TR-005")-.2*n(h,"TR-047")
	if 2 in h.skills:
		power += 12
		if 4 in h.skills and h.hp>4:
			power += 18
			var hp_before = h.hp
			h.hp -= 4
			damage_reason(heroes.find_key(h),"Маг + призыватель",hp_before-h.hp)
	power *= 1+h.extra+.4*n(h,"TR-006")-.15*n(h,"TR-016")+n(h,"CU-001")+.8*n(h,"CU-007")-.25*n(h,"CU-011")+.5*n(h,"CU-015")*sign(h.love)+.005*max(0,-h.love)*n(h,"UN-014")
	if main_slot:
		power *= 1-.1*n(h,"TR-039")
	if t.mag and last and n(h,"MO-015"):
		power *= 3
	if (first and t.mag and n(h,"MO-016")) or randf()<.05+.005*h.stats[4]+.05*n(h,"BO-009")+.15*n(h,"TR-007")+.5*n(h,"CU-005"):
		power *= 1.5+.45*n(h,"TR-026")+(.6 if tag=="FI-002" else 0)
	if t.mag:
		power *= (1+n(h,"MO-020"))*(1-.2*n(h,"MO-020"))
	if (main_slot and t.seq%5==0 and n(h,"UN-003")) or randf()<.1*n(h,"MO-023"):
		power *= 2
	var point = foes[targets[0][1]].pos
	var range_hit = targets[0][0]
	var limit = (5 if melee else 1)+n(h,"MO-022")
	var splash = 0.0
	match tag:
		"ME-004": limit = 8
		"ME-006": limit = 3
		"ME-007": power *= 1.3 if t.seq>10 else 1.0
		"FI-001": power *= 1.4 if first else 1.0
		"FI-005","FI-012","FI-016": limit += 2
		"FI-006": power *= 1+.05*min(8,floori(range_hit/10))
		"FI-008": splash = 4
		"FI-009": limit += 1
		"FI-010": limit += 3
		"FI-014": splash = 3
		"FI-020": power *= 1+max(0,h.love)*.01
		"MA-004":
			if h.hp>3:
				var hp_before = h.hp
				h.hp -= 3
				damage_reason(heroes.find_key(h),"Гримуар крови",hp_before-h.hp)
			else:
				power *= .5
		"MA-005","TE-004": splash = 5
		"MA-010": heal(h,5)
		"MA-012": power *= 2 if t.seq%4==0 else 1
		"TE-002": splash = 1.5
		"TE-005": limit += 4
		"TE-008": limit += 4
		"BI-010":
			var enemy = foes[targets[0][1]]
			if not is_boss(enemy.kind) and enemy.hp<enemy.max_hp*.1:
				power += enemy.hp
	if tag=="TE-010":
		for d in constructs.values():
			if d.owner==id and d.pos.distance_to(h.pos)<8:
				d.time += .25
	if tag=="ME-005" and point.z<h.pos.z and h.movement:
		power *= 1.6
	if tag=="ME-011" and h.flags.get("counter",false):
		h.flags.counter = false
		power *= 2
	if tag=="TE-003" and foes[targets[0][1]].kind in [2,6]:
		power *= 2
	if tag=="TE-009":
		if h.flags.get("resonance",-1)==targets[0][1]:
			power *= 1.4
		h.flags.resonance = targets[0][1]
	if tag=="TE-007" and cooldown(h,"pulse",5):
		h.flags.pulse = h.clock+1
	if tag=="MA-014":
		h.flags.dampen = h.clock+2
	if tag=="MA-013":
		power *= 1+min(.5,floori((t.mag-t.ammo)*row.interval)*.1)
	if tag=="MA-015" and t.seq%5==0:
		power += max(0,foes[targets[0][1]].burn)*5
	if tag=="FI-019" and t.seq%3==0:
		power += 12
	if tag=="BI-004" and h.kills>=h.flags.get("souls",0)+5:
		h.flags.souls = h.kills
		power += 120
		splash = 4
	if tag=="BI-008":
		h.flags.puddle = point
		h.flags.pool = h.clock+4
	if tag=="BI-009":
		limit = 3
		power /= min(3,targets.size())
	var aoe = tag=="MA-009" or (melee and 2 in h.skills and 3 in h.skills)
	for i in min(limit,targets.size()):
		var key = targets[i][1]
		if not foes.has(key):
			continue
		var enemy = foes[key]
		if tag in ["ME-004","ME-013","ME-015","FI-013","ST-021"]:
			enemy.stun = .6*(1+.2*n(h,"MO-027"))
		if tag in ["ME-001","MA-011"]:
			enemy.pos += aim*2*(1+.12*n(h,"BO-033")+.6*n(h,"TR-046"))
		if tag in ["BI-001","FI-017"]:
			enemy.pos = enemy.pos.move_toward(origin,3)
		if tag=="FI-016" and targets[i][0]<5:
			power *= 1.35
		if tag in ["ME-012","MA-001","BI-002","BI-006","MA-002"] or (melee and randf()<.15*n(h,"MO-026")):
			apply_status(enemy,{"MA-001":1,"MA-002":2,"BI-002":4,"BI-006":5}.get(tag,7),id)
		if bullet:
			ammo_effects(id,key)
		if tag=="FI-018" or n(h,"UN-002"):
			h.flags.mark = key
		if tag=="MA-002":
			power *= 1+.45*n(h,"TR-028")-.3*n(h,"TR-029")
			if t.seq%3==0:
				enemy.stun = 1.0
		if tag=="MA-008":
			enemy.weak = 3.0
		if tag=="ME-014":
			enemy.acid = 3.0
		hurt(key,power,id)
		if not foes.has(key):
			if tag=="ME-009":
				heal(h,3)
			if tag=="MA-006":
				make_device(id,1,point)
			if tag=="BI-005" or (melee and n(h,"UN-007")):
				splash = 2
		if tag=="BI-007" and t.seq%3==0:
			h.shield = min(h.maxshield+24,h.shield+4)
	if tag=="MA-003" or n(h,"MO-021") or tag in ["BI-003","FI-015"]:
		var jumps = 3+n(h,"MO-030") if tag=="MA-003" else 2 if tag in ["BI-003","FI-015"] else n(h,"MO-021")
		for key in foes.keys():
			if jumps and foes[key].pos.distance_to(point)<7 and key!=targets[0][1]:
				power *= .7
				hurt(key,power,id)
				jumps -= 1
	if aoe or splash or tag=="ME-010":
		for key in foes.keys():
			var enemy = foes[key]
			if tag in ["ME-010","MA-005","TE-004"] and enemy.pos.distance_to(point)<6:
				enemy.pos = enemy.pos.move_toward(point,3)
			if enemy.pos.distance_to(point)<max(5 if aoe else 0,splash)*(1+.08*n(h,"BO-034")+.12*n(h,"MO-029")*int(magic)):
				if aoe or key!=targets[0][1]:
					hurt(key,24 if aoe else power,id)

func apply_status(enemy,type,id):
	var h = heroes[id]
	enemy.source = id
	match type:
		1: enemy.burn = 3.0
		2: enemy.frost = 2.0*(1+.12*n(h,"BO-028"))
		4: enemy.acid = 4.0
		5: enemy.poison = 5.0*(1+.12*n(h,"BO-030"))
		7: enemy.bleed = 4.0

func ammo_effects(id,key):
	var h = heroes[id]
	var e = foes[key]
	for i in range(1,10):
		var stacks = n(h,"MO-%03d"%i)
		if not stacks or randf()>=[0,.2,.2,.15,.2,.25,.1,.2,0,.1][i]*stacks:
			continue
		if i in [3,6]:
			for other in foes.keys():
				if other!=key and foes.has(other) and foes[other].pos.distance_to(e.pos)<(2 if i==6 else 5):
					hurt(other,12 if i==3 else .3*eco.scale(h,h.main),id)
					if i==3:
						break
		elif i==9:
			e.pos = e.pos.move_toward(h.pos,2)
		else:
			apply_status(e,i,id)

func heal(h,amount):
	if h.hp>0:
		var old = h.hp
		h.hp = min(h.maxhp,h.hp+roundi(amount*(1+.1*n(h,"BO-025")+.4*n(h,"TR-037"))))
		if n(h,"UN-018") and h.hp>old:
			var partner
			for member in heroes.values():
				if member!=h and member.hp>0 and not n(member,"CU-007") and (not partner or member.pos.distance_to(h.pos)<partner.pos.distance_to(h.pos)):
					partner = member
			if partner:
				partner.hp = min(partner.maxhp,partner.hp+roundi((h.hp-old)*.25))

func visible_from(origin,target):
	var ray = PhysicsRayQueryParameters3D.create(origin,target,1,[player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func spawn(kind,pos):
	broadcast_sound("call%d"%(kind%8),pos,0,-6 if kind>=6 else -14,950)
	serial += 1
	var wave_scale = 1+.12*maxi(0,wave-1)
	var party_scale = 1+(heroes.size()-1)*(.65 if kind>=6 else .12)
	var hp = Enemy.health(kind,wave,difficulty) if kind>=Enemy.FIRST else ceili(Kit.HEALTH[kind]*HP_SCALE[mini(difficulty,2)]*wave_scale*party_scale)
	foes[serial] = {"kind":kind,"pos":pos,"hp":hp,"max_hp":hp,"timer":3.0,"stun":0.0,"acid":0.0,"frost":0.0,"weak":0.0,"poison":0.0,"burn":0.0,"bleed":0.0,"source":0,"dot":0.0,"mark":0.0}

func is_boss(kind):
	return kind in [6,7,17]

func is_ranged(kind):
	return kind in [5,9,12,14,17]

func enemy_damage(kind):
	return Enemy.damage(kind,wave,difficulty) if kind>=Enemy.FIRST else Kit.HIT[kind]*[.48,.65,1.0][mini(difficulty,2)]

func hurt(key,power,id):
	if not foes.has(key) or not heroes.has(id):
		return
	var e = foes[key]
	var h = heroes[id]
	var damage = power*(1+(.35 if is_boss(e.kind) else -.15)*n(h,"TR-043"))
	if e.acid>0:
		damage *= 1.18
	if e.kind==2 and h.main.left(6) not in ["ME-008","MA-007","TE-006","TE-001"]:
		damage *= .75+.1*n(h,"TR-049")
	if e.mark>0:
		damage *= 1.08
	if is_boss(e.kind) and n(h,"UN-025"):
		e.mark = 2.0
	if e.kind>=Enemy.FIRST:
		for ally in foes.values():
			if ally.kind==16 and ally!=e and ally.pos.distance_squared_to(e.pos)<64:
				damage *= .7
				break
	var actual = min(e.hp,max(1,roundi(damage)))
	h.score += actual
	h.damage += actual
	h.idle = 0
	h.regen += actual*max(0,.02*n(h,"BO-031")+.1*n(h,"TR-013")-.03*n(h,"TR-037")+.3*n(h,"CU-003"))
	e.hp -= actual
	if e.hp>0:
		return
	broadcast_sound("fall%d"%(e.kind%8),e.pos,0,-11,230)
	foes.erase(key)
	var special = int(h.movement>0)+int(h.hp<=h.maxhp*.1)
	h.kills += 1
	if e.kind in [5,13,14]:
		h.fund += 2*n(h,"EC-015")
		h.flags.elites = h.flags.get("elites",0)+1
		if h.flags.elites<=5:
			h.fund += 3*n(h,"EC-016")
	h.score += 10+special*5
	love(h,(20 if is_boss(e.kind) else 2)+special*4)
	if h.kills%8==0 and n(h,"DF-011"):
		h.shield = min(h.maxshield+36,h.shield+12)
	if n(h,"UN-028") and h.kills==10 and h.clock<=5:
		love(h,25)
	if n(h,"UN-030") and cooldown(h,"void",20):
		for enemy in foes.values():
			if enemy.pos.distance_to(e.pos)<8:
				enemy.pos = enemy.pos.move_toward(e.pos,5)
	if e.burn>0 and n(h,"MO-001")>=5:
		for enemy in foes.values():
			if enemy.pos.distance_to(e.pos)<3:
				apply_status(enemy,1,id)
				break
	for other in heroes.values():
		var factor = 1+.5*special if is_same(h,other) else .6
		other.dna += max(1,roundi(([3,1,5,3,5,5,50,100][e.kind] if e.kind<8 else [2,2,4,4,3,8,7,4,5,35][e.kind-8])*factor*other.dna_rate))
	drop_loot(e.pos,([10,6,16,12,15,16,65,100][e.kind] if e.kind<8 else [7,8,14,12,10,22,18,10,12,70][e.kind-8]))
	if h.kind==4:
		heal(h,4)
	if 4 in h.skills or (n(h,"UN-012") and randf()<.1):
		make_device(id,1,e.pos)
	if e.kind==4 and foes.size()<=MAX_FOES-2:
		for side in [-1,1]:
			spawn(1,e.pos+Vector3.RIGHT*side)

func make_device(id,kind,pos):
	var h = heroes[id]
	var matching = []
	for key in constructs:
		var old = constructs[key]
		if old.owner==id and old.kind==kind:
			matching.append(key)
	var limit = 1 if kind==0 else 1+2*n(h,"TR-031")+2*n(h,"CU-011")+n(h,"UN-012")
	if matching.size()>=limit:
		constructs.erase(matching.front())
	construct_id += 1
	constructs[construct_id] = {"kind":kind,"pos":pos,"owner":id,"time":10.0 if kind==0 else 6.0*(1+.1*n(h,"BO-039")),"delay":0.0}

@rpc("any_peer","reliable")
func deploy():
	var id = max(1,multiplayer.get_remote_sender_id())
	var h = heroes.get(id)
	if not multiplayer.is_server() or not h or phase!="fight" or ended or h.hp<=0 or h.deploy>0 or 0 not in h.skills:
		return
	make_device(id,0,h.pos+Vector3.UP*.8)
	h.deploy = 12.0/max(.3,1+.003*h.stats[2]+.05*n(h,"BO-032"))

func update_devices(dt):
	for key in constructs.keys():
		if not constructs.has(key):
			continue
		var d = constructs[key]
		var h = heroes.get(d.owner)
		d.time -= dt
		if not h or d.time<=0 or (d.has("slot") and d.get("hp",100)<=0):
			constructs.erase(key)
			continue
		if d.kind==1:
			d.pos = h.pos+Vector3(cos(key*2.4),1.85,sin(key*2.4))
		d.delay -= dt
		if d.delay>0:
			continue
		var tag = d.get("code","").left(6)
		var reach = 18
		var power = 18.0*max(.1,1+.02*h.stats[2])
		d.delay = .38 if d.kind==0 else .65
		if tag:
			var row = eco.item(d.code)
			d.delay = row.interval
			reach = row.reach
			power = eco.scale(h,d.code)
			if d.slot==0 and n(h,"UN-026"):
				power *= 1.4
		power *= (1+.1*n(h,"BO-017")-.2*n(h,"TR-031")) if d.kind==1 else (1+.1*n(h,"BO-016")+.35*n(h,"TR-005"))
		if h.kind==3 and d.kind!=1:
			power *= 1.5
		if 0 in h.skills and 4 in h.skills:
			power *= 1.5
		if tag=="ST-022":
			for other in constructs.values():
				if other.has("hp") and other.hp<100 and other.pos.distance_to(d.pos)<reach:
					other.hp = min(100,other.hp+power)
		if tag in ["ST-009","ST-010","ST-011","ST-016","ST-017","ST-022","ST-025"]:
			var weakest = null
			for member in heroes.values():
				if member.pos.distance_to(d.pos)>reach or n(member,"CU-007"):
					continue
				if tag=="ST-010":
					member.shield = max(member.shield,roundi(power))
					member.timers.barrier = 6.0
				elif tag=="ST-011":
					member.extra = power*.01
					member.timers.boost = 1.2
				elif tag=="ST-025" and member.hp<=0:
					member.rescue += power*.03
				elif member.hp>0 and (not weakest or member.maxhp-member.hp>weakest.maxhp-weakest.hp):
					weakest = member
			if tag in ["ST-009","ST-022"] and weakest:
				var prior = weakest.hp
				heal(weakest,power*(.5 if tag=="ST-022" else 1))
				if weakest!=h:
					h.score += (weakest.hp-prior)*2
			elif tag=="ST-016" and h.kills>d.get("used",0):
				h.fund += roundi(power)
				d.used = h.kills
			continue
		if tag=="ST-015":
			var taken = 0
			for drop in drops.keys():
				if drops[drop].pos.distance_to(d.pos)<reach and taken<power:
					h.fund += drops[drop].amount
					drops.erase(drop)
					taken += 1
			continue
		var targets = []
		for enemy in foes:
			var dist = foes[enemy].pos.distance_to(d.pos)
			if dist<=reach and visible_from(d.pos,foes[enemy].pos):
				if tag=="ST-004" and (foes[enemy].kind in [5,6,7] or is_ranged(foes[enemy].kind)) or h.flags.get("mark",-1)==enemy:
					dist -= 100
				targets.append([dist,enemy])
		if not targets:
			d.delay = .22
			continue
		targets.sort_custom(func(a,b):return a[0]<b[0])
		var target = targets[0][1]
		var point = foes[target].pos
		broadcast_sound("spark" if d.kind==1 else "auto",d.pos,0,-15,175)
		if tag in ["ST-014","ST-018","ST-019"]:
			make_device(d.owner,1,d.pos)
			constructs[construct_id].power = power
			continue
		if d.kind==1:
			power = d.get("power",power)*(1+.25*n(h,"TR-039"))
		if tag in ["ST-003","ST-013","ST-020","ST-024"]:
			for other in foes.keys():
				if other!=target and foes[other].pos.distance_to(point)<4:
					hurt(other,power,d.owner)
		var cap = 4 if tag in ["ST-005","ST-007","ST-012","ST-021","ST-023"] else 1
		for i in min(cap,targets.size()):
			var idx = targets[i][1]
			if not foes.has(idx):
				continue
			if tag in ["ST-001","ST-002","ST-004"] or d.kind==0:
				ammo_effects(d.owner,idx)
			if tag in ["ST-005","ST-006","ST-008"]:
				apply_status(foes[idx],{"ST-005":1,"ST-006":2,"ST-008":4}[tag],d.owner)
			if tag=="ST-012":
				foes[idx].pos = foes[idx].pos.move_toward(d.pos,4)
			if tag in ["ST-021","ST-023"]:
				foes[idx].stun = .4
			hurt(idx,power,d.owner)

func cooldown(h,key,period):
	if h.timers.get(key,0)>0:
		return false
	h.timers[key] = period
	return true

func maintain(h,id,dt):
	h.clock += dt
	h.idle += dt
	h.hit -= dt
	h.deploy -= dt
	h.hook -= dt
	for key in h.timers:
		h.timers[key] -= dt
	if h.timers.get("boost",0)<=0:
		h.extra = 0
	if h.timers.has("barrier") and h.timers.barrier<=0:
		h.shield = min(h.shield,h.maxshield)
		h.timers.erase("barrier")
	if h.hp<=0:
		if h.get("fell",false):
			return
		for friend in heroes.values():
			if friend.hp>0 and friend.pos.distance_to(h.pos)<3:
				h.rescue += dt*(1+.15*n(friend,"BO-035")+.6*n(friend,"TR-050"))
				if h.rescue>=3:
					h.hp = ceili(.35*h.maxhp)
					h.rescue = 0
					love(friend,15)
					friend.score += 120
					friend.shield += 20*n(friend,"DF-018")
					h.shield += 20*n(friend,"DF-018")
					break
		return
	environment_tick(h,id,dt)
	if h.idle>=10 and cooldown(h,"bored",1):
		love(h,-2)
	if n(h,"EC-019") and h.clock>=35 and cooldown(h,"vacuum",35):
		for k in drops.keys():
			if drops[k].pos.distance_to(h.pos)<15:
				h.fund += drops[k].amount
				drops.erase(k)
	if h.clock>=20 and n(h,"UN-008") and cooldown(h,"doctor",20):
		heal(h,12)
	if n(h,"DF-021") and h.hit< -6.35 and cooldown(h,"capsule",15):
		heal(h,10)
	if h.shield<h.maxshield and h.hit< -3 and cooldown(h,"recharge",.5):
		h.shield = min(h.maxshield,h.shield+roundi(3*(1+.1*n(h,"BO-026")+.3*n(h,"TR-048"))))
	h.regen += h.regen_rate*dt
	if abs(h.regen)>=1:
		var hp_before = h.hp
		h.hp = clamp(h.hp+int(h.regen),1,h.maxhp)
		damage_reason(heroes.find_key(h),"Отрицательная регенерация",hp_before-h.hp)
		h.regen -= int(h.regen)
	weapons_tick(h,id,dt)

func strike(h,kind,override_damage=-1.0):
	if h.hit>0 or h.hp<=0:
		return
	var ranged = int(is_ranged(kind))
	h.hit = [1.5,1.2,.8][mini(difficulty,2)]
	var tag = "DF-002" if ranged else "DF-001"
	if n(h,tag):
		var tier = 0
		for code in h.bag:
			if code.begins_with(tag):
				tier = max(tier,eco.rank(code))
		var active = h.bars[ranged].filter(func(time):return time>h.clock)
		if active.size()<[1,1,1,1,2,2,3,3][tier]:
			active.append(h.clock+[25,20,15,12,10,8,6,5][tier])
			h.bars[ranged] = active
			h.score += enemy_damage(kind)
			return
	var dodge = clamp(.003*h.stats[1]+.08*n(h,"DF-016")*int(h.movement>0),0,.8)
	if randf()<dodge or (ranged and n(h,"DF-009") and cooldown(h,"magnet",15)):
		return
	var armor = h.armor+6*n(h,"DF-015")*int(h.triggers[0].loading>0)
	var amount = (enemy_damage(kind) if override_damage<0 else override_damage)*(.8 if 3 in h.skills else 1.0)*clamp(1-armor*.025,.15,2)
	amount *= 1+.1*n(h,"TR-042")+.25*n(h,"CU-004")-.2*ranged*n(h,"TR-040")+.4*n(h,"CU-015")*int(h.love<0)
	if is_boss(kind) and n(h,"DF-025") and cooldown(h,"boss",25):
		amount *= .4
	if is_ranged(kind):
		amount *= 1-.4*n(h,"DF-022")
	if kind==4:
		amount *= 1-.35*n(h,"DF-017")
	var absorb = min(h.shield,roundi(amount))
	h.shield -= absorb
	h.score += absorb
	h.hp = max(0,h.hp-roundi(amount)+absorb)
	if h.hp<h.maxhp*.25 and n(h,"DF-003") and cooldown(h,"panic",45):
		h.shield += 40
		h.timers.barrier = 6.0
	if h.hp<=0:
		if n(h,"DF-005") and not h.flags.has("heart"):
			h.hp = 1
			h.flags.heart = true
		elif n(h,"CU-008") and not h.revived:
			h.revived = true
			h.maxhp = ceili(h.maxhp*.7)
			h.hp = h.maxhp
		elif n(h,"UN-015") and h.fund>=30 and not h.has("contract"):
			h.fund -= max(30,ceili(h.fund*.5))
			h.hp = h.maxhp
			h.contract = true
		else:
			love(h,-15)
			h.rescue = 0

func impact(h,id,kind,attacker,shot=null):
	var enemy = foes.get(attacker) if shot==null else shot
	if not enemy:
		return
	if h.hit>0 or h.hp<=0:
		return
	if is_ranged(kind) and (h.flags.get("dampen",0)>h.clock or h.flags.get("pulse",0)>h.clock):
		h.hit = .6
		return
	var prior = h.hp
	var shield = h.shield
	var armor = h.armor
	if enemy.weak>0:
		h.armor += 8
	if n(h,"DF-019"):
		for d in constructs.values():
			if d.owner==id and d.kind!=1 and d.pos.distance_to(h.pos)<5:
				h.armor += 5
				break
	if h.movement==3:
		h.armor += 10*n(h,"DF-013")
	if n(h,"UN-017") and h.flags.get("last_type",-1)==kind and h.timers.get("adapt",0)>0:
		h.armor += 6
	if h.timers.get("land",0)>0:
		h.armor += 8
	strike(h,kind,enemy.get("attack_damage",-1.0))
	if h.hp<prior:
		broadcast_sound("pain%d"%h.kind,h.pos,id,-7,360)
	h.armor = armor
	h.flags.last_type = kind
	h.timers.adapt = 4
	var lost = max(0,prior-h.hp)
	var blocked = max(0,shield-h.shield)
	if lost or blocked:
		var name = Enemy.entry(kind)[0] if kind>=8 else Kit.ENEMIES[kind]
		var action = "выстрел" if shot!=null else "взрыв" if kind in [15,17] else "удар"
		damage_reason(id,"%s · %s"%[name,action],lost,blocked)
	if not lost and not blocked:
		h.flags.counter = true
		if ("DF-0027" if is_ranged(kind) else "DF-0017") in h.bag:
			hurt(attacker,enemy_damage(kind)*.5,id)
		return
	if lost>=20 and n(h,"DF-006") and cooldown(h,"smoke",30):
		h.timers.hidden = 4.0
	if not h.shield and blocked and n(h,"DF-023") and cooldown(h,"decoy",20):
		h.timers.hidden = 3.0
	if n(h,"DF-007") and cooldown(h,"shock",8):
		enemy.stun = 1.0
		if shot!=null and foes.has(attacker):
			foes[attacker].stun = 1.0
	if n(h,"DF-008") and not is_ranged(kind) and lost>0:
		hurt(attacker,.2*lost,id)
	if n(h,"UN-011") and blocked:
		hurt(attacker,.25*blocked,id)
	if n(h,"UN-004") and cooldown(h,"boom",5):
		for other in foes.keys():
			if foes[other].pos.distance_to(h.pos)<4:
				hurt(other,40,id)
	if h.hp>0 and h.hp<h.maxhp*.2 and n(h,"UN-010") and not h.flags.has("launch"):
		h.flags.launch = true
		h.hit = 2
		drag_peer(id,h.pos+Vector3.UP*7)
	if h.hp>0 and h.hp<h.maxhp*.15 and n(h,"DF-010") and cooldown(h,"escape",90):
		if id==1:
			warp()
		else:
			warp.rpc_id(id)

@rpc("authority","reliable")
func warp():
	player.position = Vector3(0,1,10)
	player.rope = []
	player.mantle = Vector3.ZERO
	player.push_off = Vector3.ZERO
	player.drag_time = 0
	player.velocity = Vector3.ZERO

func damage_reason(id,source,hp_loss,shield_loss=0):
	if hp_loss<=0 and shield_loss<=0:
		return
	var message = "%s   −%d HP"%[source,hp_loss] if hp_loss else "%s   −%d щита"%[source,shield_loss]
	if id==1:
		damage_message(message)
	elif network and id in multiplayer.get_peers():
		damage_message.rpc_id(id,message)

@rpc("authority","call_remote","reliable")
func damage_message(message:String):
	damage_note.text = message
	note_time = 2.2

func environment_tick(h,id,dt):
	if h.movement>0:
		h.flags.peak = max(h.flags.get("peak",h.pos.y),h.pos.y)
	elif h.flags.has("peak"):
		var height = h.flags.peak-h.pos.y
		h.flags.erase("peak")
		if height>5 and n(h,"DF-024"):
			h.timers.land = 4
		if height>5 and n(h,"DF-004") and cooldown(h,"fall",15):
			h.timers.land = 4
	if h.flags.get("movement",0)!=h.movement and h.movement==1:
		h.flags.jumps = h.flags.get("jumps",0)+1
		if h.flags.jumps%4==0 and n(h,"UN-013"):
			h.timers.gravity = 3
	h.flags.movement = h.movement
	if n(h,"CU-009") and cooldown(h,"twin",.7):
		if fmod(h.clock,30)>26:
			var hp_before = h.hp
			h.hp = max(1,h.hp-6)
			damage_reason(heroes.find_key(h),"Проклятие двойника",hp_before-h.hp)
		elif foes:
			hurt(foes.keys()[0],.5*eco.scale(h,h.main),id)
	if h.flags.get("pool",0)>h.clock and cooldown(h,"spores",1):
		for k in foes.keys():
			if foes[k].pos.distance_to(h.flags.puddle)<3:
				hurt(k,10,id)
	if h.flags.get("fire_end",0)>h.clock and cooldown(h,"hot",1):
		var hp_before = h.hp
		h.hp = max(1,h.hp-roundi(4*(1-.5*n(h,"DF-012"))))
		damage_reason(heroes.find_key(h),"Горение",hp_before-h.hp)
	if h.flags.get("poison_end",0)>h.clock and cooldown(h,"toxic",1):
		if n(h,"DF-020") and cooldown(h,"filter",12):
			h.flags.poison_end = 0
		else:
			var hp_before = h.hp
			h.hp = max(1,h.hp-roundi(3*(1-.35*n(h,"TR-023"))))
			damage_reason(heroes.find_key(h),"Яд",hp_before-h.hp)

func target_score(h,pos):
	return pos.distance_squared_to(h.pos)/h.threat+(10000 if h.timers.get("hidden",0)>0 else 0)

func deploy_bridge(id):
	var h = heroes[id]
	if not n(h,"UN-023") or h.flags.has("bridge") or phase!="fight":
		return
	h.flags.bridge = true
	var dir = Vector3(h.aim.x,0,h.aim.z).normalized()
	var pos = h.pos+dir*3-Vector3.UP*.13
	if network:
		bridge.rpc(pos,atan2(dir.x,dir.z))
	else:
		bridge(pos,atan2(dir.x,dir.z))

@rpc("authority","call_local","reliable")
func bridge(pos:Vector3,yaw:float):
	var body = arena.brick(arena,pos,Vector3(2,.22,6),Color("43a89a"),true).get_parent()
	body.rotation.y = yaw
	get_tree().create_timer(12).timeout.connect(body.queue_free)

func spawn_site(alive,kind=-1):
	if arena.is_spiral:
		for attempt in 30:
			var index = (spawn_index*7+attempt*13)%arena.spawn_points.size()
			var p = arena.spawn_points[index]
			if kind>=Enemy.FIRST and Enemy.entry(kind)[8] in ["stairs","pad"] and arena.graph.get_point_connections(arena.spawn_nodes[index]).is_empty():
				continue
			if alive.any(func(h):return h.pos.distance_squared_to(p)<64):
				continue
			if foes.values().any(func(e):return e.pos.distance_squared_to(p)<.7):
				continue
			var query = PhysicsRayQueryParameters3D.create(p,p+Vector3.UP*.6,1,[player.get_rid()])
			query.hit_from_inside = true
			if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
				return p
		return null
	var focus = alive[spawn_index%alive.size()].pos
	var high = arena.decks and spawn_index%3==2
	var candidates = []
	if high:
		for point in arena.decks:
			var dist = point.distance_to(focus)
			if dist>=10 and dist<=30:
				candidates.append(point+Vector3.UP*1.1)
	var space = get_world_3d().direct_space_state
	for attempt in 14:
		var angle = spawn_index*2.39996+attempt*1.17
		var distance = 10+(spawn_index*7+attempt*3)%8
		var point = focus+Vector3(cos(angle),0,sin(angle))*distance
		if candidates:
			point = candidates[(spawn_index+attempt)%candidates.size()]
		else:
			if maxf(absf(point.x),absf(point.z))>arena.extent-2:
				continue
			point.y = 1.1
		if alive.any(func(h):return h.pos.distance_squared_to(point)<64):
			continue
		var ray = PhysicsRayQueryParameters3D.create(point-Vector3.UP*.55,point+Vector3.UP*.75,1,[player.get_rid()])
		ray.hit_from_inside = true
		if space.intersect_ray(ray).is_empty():
			return point
	# A distributed team can block every nearby pad. Try again on the next tick.
	return null

func reinforcements(alive,dt):
	if arena.is_spiral:
		spiral_spawn(alive,dt)
		return
	if not reinforcements_enabled or phase_time<=0:
		return
	spawn_timer -= dt
	if spawn_timer>0:
		return
	var progress = clampf(1-phase_time/DURATIONS[wave-1],0,1)
	var target = mini(MAX_FOES,ceili((20+4*(wave-1)+progress*14+4*(heroes.size()-1))*CROWD_SCALE[difficulty]))
	var deficit = target-foes.size()
	if deficit<=0:
		return
	var batch = mini(deficit,ceili((4+wave)*CROWD_SCALE[difficulty]))
	for i in batch:
		var site = spawn_site(alive)
		spawn_index += 1
		if site==null:
			continue
		if boss_pending:
			spawn(6 if wave==3 else 7,site)
			boss_pending = false
		else:
			spawn(Kit.WAVES[wave-1].pick_random(),site)
	spawn_timer = .48 if deficit>=batch else .24

# Steer towards the nearest free edge of the blocking face. Recheck each
# movement segment, including a boss charge, because lifts can change position.
func pursue(enemy,goal,step):
	var pos = enemy.pos
	if enemy.has("detour"):
		var corner = enemy.detour[0]
		if pos.distance_to(corner)<.09:
			enemy.detour.pop_front()
			if enemy.detour.is_empty():
				enemy.erase("detour")
		if enemy.has("detour"):
			goal = enemy.detour[0]
	var query = PhysicsRayQueryParameters3D.create(pos,pos.move_toward(goal,step+.38),1,[player.get_rid()])
	var space = get_world_3d().direct_space_state
	var hit = space.intersect_ray(query)
	if not hit:
		enemy.pos = pos.move_toward(goal,step)
		return
	var collider = hit.collider
	var normal = hit.normal
	var shape = collider.get_child(0)
	if not shape is CollisionShape3D or not shape.shape is BoxShape3D:
		return
	var inv = shape.global_transform.affine_inverse()
	var local = inv*pos
	var half = shape.shape.size*.5
	var face = (inv.basis*normal).abs().max_axis_index()
	var best = INF
	var waypoint = pos
	for axis in 3:
		if axis==face:
			continue
		for side in [-1,1]:
			var edge = local
			edge[axis] = side*(half[axis]+.65)
			var point = shape.global_transform*edge
			if point.y<.45 or maxf(absf(point.x),absf(point.z))>arena.extent-1:
				continue
			var cost = pos.distance_to(point)+point.distance_to(goal)
			if cost<best:
				query.to = pos.move_toward(point,step+.12)
				if space.intersect_ray(query).is_empty():
					best = cost
					waypoint = point
	if waypoint!=pos:
		var exit = waypoint-normal*(half[face]*2+1.15)
		enemy.detour = [waypoint]
		if exit.y>.45 and (goal-pos).dot(normal)<-half[face]*2:
			enemy.detour.append(exit)
		enemy.pos = pos.move_toward(waypoint,step)

func simulate(dt):
	var alive = []
	for id in heroes:
		var h = heroes[id]
		if id!=1 and h.timers.get("input",0)<=0:
			h.fire = false
		var travel = (h.pos-h.get("last_position",h.pos))/maxf(dt,.001)
		h.travel = h.get("travel",Vector3.ZERO).lerp(travel.limit_length(10),minf(1,dt*8))
		h.last_position = h.pos
		maintain(h,id,dt)
		if h.hp>0:
			alive.append(h)
	if not alive:
		finish(false)
		return
	reinforcements(alive,dt)
	update_devices(dt)
	collect()
	for key in foes.keys():
		if not foes.has(key):
			continue
		var enemy = foes[key]
		enemy.dot -= dt
		if enemy.dot<=0 and enemy.source in heroes:
			enemy.dot = 1.0
			var dot = 5*int(enemy.burn>0)*(1+.1*n(heroes[enemy.source],"BO-029")+.45*n(heroes[enemy.source],"TR-029")-.3*n(heroes[enemy.source],"TR-028"))+4*int(enemy.poison>0)+3*int(enemy.bleed>0)
			if dot:
				hurt(key,dot,enemy.source)
				if not foes.has(key):
					continue
		for field in ["stun","burn","acid","frost","poison","bleed","weak","mark"]:
			enemy[field] -= dt
		if enemy.stun>0:
			continue
		var victim = alive[0]
		for h in alive:
			if target_score(h,enemy.pos)<target_score(victim,enemy.pos):
				victim = h
		if enemy.kind>=Enemy.FIRST:
			mechanical_tick(key,enemy,victim,alive,dt)
			continue
		var goal = victim.pos+Vector3.UP*1.25
		if enemy.kind in [0,1,3] and enemy.pos.distance_squared_to(goal)>16:
			var lead = victim.get("travel",Vector3.ZERO)*(.24+.09*(key%4))
			goal += lead.limit_length(2.8)
		var bait
		for d in constructs.values():
			if not d.has("slot") or d.get("hp",100)<=0:
				continue
			var distance = enemy.pos.distance_to(d.pos)
			if distance<1.4 or (d.code.begins_with("ST-017") and distance<12 and fmod(victim.clock,8)<3):
				bait = d
				goal = d.pos
				break
		if bait and enemy.pos.distance_to(goal)<1.4:
			bait.hp = bait.get("hp",100)-20*dt
			continue
		var dist = enemy.pos.distance_to(goal)
		var before = enemy.timer
		enemy.timer -= dt
		var kind = enemy.kind
		if kind>=5 and before>.65 and enemy.timer<=.65:
			broadcast_sound("call%d"%kind,enemy.pos,0,-4,350)
		var speed = Kit.PACE[kind]*(1.18 if kind<5 else 1.0)*(.65 if enemy.frost>0 else 1.0)
		if kind==6 and phase_time>0 and enemy.timer<=0 and foes.size()<=MAX_FOES-2:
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
		if kind==5 and dist<9 and visible_from(victim.pos+Vector3.UP*1.55,enemy.pos):
			speed = 0
			if enemy.timer<=0:
				enemy.timer = 2.5
				launch_bolt(key,enemy,victim,enemy_damage(kind))
		if dist>1.0 or not visible_from(victim.pos+Vector3.UP*1.55,enemy.pos) or kind==7 and speed>10:
			pursue(enemy,goal,dt*speed)
		if dist<1.15 and kind!=5 and visible_from(victim.pos+Vector3.UP*1.55,enemy.pos):
			if victim.hit<=0 and kind==3:
				victim.flags.poison_end = victim.clock+4
			if victim.hit<=0 and kind==7:
				victim.flags.fire_end = victim.clock+3
			if kind==3 and victim.hit<=0:
				enemy.hp = min(enemy.max_hp,enemy.hp+8)
			impact(victim,heroes.find_key(victim),kind,key)
	if phase_time<=0:
		if heroes.values().all(func(h):return h.hp<=0):
			finish(false)
			return
		for enemy in foes.values():
			if enemy.kind in [6,7]:
				return
		foes.clear()
		reinforcements_enabled = false
		end_wave()

func finish(won):
	if won and arena.is_spiral and difficulty>=1:
		preference("unlocked",maxi(int(prefs.get_value("options","unlocked",1)),mini(5,difficulty+1)))
	if won and regular_game and not network and FileAccess.file_exists(Checkpoint.PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Checkpoint.PATH))
	if network:
		result_screen.rpc(won)
	else:
		result_screen(won)

@rpc("authority","call_local","reliable")
func result_screen(won):
	clear_bolts()
	sound.silence()
	sound.cue("win" if won else "loss",null,-6)
	ended = true
	phase = "end"
	store_ui.hide()
	panel.show()
	paths_panel.hide()
	cross.hide()
	timer_label.hide()
	readout.hide()
	health.hide()
	ammo_label.hide()
	panel.get_child(0).get_child(0).text = "ПОБЕДА" if won else "ЗАБЕГ ОКОНЧЕН"
	var result = personal()
	panel.get_child(0).get_child(1).text = "Волна %d из 5     •     Убийства %d     •     Урон %d"%[wave,result.kills,result.damage] if result else "Забег окончен"
	panel.get_child(0).get_child(-2).hide()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

@rpc("any_peer","call_remote","unreliable_ordered",1)
func control(pos:Vector3,aim:Vector3,fire:bool,movement:int):
	var id = multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and heroes.has(id) and pos.is_finite() and maxf(absf(pos.x),absf(pos.z))<arena.extent+3 and pos.y<100 and aim.is_finite() and heroes[id].hp>0:
		var h = heroes[id]
		h.pos = pos
		h.aim = aim.normalized()
		h.fire = fire
		h.movement = clamp(movement,0,3)
		h.timers.input = .35

@rpc("authority","call_remote","unreliable_ordered",3)
func snapshot(bytes:PackedByteArray,clock:float,arena_time:float):
	var frame = State.decode(bytes)
	heroes = frame[0]
	phase_time = clock
	arena.elapsed = arena_time

@rpc("authority","call_remote","unreliable_ordered",3)
func swarm_packet(bytes:PackedByteArray,frame:int,parts:int):
	if frame!=incoming_frame:
		incoming_frame = frame
		incoming_swarm = {}
		incoming_parts = 0
	incoming_swarm.merge(State.decode(bytes)[1],true)
	incoming_parts += 1
	if incoming_parts==parts:
		foes = incoming_swarm

@rpc("authority","call_remote","unreliable_ordered",4)
func objects(bytes:PackedByteArray):
	var frame = State.decode(bytes)
	constructs = frame[2]

@rpc("authority","call_remote","unreliable_ordered",5)
func pickups(bytes:PackedByteArray,frame:int,parts:int):
	if frame!=pickup_frame:
		pickup_frame = frame
		pickup_parts = 0
		incoming_pickups = {}
	incoming_pickups.merge(State.decode(bytes)[1],true)
	pickup_parts += 1
	if pickup_parts==parts:
		drops = incoming_pickups

func send_state():
	snapshot.rpc(State.encode(heroes,{},{}),phase_time,arena.elapsed)
	swarm_frame += 1
	var keys = foes.keys()
	var parts = maxi(1,ceili(keys.size()/65.0))
	for part in parts:
		var chunk = {}
		for key in keys.slice(part*65,(part+1)*65):
			chunk[key] = foes[key]
		swarm_packet.rpc(State.encode({},chunk,{}),swarm_frame,parts)
	var coins = {}
	for k in drops:
		coins[k] = {"kind":0,"pos":drops[k].pos,"hp":drops[k].amount}
	objects.rpc(State.encode({},{},constructs))
	var drop_keys = coins.keys()
	var drop_parts = maxi(1,ceili(drop_keys.size()/65.0))
	for part in drop_parts:
		var chunk = {}
		for key in drop_keys.slice(part*65,(part+1)*65):
			chunk[key] = coins[key]
		pickups.rpc(State.encode({},chunk,{}),swarm_frame,drop_parts)

func personal():
	return heroes.get(1) if multiplayer.is_server() else my_data

func input_frame(h,id,dt):
	var held = not menu_open and not store_ui.visible and phase=="fight" and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var movement = 3 if player.rope else 2 if player.wall_running else 0 if player.is_on_floor() else 1
	var aim = -player.eye.global_basis.z
	if h.hp>0 and phase!="shop":
		if h.main!=display_gun:
			display_gun = h.main
			var idx = eco.START.find(h.main.left(6))
			if idx<0:
				idx = 3 if not eco.item(h.main).mag else 5 if h.main.begins_with("MA") else 0
			player.equip(arena,idx,h.kind,h.main.left(6))
		player.jump_speed = 9.6*sqrt(max(.1,1+.15*n(h,"BO-014")+.3*n(h,"TR-004")-.3*n(h,"TR-024")))
		player.rope_speed = 1+.15*n(h,"BO-022")-.2*n(h,"TR-044")
		player.air_control = 1+.12*n(h,"BO-023")
		player.gravity = .45 if h.timers.get("gravity",0)>0 else 1.0
		player.magnetic = n(h,"UN-009")>0
		player.wall_limit = 0 if n(h,"TR-015") else 1.6*(1+.25*n(h,"BO-021"))
		player.extra_jumps = n(h,"TR-044")
		player.dash_max = 1+2*n(h,"TR-012")-n(h,"TR-040")
		player.dash_recovery = 2*(1+.4*n(h,"TR-012"))/(1+.08*n(h,"BO-024"))
		var grounded = player.is_on_floor()
		player.loading = h.triggers[0].loading>0
		player.step(dt,h.speed,jumping)
		sound.motion(player,h.kind,dt,jumping,grounded)
		jumping = false
		if held and local_fire<=0 and h.triggers[0].loading<=0:
			player.shoot(h.main)
			local_fire = eco.item(h.main).interval
	if multiplayer.is_server():
		h.aim = aim
		h.fire = held
		if h.hp>0:
			h.pos = player.position
		h.movement = movement
	elif tick<=0:
		control.rpc_id(1,player.position,aim,held,movement)

func draw_hud(h):
	if not h:
		return
	var visible_hud = not ended and not store_ui.visible and not menu_open
	cross.visible = visible_hud and phase!="shop"
	health.visible = visible_hud and phase!="lobby"
	readout.visible = visible_hud
	ammo_label.visible = health.visible
	timer_label.visible = not ended and not store_ui.visible
	if ended:
		return
	if phase=="lobby":
		readout.text = "Команда %d / 6"%heroes.size()
		timer_label.text = "Enter  ·  Начать от 2 игроков" if multiplayer.is_server() else "Ожидание ведущего"
		return
	health.max_value = h.maxhp
	health.value = h.hp
	readout.text = "%d / %d HP"%[h.hp,h.maxhp]
	if h.shield>0:
		readout.text += "    Щит %d"%h.shield
	var gun = h.triggers[0]
	ammo_label.text = eco.title(h.main)
	if gun.loading>0:
		ammo_label.text += "   %.1f с"%gun.loading
	elif gun.mag:
		ammo_label.text += "   %d / %d"%[gun.ammo,gun.mag]
	timer_label.text = "Волна %d / %d     %02d:%02d"%[wave,wave_count(),ceili(phase_time)/60,ceili(phase_time)%60]
	if phase=="prep":
		timer_label.text += "
Enter  ·  %s     B  ·  Постройки"%("Отменить" if h.ready else "Готов")
		if h.points:
			timer_label.text += "     Esc  ·  Путь"
		if h.message:
			timer_label.text += "
"+h.message
	elif phase=="shop":
		timer_label.text = "B  ·  Лавка     Esc  ·  Путь     Enter  ·  Готов"
	else:
		if phase_time<=0:
			timer_label.text = "Добейте босса"
		for enemy in foes.values():
			if is_boss(enemy.kind):
				timer_label.text += "
%s    %d HP"%[Enemy.entry(enemy.kind)[0] if enemy.kind>=8 else Kit.ENEMIES[enemy.kind],ceili(enemy.hp)]
		if h.hp<=0:
			timer_label.text += "
До конца волны" if arena.is_spiral else "
Ждите помощи напарника"
		elif player.status:
			timer_label.text += "
"+player.status
		if 0 in h.skills and h.deploy>0:
			ammo_label.text += "
Q   %d с"%ceili(h.deploy)
		if h.main.begins_with("ME-003"):
			ammo_label.text += "
ПКМ   %d с"%max(0,ceili(h.hook))
		if n(h,"UN-006"):
			var nearby = 0
			for e in foes.values():
				if e.pos.distance_to(h.pos)<15:
					nearby += 1
			readout.text += "

Радар 15 м    %d"%nearby
	if not menu_open:
		return
	paths_panel.visible = h.points>0 and phase in ["prep","shop"]
	details.text = "Осколки %d    Генокод %d    Любовь %d
Вклад %d    Оружие %d/%d"%[h.fund,h.dna,h.love,h.score,h.gear.size(),h.slots]
	if phase=="fight":
		details.text += "
Бой продолжается"
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	for i in SKILLS.size():
		skill_buttons[i].disabled = ended or h.points<=0 or i in h.skills
		skill_buttons[i].text = ("✓  " if i in h.skills else "")+SKILLS[i]

@rpc("any_peer","reliable")
func grapple(aim:Vector3):
	var id = max(1,multiplayer.get_remote_sender_id())
	if not multiplayer.is_server() or not heroes.has(id) or not aim.is_finite() or phase not in ["fight","prep"]:
		return
	var h = heroes[id]
	if h.hp<=0 or h.hook>0 or not h.main.begins_with("ME-003"):
		return
	var origin = h.pos+Vector3.UP*1.55
	var tier = eco.rank(h.main)
	var length = [0,10,15,20,25,30,40,50][tier]
	var dir = aim.normalized()
	var hit = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin,origin+dir*length,1,[player.get_rid()]))
	var best = origin.distance_to(hit.position) if hit else length
	var target = -1
	var team = false
	for group in [foes,heroes]:
		for k in group:
			if group==heroes and k==id:
				continue
			var delta = group[k].pos-origin+(Vector3.UP if group==heroes else Vector3.ZERO)
			if delta.dot(dir)>0 and delta.cross(dir).length()<.9 and delta.length()<best:
				best = delta.length()
				target = k
				team = group==heroes
	if target<0 and not hit:
		return
	broadcast_sound("hook",origin,id)
	h.hook = (8.0 if tier==1 else 6.0)/(1+int(tier>=4)+n(h,"UN-027"))
	if target<0:
		drag_peer(id,hit.position+hit.normal*.7)
	elif team:
		drag_peer(target,h.pos)
		if n(h,"UN-024") and cooldown(h,"save",20):
			heal(h,15)
			heal(heroes[target],15)
	elif foes[target].kind in [2,6,7]:
		drag_peer(id,foes[target].pos)
	else:
		foes[target].pos = origin+dir
		if tier>=5:
			foes[target].stun = 1
		if tier>=3:
			hurt(target,eco.scale(h,h.main)*.5,id)

func drag_peer(id,pos):
	if id==1:
		drag(pos)
	else:
		drag.rpc_id(id,pos)

@rpc("authority","reliable")
func drag(pos:Vector3):
	player.rope = []
	player.drag_goal = pos
	player.drag_time = 2.5

func _process(_dt):
	if benchmark:
		benchmark.measure(self)

func _physics_process(dt):
	if not playing or ended:
		return
	advance_bolts(dt)
	arena.advance(dt)
	animate_sparks(dt)
	tracer_time -= dt
	if tracer_time<=0:
		tracer.hide()
	var id = multiplayer.get_unique_id()
	var h = personal()
	tick -= dt
	note_time -= dt
	damage_note.visible = note_time>0
	damage_edge.modulate.a = move_toward(damage_edge.modulate.a,0,dt*1.65)
	if h and h.has("shield"):
		if phase=="fight" and previous_hp>=0:
			if h.hp<previous_hp:
				damage_edge.color = Color("fc3742")
				damage_edge.modulate.a = clampf(.54+(previous_hp-h.hp)*.016,.54,.88)
			elif h.shield<previous_shield:
				damage_edge.color = Color("70c4ff")
				damage_edge.modulate.a = .5
		previous_hp = h.hp
		previous_shield = h.shield
	private_tick -= dt
	local_fire -= dt
	if h and h.hits!=last_hits:
		last_hits = h.hits
		hud_flash = .12
		sound.cue("hit",null,-16)
	hud_flash -= dt
	cross.text = "×" if hud_flash>0 else "+"
	cross.modulate = Arena.GOLD if hud_flash>0 else Color.WHITE
	if benchmark:
		benchmark.drive(self,h,dt)
	elif h:
		input_frame(h,id,dt)
	if multiplayer.is_server():
		update_phase(dt)
		if network and tick<=0 and not ended:
			send_state()
			if private_tick<=0:
				for peer in heroes:
					send_profile(peer)
				private_tick = .25
	if tick<=0:
		tick = .05
		draw_hud(h)
		if fps_label.visible:
			fps_label.text = "%d FPS    •    Враги %d    •    Вызовы отрисовки %d"%[Engine.get_frames_per_second(),foes.size(),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
		store_ui.update(h)
	sync_models(foes,visuals,0,dt)
	sync_models(heroes,avatars,1,dt)
	sync_models(constructs,machines,2,dt)
	sync_models(drops,coins,3,dt)
	if test and wave and h and OS.is_debug_build():
		run_checks(id,h)

func sync_models(data,models,category,dt):
	for key in models.keys():
		if not data.has(key):
			if category==0 and phase=="fight":
				shatter(models[key].position)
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
		var offset = item.pos-model.position
		if category<2:
			Models.animate(model,category,item.kind,Time.get_ticks_msec()*.001+key%23,offset.length_squared()>.002)
			if category==1 and offset.x*offset.x+offset.z*offset.z>.001:
				model.rotation.y = atan2(-offset.x,-offset.z)
		model.position = model.position.lerp(item.pos,min(1.0,dt*22))
		if category==1:
			model.visible = item.hp>0
		elif category==0:
			if item.hp<model.get_meta("last_hp",item.hp):
				model.rotation.x = -.24
			model.set_meta("last_hp",item.hp)
			var until = item.get("timer",1.0)
			var windup = item.kind>=5 and until>0 and until<.65
			model.rotation.x = move_toward(model.rotation.x,.34 if windup else 0,dt*1.8)
			var heading = offset if offset.length_squared()>.0004 else player.position-model.position
			model.rotation.y = lerp_angle(model.rotation.y,atan2(heading.x,heading.z),minf(1,dt*14))
		else:
			model.rotate_y(dt*2)

func end_check():
	set_physics_process(false)
	await get_tree().create_timer(.12).timeout
	sound.silence()
	await get_tree().create_timer(.2).timeout
	get_tree().quit()

func run_checks(id,h):
	if test=="smoke":
		test = ""
		if not preload("res://tests.gd").run(self,h):
			get_tree().quit(1)
			return
		print("PASS smoke")
		end_check()
	elif test=="client" and heroes.size()==6:
		assert(id!=1 and h.kind==test_slot%5 and arena.is_spiral)
		player.position.x = test_slot
		if phase=="fight" and wave==1 and test_slot==5 and not deployed_in_test:
			deployed_in_test = true
			deploy.rpc_id(1)
		if phase=="shop" and not deployed_shop:
			deployed_shop = true
			assert(h.award>0 and store_ui.visible)
			request("buy",0)
			request("merge",0)
			request("train",0)
			request("buy",1)
			request("ready")
		if wave==2 and phase=="prep" and not built_test:
			built_test = true
			assert(h.stats[0]==1 and h.build.size()==1)
			request("place")
			request("ready")
	elif test=="host" and heroes.size()==6:
		if wave==1 and phase=="fight" and foes.size() and constructs.size()==1:
			var slots = {}
			for member in heroes.values():
				slots[roundi(member.pos.x)] = true
			if slots.size()==6 and slots.has(5) and slots.has(3) and slots.has(1) and not slots.has(-2) and not slots.has(-4):
				for member in heroes.values():
					member.fund = 800
					member.dna = 20
					member.score = 1
				drop_loot(Vector3(-16,1,16),120)
				foes.clear()
				reinforcements_enabled = false
				end_wave()
				order("ready",0)
		elif wave==2 and phase=="prep" and not built_test:
			built_test = true
			order("ready",0)
		elif wave==2 and phase=="fight" and not roster_ready and foes.size():
			roster_ready = true
			for member_id in heroes:
				var user = heroes[member_id]
				if member_id!=1:
					assert(user.main=="FI-0112" and user.stats[0]==1 and user.fund<800 and user.build.size()==1)
				else:
					assert(user.fund==814 and user.stats[0]==0)
			assert(constructs.values().filter(func(d):return d.kind==2).size()==5)
			await get_tree().create_timer(.45).timeout
			test_done.rpc()
			print("PASS host")
			await get_tree().create_timer(.6).timeout
			end_check()

@rpc("authority","reliable")
func test_done():
	if OS.is_debug_build() and test=="client":
		print("clients ",heroes.size()," avatars ",avatars.size()," structures ",machines.size()," wave ",wave)
		if heroes.size()!=6 or avatars.size()!=5 or constructs.values().filter(func(d):return d.kind==2).size()!=5 or wave!=2:
			get_tree().quit(1)
			return
		print("PASS client ",test_slot)
		test = ""
		end_check()

func spiral_spawn(alive,dt):
	if not reinforcements_enabled or phase_time<=0:
		return
	spawn_timer -= dt
	if spawn_timer>0:
		return
	var caps = Enemy.limits(wave,difficulty,heroes.size())
	var counts = [0,0,0,0]
	for e in foes.values():
		if e.kind>=Enemy.FIRST:
			counts[Enemy.entry(e.kind)[1]] += 1
	var batch = 10
	for n in batch:
		var categories = []
		for category in 4:
			if counts[category]<caps[category] and (category!=3 or mini_spawned<caps[3]):
				categories.append(category)
		if categories.is_empty():
			break
		# Fill rare slots first, then sample the remaining deficits.
		var category = categories.back() if spawn_index%5==0 else categories.pick_random()
		var kind = Enemy.pick(category,wave)
		var site = spawn_site(alive,kind)
		spawn_index += 1
		if kind<0 or site==null:
			continue
		spawn(kind,site)
		counts[category] += 1
		if category==3:
			mini_spawned += 1
	var intensity = (1+.25*(wave-1))*Enemy.COUNT[difficulty]*Enemy.party(heroes.size())*(1.25 if wave>=5 else 1.)
	spawn_timer = maxf(.18,1.8/intensity)

func ground_route(enemy,goal,speed,dt,can_pad):
	if enemy.has("launch_target"):
		var t = enemy.get("launch_t",0.)+dt
		enemy.launch_t = t
		var point = enemy.launch_origin.lerp(enemy.launch_target,clampf(t/2.4,0,1))+Vector3.UP*(11*t*(2.4-t))
		if t>=2.4:
			enemy.pos = enemy.launch_target
			enemy.erase("launch_target")
			enemy.route_time = 0.
		else:
			if visible_from(enemy.pos,point):
				enemy.pos = point
			else:
				enemy.pos = enemy.launch_origin
				enemy.erase("launch_target")
				enemy.pad_cool = 5.
		return
	enemy.pad_cool = maxf(0,enemy.get("pad_cool",0.)-dt)
	if can_pad and enemy.pad_cool<=0:
		for pad in arena.pad_links:
			if absf(enemy.pos.y-pad[0].y-.85)<1. and pad[1].distance_to(goal)+5<pad[0].distance_to(goal):
				var origin = pad[0]+Vector3.UP*.85
				if enemy.pos.distance_to(origin)<2.:
					enemy.launch_origin = enemy.pos
					enemy.launch_target = pad[1]+Vector3.UP*.85
					enemy.launch_t = 0.
					return
				if enemy.pos.distance_to(origin)<7.:
					pursue(enemy,origin,speed*dt)
					return
	var graph = arena.graph
	var from = graph.get_closest_point(enemy.pos)
	var to = graph.get_closest_point(goal)
	enemy.route_time = enemy.get("route_time",0.)-dt
	if enemy.route_time<=0 and (enemy.get("route_goal",-1)!=to or not enemy.get("route",[]).size()):
		enemy.route_time = .65
		enemy.route_goal = to
		enemy.route = [] if from==to else Array(graph.get_point_path(from,to))
		if enemy.route.size() and enemy.pos.distance_to(enemy.route[0])<1.:
			enemy.route.pop_front()
	var route = enemy.get("route",[])
	if route.size():
		var next = route[0]
		var next_pos = enemy.pos.move_toward(next,speed*dt)
		if visible_from(enemy.pos,next_pos):
			enemy.pos = next_pos
		else:
			enemy.route_time = 0.
		if enemy.pos.distance_to(next)<.12:
			route.pop_front()
	elif from==to and absf(goal.y-graph.get_point_position(to).y)<1.7:
		# Stay on a supported surface; never chase into a vertical gap.
		var next = enemy.pos.move_toward(Vector3(goal.x,enemy.pos.y,goal.z),speed*dt)
		var ground = PhysicsRayQueryParameters3D.create(next,next-Vector3.UP*2.,1,[player.get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(ground).is_empty() and visible_from(enemy.pos,next):
			enemy.pos = next

func launch_bolt(key,enemy,victim,power):
	var origin = enemy.pos
	var dir = (victim.pos+Vector3.UP*.95-origin).normalized()
	if dir.is_zero_approx():
		return
	bolt_id += 1
	var speed = 13. if enemy.kind==14 else 10.
	if network:
		bolt_visual.rpc(bolt_id,origin,dir*speed)
	else:
		bolt_visual(bolt_id,origin,dir*speed)
	bolts[bolt_id].source = key
	bolts[bolt_id].kind = enemy.kind
	bolts[bolt_id].power = power

@rpc("authority","call_local","reliable")
func bolt_visual(id:int,pos:Vector3,velocity:Vector3):
	if not playing or ended:
		return
	var mesh = arena.brick(self,pos,Vector3(.17,.17,.62),Color("ff703b"))
	bolt_material.albedo_color = Color("ff703b")
	bolt_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material_override = bolt_material
	mesh.look_at(pos+velocity,Vector3.RIGHT if absf(velocity.normalized().y)>.98 else Vector3.UP)
	bolts[id] = {"mesh":mesh,"velocity":velocity,"life":3.0}

@rpc("authority","call_local","reliable")
func remove_bolt(id:int):
	if bolts.has(id):
		bolts[id].mesh.queue_free()
		bolts.erase(id)

func clear_bolts():
	for id in bolts.keys():
		remove_bolt(id)

func advance_bolts(dt):
	for id in bolts.keys():
		var b = bolts[id]
		var start = b.mesh.position
		var next = start+b.velocity*dt
		b.life -= dt
		var ray = PhysicsRayQueryParameters3D.create(start,next,1,[player.get_rid()])
		var wall = get_world_3d().direct_space_state.intersect_ray(ray)
		if wall:
			next = wall.position
		var target = 0
		var nearest = INF
		if multiplayer.is_server() and b.has("source"):
			for peer in heroes:
				var h = heroes[peer]
				if h.hp<=0:
					continue
				var feet = h.pos+Vector3.UP*.38
				var points = Geometry3D.get_closest_points_between_segments(start,next,feet,feet+Vector3.UP*1.04)
				var dist = start.distance_squared_to(points[0])
				if points[0].distance_squared_to(points[1])<.17 and dist<nearest and visible_from(start,points[1]):
					nearest = dist
					target = peer
			if target:
				var source = {"weak":0,"attack_damage":b.power,"stun":0.0}
				impact(heroes[target],target,b.kind,b.source,source)
		if target or wall or b.life<=0:
			if network and multiplayer.is_server():
				remove_bolt.rpc(id)
			else:
				remove_bolt(id)
		else:
			b.mesh.position = next

func mechanical_tick(key,e,victim,alive,dt):
	var kind = e.kind
	var spec = Enemy.entry(kind)
	var goal = victim.pos+Vector3.UP*.85
	var distance = e.pos.distance_to(goal)
	var speed = spec[5]*(1+.02*(wave-1))*(.65 if e.frost>0 else 1.)
	e.timer -= dt
	e.special = e.get("special",0.)-dt
	# A phase drone commits to a vertical traversal, never shoots inside a slab.
	if kind==14:
		if not e.has("phase_target") and goal.y-e.pos.y>1.5:
			var probe = PhysicsRayQueryParameters3D.create(e.pos,e.pos+Vector3.UP*2.,1,[player.get_rid()])
			probe.hit_from_inside = true
			var obstruction = get_world_3d().direct_space_state.intersect_ray(probe)
			if obstruction and obstruction.rid in arena.phase_slabs:
				e.phase_target = goal.y
				e.phase_wait = .45
				broadcast_sound("call6",e.pos,0,-6,350)
		if e.has("phase_target"):
			e.phase_wait -= dt
			if e.phase_wait<=0:
				var next = e.pos+Vector3.UP*minf(maxf(0.,e.phase_target-e.pos.y),speed*dt)
				var exclude = arena.phase_slabs.duplicate()
				exclude.append(player.get_rid())
				var ray = PhysicsRayQueryParameters3D.create(e.pos,next,1,exclude)
				if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
					e.pos = next
				else:
					e.phase_target = e.pos.y
				if e.pos.y>=e.phase_target-.01:
					e.erase("phase_target")
					e.erase("phase_wait")
			return
	var sight = visible_from(e.pos,goal)
	if kind==15:
		if e.has("blast"):
			e.blast -= dt
			if e.blast<=0:
				for h in alive:
					if h.pos.distance_to(e.pos)<4 and visible_from(e.pos,h.pos+Vector3.UP):
						impact(h,heroes.find_key(h),kind,key)
				foes.erase(key)
			return
		if distance<2.8 and sight:
			e.blast = 1.5
			if network:
				blast_marker.rpc(e.pos-Vector3.UP*.85,4.,1.5)
			else:
				blast_marker(e.pos-Vector3.UP*.85,4.,1.5)
			broadcast_sound("call7",e.pos,0,-4,300)
			return
	if kind==17 and e.has("shell"):
		e.shell_time -= dt
		if e.shell_time<=0:
			for h in alive:
				if absf(h.pos.y-e.shell.y)<2. and h.pos.distance_to(e.shell)<6 and visible_from(e.shell+Vector3.UP*.6,h.pos+Vector3.UP):
					impact(h,heroes.find_key(h),kind,key)
			e.erase("shell")
		return
	if kind==17 and e.timer<=0 and distance<32:
		e.shell = victim.pos
		e.shell_time = 2.
		if network:
			blast_marker.rpc(e.shell,6.,2.)
		else:
			blast_marker(e.shell,6.,2.)
		e.timer = Enemy.interval(kind,wave)+2.
		broadcast_sound("call7",e.pos,0,-4,300)
		return
	if kind==11 and e.special<=0 and distance<12:
		e.special = 5.
	if kind==11 and e.special>4.5:
		speed *= 1.8
	if kind==16:
		# Follow allies rather than attacking; reduction is applied in hurt().
		var closest = INF
		for other in foes.values():
			if other!=e and other.kind!=16 and other.pos.distance_squared_to(e.pos)<closest:
				closest = other.pos.distance_squared_to(e.pos)
				goal = other.pos+Vector3.UP*2
		distance = e.pos.distance_to(goal)
	if kind in [9,12,14]:
		var range_max = 22. if kind==12 else 16.
		if sight and distance<range_max and e.timer<=0:
			e.timer = Enemy.interval(kind,wave)
			e.attack_damage = enemy_damage(kind)
			if kind==14 and e.special<=0:
				e.special = 8.
				e.attack_damage = 25*Enemy.DAMAGE[difficulty]*(1+.1*(wave-1))
			elif kind==14:
				e.attack_damage *= 3.
			launch_bolt(key,e,victim,e.attack_damage)
			e.erase("attack_damage")
			broadcast_sound("auto",e.pos,0,-14,150)
		if sight and distance<range_max and distance>(15. if kind==12 else 10.):
			return
		if sight and distance< (10. if kind!=12 else 15.) and spec[8] in ["fly","phase"]:
			goal = e.pos+(e.pos-goal).normalized()*5
	if kind in [8,10,11,13] and distance<1.8 and sight and e.timer<=0:
		e.timer = Enemy.interval(kind,wave)
		impact(victim,heroes.find_key(victim),kind,key)
		if kind==13 and victim.hp>0:
			drag_peer(heroes.find_key(victim),victim.pos+(victim.pos-e.pos).normalized()*3)
		return
	if spec[8] in ["fly","phase"]:
		if kind==16 and distance<3.:
			return

		pursue(e,goal,speed*dt)
	else:
		ground_route(e,goal,speed,dt,spec[8]=="pad")


@rpc("authority","call_local","reliable")
func blast_marker(pos:Vector3,radius:float,duration:float):
	var mark = MeshInstance3D.new()
	var ring = TorusMesh.new()
	ring.inner_radius = radius-.12
	ring.outer_radius = radius
	ring.rings = 24
	ring.ring_segments = 6
	mark.mesh = ring
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color("ff532f")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mark.material_override = mat
	add_child(mark)
	mark.position = pos+Vector3.UP*.09
	get_tree().create_timer(duration).timeout.connect(mark.queue_free)
