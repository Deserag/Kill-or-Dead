extends RefCounted
const Arena = preload("res://arena.gd")
const Models = preload("res://models.gd")
const State = preload("res://state.gd")

static func run(g,h):
	var player = g.player
	var arena = g.arena
	var eco = g.eco
	var original = h.duplicate(true)
	for index in [1,2]:
		var sample = Arena.new()
		g.add_child(sample)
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
		g.add_child(model)
		Models.populate(arena,model,1,kind)
		model.free()
	assert(eco.db.size()==305)
	var pairs = 0
	var tested = 0
	var built = 0
	for tag in eco.db:
		var row = eco.db[tag]
		for rank in range(row.first,row.last+1):
			var code = tag+str(rank)
			assert(eco.desc(code).length()>0 and eco.cost(code)>0)
			var user = original.duplicate(true)
			user.fund = 100000
			user.offers = [code,code]
			user.bag = [eco.key("ME-001") if tag!="ME-001" else eco.key("FI-002")]
			user.paid = [0]
			eco.rebuild(user)
			var funds = user.fund
			eco.purchase(user,0)
			assert(code in user.bag and user.fund==funds-eco.cost(code),tag)
			if rank<row.last:
				eco.purchase(user,1)
				assert(user.bag.count(code)==2)
				var money = user.fund
				eco.upgrade(user,1)
				assert(user.bag.size()==2 and user.bag[1]==tag+str(rank+1) and user.fund==money)
				pairs += 1
			else:
				var prior = user.bag.duplicate()
				eco.upgrade(user,1)
				assert(user.bag==prior)
			if rank==row.first:
				g.heroes[1] = user
				user.bag[1] = code
				eco.rebuild(user)
				g.phase = "fight"
				g.spawn(0,user.pos+Vector3(0,1.55,-1.7))
				if row.weapon:
					user.main = code
					eco.rebuild(user)
					var w = user.triggers[0]
					g.fire_weapon(1,user,w,Vector3.FORWARD,true)
					assert(user.hits>0 and w.wait>0,tag)
					if w.mag>0:
						assert(w.ammo==w.mag-1)
						w.ammo = 1
						g.fire_weapon(1,user,w,Vector3.FORWARD,true)
						assert(w.loading>0)
						g.weapons_tick(user,1,w.loading+.1)
						assert(w.ammo==w.mag)
					tested += 1
				elif tag.begins_with("ST"):
					g.phase = "prep"
					g.place(1)
					assert(g.constructs.size()==1)
					g.update_devices(.1)
					g.constructs.clear()
					built += 1
				else:
					g.maintain(user,1,.1)
					g.strike(user,0)
				g.foes.clear()
				g.constructs.clear()
				g.drops.clear()
	assert(pairs==383 and tested==70 and built==25)
	print("PASS catalog 305, upgrades ",pairs,", attacks ",tested,", devices ",built)
	for players in range(1,7):
		var scores = {}
		for i in players:
			scores[i] = {"score":0,"fund":0}
		for left in range(1001):
			for i in scores:
				scores[i].score = (i*17+left)%13 if left%5 else 0
			eco.distribute(scores,left)
			var total = 0
			for i in scores:
				total += scores[i].award
			assert(total==floori(7.0*left/10))
	print("PASS payouts 6006")
	g.heroes[1] = original.duplicate(true)
	h = g.heroes[1]
	h.fund = 1000
	h.offers = [eco.key("EC-001"),eco.key("DF-001")]
	eco.purchase(h,0)
	eco.purchase(h,1)
	assert(h.bag.count("DF-0010")==2 and not h.counts.has("EC-001"))
	eco.upgrade(h,1)
	g.strike(h,0)
	assert(h.hp==100)
	h.hit = 0
	g.strike(h,0)
	assert(h.hp<100)
	h.bag.append("DF-0020")
	for i in 5:
		h.bag.append("MO-0012")
	eco.rebuild(h)
	h.hit = 0
	var life = h.hp
	g.strike(h,5)
	assert(h.hp==life)
	g.spawn(0,h.pos+Vector3.FORWARD)
	g.ammo_effects(1,g.serial)
	assert(g.foes[g.serial].burn>0)
	g.foes.clear()
	g.heroes[1] = original.duplicate(true)
	h = g.heroes[1]
	g.phase = "prep"
	g.order("ready",0)
	g.update_phase(.01)
	assert(g.phase=="fight")
	g.deploy()
	assert(g.constructs.size()==1)
	g.constructs.clear()
	g.drop_loot(h.pos,25)
	g.collect()
	assert(h.fund==120)
	g.drop_loot(Vector3(15,1,1),101)
	g.remaining = 0
	g.simulate(.01)
	assert(g.phase=="shop" and h.award==70 and h.fund==190)
	g.store_ui.update(h)
	var first = g.store_ui.content.get_child(0).get_child(0)
	first.pressed.emit()
	assert(h.bag.size()==2)
	g.store_ui.change(1)
	g.store_ui.update(h)
	g.order("merge",0)
	assert(h.main=="FI-0112")
	h.dna = 20
	g.order("train",0)
	assert(h.stats[0]==1 and h.dna==10)
	g.order("path",4)
	assert(4 in h.skills)
	for i in 4:
		g.store_ui.change(i)
		g.store_ui.update(h)
	g.order("ready",0)
	g.update_phase(.01)
	assert(g.phase=="prep" and g.wave==2)
	var bosses = []
	h.bag.append("FI-0104")
	eco.rebuild(h)
	for wave in range(2,6):
		g.order("ready",0)
		g.update_phase(.01)
		assert(g.phase=="fight")
		for step in 4800:
			if g.phase!="fight":
				break
			if g.foes:
				var e = g.foes.values()[0]
				if e.kind>=6 and not e.kind in bosses:
					bosses.append(e.kind)
				h.fire = true
				h.aim = (e.pos-h.pos-Vector3.UP*1.55).normalized()
			g.update_phase(.025)
		if wave<5:
			assert(g.phase=="shop")
			g.order("ready",0)
			g.update_phase(.01)
	assert(g.ended and h.hp>0 and bosses==[6,7])
	print("PASS shop, shields, compounds, bosses, complete run")
	return true
static func layout(g,h):
	g.get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	await g.get_tree().process_frame
	var rect = g.get_viewport().get_visible_rect()
	var box = g.hero.get_parent()
	print("Layout menu ",box.get_combined_minimum_size()," viewport ",rect.size)
	assert(box.get_combined_minimum_size().y<=648)
	g.start(0)
	g.end_wave()
	h = g.personal()
	for i in 4:
		g.store_ui.change(i)
		g.store_ui.update(h)
		await g.get_tree().process_frame
		await g.get_tree().process_frame
		var size = g.store_ui.get_combined_minimum_size()
		print("Layout ",i," ",size," at ",g.store_ui.position)
		assert(size.x<=1152 and size.y<=648)
		assert(g.store_ui.position.x>=0 and g.store_ui.position.y>=0)
	print("PASS layout")
	g.end_check()

static func load_test(g):
	g.start(0)
	g.start_fight()
	for i in range(2,7):
		g.add_hero(i,i%5,i%8,i%5)
	for id in g.heroes:
		var h = g.heroes[id]
		h.bag.append_array(["FI-0012","FI-0112","ME-0022","ST-0011","ST-0021","MO-0012","MO-0012","MO-0012","MO-0012","MO-0012"])
		g.eco.rebuild(h)
		h.hp = 15000
		h.maxhp = 15000
		h.timers.input = 100
		h.fire = true
		g.phase = "prep"
		for i in 2:
			h.selected = i
			g.place(id)
		g.phase = "fight"
	var start = Time.get_ticks_msec()
	for cycle in 600:
		while g.foes.size()<48:
			g.spawn(cycle%6,Vector3(randf_range(-15,15),2,randf_range(-14,4)))
		for h in g.heroes.values():
			h.aim = (g.foes.values()[0].pos-h.pos-Vector3.UP).normalized()
		g.simulate(1.0/60)
		if cycle%3==0:
			var bytes = State.encode(g.heroes,g.foes,{})
			assert(bytes.size()<1200 and State.decode(bytes)[0].size()==6)
	assert(g.constructs.size()>=12)
	print("PASS load 600 ticks, six players, 24 weapons, 48 foes, 12 towers in ",Time.get_ticks_msec()-start," ms")
	g.end_check()

# Drive actual button signals and physical hotkeys on the default loadout.
static func tap(key):
	var event = InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()

static func playthrough(g):
	await g.get_tree().process_frame
	var menu = g.hero.get_parent()
	for node in menu.get_children():
		if node is Button and node.text=="Одиночный забег":
			node.pressed.emit()
			break
	assert(g.playing and g.phase=="prep")
	await g.get_tree().process_frame
	tap(KEY_ENTER)
	await g.get_tree().physics_frame
	await g.get_tree().physics_frame
	assert(g.phase=="fight")
	var h = g.personal()
	tap(KEY_Q)
	assert(g.constructs.size()==1)
	var mouse = InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	Input.parse_input_event(mouse)
	Input.flush_buffered_events()
	for frame in 2000:
		if g.phase=="shop":
			break
		if g.foes:
			var target = g.foes.values()[0].pos
			var dir = (target-g.player.eye.global_position).normalized()
			g.player.rotation.y = atan2(-dir.x,-dir.z)
			g.player.eye.rotation.x = asin(dir.y)
		await g.get_tree().physics_frame
	assert(g.phase=="shop" and g.store_ui.visible and h.kills>=8)
	mouse.pressed = false
	Input.parse_input_event(mouse)
	Input.flush_buffered_events()
	await g.get_tree().process_frame
	g.store_ui.update(h)
	g.store_ui.content.get_child(0).get_child(0).pressed.emit()
	assert(h.gear.size()==2)
	g.store_ui.buttons[1].pressed.emit()
	g.store_ui.update(h)
	for child in g.store_ui.content.get_child(0).get_children():
		if child.text.begins_with("Улучшить"):
			child.pressed.emit()
			break
	assert(h.main=="FI-0112")
	tap(KEY_ENTER)
	await g.get_tree().physics_frame
	await g.get_tree().physics_frame
	assert(g.phase=="prep" and not g.store_ui.visible)
	tap(KEY_ESCAPE)
	assert(g.panel.visible)
	OS.set_environment("KOD_RESTART_TEST","1")
	g.panel.get_child(0).get_child(-1).pressed.emit()

static func restore(g):
	var slot = "user://test-%d.dat"%OS.get_process_id()
	g.map_choice.select(2)
	g.wave = 4
	g.add_hero(1,3,8,2)
	g.heroes[1].fund = 437
	g.heroes[1].dna = 92
	assert(g.Checkpoint.save_run(g.snapshot_run(),slot))
	var saved = g.Checkpoint.read_run(slot)
	assert(saved and saved.hero==g.heroes[1])
	var f = FileAccess.open(slot,FileAccess.WRITE)
	f.store_32(3)
	f.close()
	assert(g.Checkpoint.read_run(slot).is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))
	g.heroes.clear()
	g.resume_run(saved)
	assert(g.wave==4 and g.phase=="prep" and g.map_choice.selected==2)
	assert(g.heroes[1].fund==437 and g.heroes[1].dna==92 and g.heroes[1].gun==8)
	var unique = {}
	for stream in g.sound.bank.values():
		var bytes = stream.data
		assert(bytes.size()>2048 and stream.mix_rate==16000)
		if stream.loop_mode:
			assert(stream.loop_end==bytes.size()/2)
		var peak = 0
		for i in range(0,bytes.size(),2):
			peak = maxi(peak,absi(bytes.decode_s16(i)))
		assert(peak>1000 and peak<32767)
		unique[hash(bytes)] = true
	assert(unique.size()==g.sound.bank.size() and unique.size()==54)
	for k in 9:
		g.player.equip(g.arena,k,k%5)
	for k in 8:
		var mob = Node3D.new()
		g.add_child(mob)
		Models.populate(g.arena,mob,0,k)
		Models.animate(mob,0,k,1.0,true)
		assert(mob.get_child_count()==3)
		mob.free()
	print("PASS restore, 54 PCM streams, 9 weapons, 8 enemies")
	g.end_check()
