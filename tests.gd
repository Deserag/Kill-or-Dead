extends RefCounted
const Arena = preload("res://arena.gd")
const Models = preload("res://models.gd")
const State = preload("res://state.gd")

static func run(g,h):
	var player = g.player
	var arena = g.arena
	var eco = g.eco
	var original = h.duplicate(true)
	var probe = h.duplicate(true)
	probe.bag.append_array(["FI-0012","CU-0021"])
	eco.rebuild(probe)
	assert(probe.triggers.size()>=2 and probe.counts.has("CU-002"))
	probe.fire = false
	probe.aim = Vector3.FORWARD
	g.spawn(0,probe.pos+Vector3(1.7,1.55,0))
	g.weapons_tick(probe,1,.1)
	for t in probe.triggers:
		assert(t.seq==0)
	probe.fire = true
	g.weapons_tick(probe,1,.1)
	for t in probe.triggers:
		assert(t.seq==1)
	assert(probe.hits==0)
	g.foes.clear()
	print("PASS manual fire, secondary slots and CU-002")
	for index in [1,2]:
		var sample = Arena.new()
		g.add_child(sample)
		sample.build(index)
		assert(sample.ropes.size()>=3 and (index!=1 or sample.graph.get_point_count()>10))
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
	for i in g.MAX_FOES:
		mob[i] = {"pos":Vector3(-42.75,22,41),"hp":5100,"kind":i%8}
	for i in 12:
		devices[i] = mob[i]
	var frame = State.encode(team,mob,devices)
	var groups = State.decode(frame)
	assert(frame.size()<1200 and groups[1][55].pos==mob[55].pos and groups[0][5].loot==team[5].loot and groups[2].size()==12)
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
	g.reinforcements_enabled = false
	g.update_phase(.01)
	assert(g.phase=="fight" and g.phase_time>24)
	g.spawn(6,Vector3(0,4,-15))
	g.phase_time = .01
	g.update_phase(.02)
	assert(g.phase=="fight" and g.phase_time==0)
	g.foes.clear()
	g.update_phase(.02)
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
			var progress = fmod(step*.025*6.8,84.0)
			h.pos = Vector3(-2.5 if progress<42 else 2.5,.05,absf(progress-42)-21)
			if g.foes and h.deploy<=0:
				g.deploy()
			if g.foes:
				var origin = h.pos+Vector3.UP*1.55
				var best = INF
				h.fire = false
				for e in g.foes.values():
					if e.kind>=6 and not e.kind in bosses:
						bosses.append(e.kind)
					var distance = e.pos.distance_squared_to(origin)
					if distance<best and g.visible_from(origin,e.pos):
						best = distance
						h.fire = true
						h.aim = (e.pos-origin).normalized()
			g.update_phase(.025)
		print("wave ",wave," hp ",h.hp," kills ",h.kills," phase ",g.phase)
		if wave<5:
			assert(g.phase=="shop")
			while h.dna>=eco.tuition(h.spent[3]):
				g.order("train",3)
			if wave<4:
				g.order("path",[1,3][wave-2])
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
	g.draw_hud(g.personal())
	await g.get_tree().process_frame
	assert(g.readout.get_rect().end.x < g.timer_label.position.x)
	assert(g.timer_label.get_rect().end.x < g.ammo_label.position.x)
	assert(g.ammo_label.get_rect().end.x <= rect.size.x)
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
	assert(g.pages.home.visible and not g.pages.solo.visible)
	g.pages.home.get_child(1).pressed.emit()
	var menu = g.hero.get_parent()
	assert(menu.visible)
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
	if g.arena.is_spiral:
		# This test exercises interaction, not the full 90-second balance target.
		h.hp = 10000
		h.maxhp = 10000
		g.phase_time = 45
	var clock = g.phase_time
	tap(KEY_TAB)
	tap(KEY_B)
	await g.get_tree().physics_frame
	assert(not g.menu_open and not g.store_ui.visible and g.phase_time<clock)
	tap(KEY_ESCAPE)
	clock = g.phase_time
	await g.get_tree().physics_frame
	assert(g.menu_open and g.phase_time<clock)
	tap(KEY_ESCAPE)
	tap(KEY_Q)
	assert(g.constructs.size()==1)
	var mouse = InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	Input.parse_input_event(mouse)
	Input.flush_buffered_events()
	var keys_down = {}
	for frame in 3150:
		if g.phase=="shop":
			break
		if g.foes:
			var origin = g.player.eye.global_position
			var target = g.foes.values()[0].pos
			var best = INF
			for enemy in g.foes.values():
				var distance = enemy.pos.distance_squared_to(origin)
				if distance<best and g.visible_from(origin,enemy.pos):
					target = enemy.pos
					best = distance
			if h.deploy<=0:
				tap(KEY_Q)
			var dir = (target-origin).normalized()
			g.player.rotation.y = atan2(-dir.x,-dir.z)
			g.player.eye.rotation.x = asin(dir.y)
			var progress = fmod(frame/60.0*6.8+10,76.0)
			var waypoint = Vector3(-2.5 if progress<38 else 2.5,0,absf(progress-38)-19)
			if g.arena.is_spiral:
				waypoint = Vector3(-5 if progress<38 else 5,0,clampf(absf(progress-38)-19,5,15))
			var walk = g.player.basis.inverse()*(waypoint-g.player.position)
			var desired = {KEY_W:walk.z<-.15, KEY_S:walk.z>.15, KEY_A:walk.x<-.15, KEY_D:walk.x>.15}
			for key in desired:
				if desired[key]!=keys_down.get(key,false):
					var press = InputEventKey.new()
					press.physical_keycode = key
					press.pressed = desired[key]
					Input.parse_input_event(press)
			keys_down = desired
			Input.flush_buffered_events()
		await g.get_tree().physics_frame
	for key in keys_down:
		var release = InputEventKey.new()
		release.physical_keycode = key
		Input.parse_input_event(release)
	Input.flush_buffered_events()
	print("Controls wave ",g.phase," kills ",h.kills," HP ",h.hp)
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
		assert(bytes.size()>2048 and stream.mix_rate==24000)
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

static func parkour(g):
	var catalog = preload("res://enemy_catalog.gd")
	g.sound.gain(0)
	g.map_choice.select(1)
	g.start(0)
	var a = g.arena
	var h = g.personal()
	var p = g.player
	assert(a.is_spiral and a.panels.size()>=5 and a.pads.size()>=6)
	assert(a.graph.get_point_count()>20)
	var first = a.graph.get_closest_point(Vector3(0,.85,10))
	var last = a.graph.get_closest_point(Vector3(-5,25.85,34))
	assert(a.graph.get_point_path(first,last).size()>10)
	var old = a.panels[0][0].position
	a.advance(2.)
	assert(old.distance_to(a.panels[0][0].position)>1)
	p.position = a.pads[0]+Vector3.UP*.05
	for frame in 170:
		await g.get_tree().physics_frame
	assert(p.position.y>3 and p.position.distance_to(Vector3(28,4,10))<6)
	print("PASS launch landing ",p.position)
	g.set_physics_process(false)
	h.pos = Vector3(0,0,10)
	for w in range(1,11):
		g.wave = w
		g.start_fight()
		for cycle in 30:
			g.reinforcements([h],2.)
		for foe in g.foes.values():
			assert(catalog.entry(foe.kind)[2]<=w)
			assert(foe.pos.distance_to(h.pos)>=8)
		assert(g.foes.size()>0)
		g.foes.clear()
	assert(catalog.health(8,1,1)==35)
	assert(catalog.health(8,10,5)==165)
	assert(catalog.limits(10,1,1).reduce(func(a,b):return a+b,0)==350)
	var crowd = {}
	for i in 350:
		crowd[i] = {"pos":Vector3(22,4,10),"hp":35,"kind":8}
	assert(State.decode(State.encode({},crowd,{}))[1].size()==350)
	for kind in range(8,18):
		g.spawn(kind,Vector3(28,4.85,10))
		var e = g.foes[g.serial]
		g.mechanical_tick(g.serial,e,h,[h],.1)
		var model = Node3D.new()
		g.add_child(model)
		Models.populate(a,model,0,kind)
		model.free()
	g.foes.clear()
	g.wave = 1
	var walker = {"pos":Vector3(0,.85,10)}
	for i in 420:
		g.ground_route(walker,Vector3(28,4.85,10),5.5,1./60.,false)
	assert(walker.pos.distance_to(Vector3(28,4.85,10))<2)
	print("PASS stair navigation ",walker.pos)
	var hunter = {"pos":Vector3(8,.85,10)}
	for i in 155:
		g.ground_route(hunter,Vector3(28,4.85,10),7.,1./60.,true)
	assert(hunter.pos.distance_to(Vector3(28,4.85,10))<2)
	print("PASS enemy jump pad ",hunter.pos)
	# Vertical-only phasing through a tagged deck, not the central reactor.
	var drone = {"kind":14,"pos":Vector3(28,2.4,10),"timer":99.,"frost":0.}
	var target = h.duplicate(true)
	target.pos = Vector3(28,8,10)
	var phase_peak = drone.pos.y
	for step in 160:
		g.mechanical_tick(-1,drone,target,[target],1./60.)
		phase_peak = maxf(phase_peak,drone.pos.y)
	print("Phase test peak ",phase_peak)
	assert(phase_peak>5.0)
	print("PASS ceiling phase ",drone.pos)

	g.wave = 10
	g.start_fight()
	g.reinforcements_enabled = false
	h.hp = 100000
	h.maxhp = 100000
	for i in 350:
		g.spawn(8+i%10,a.spawn_points[i%a.spawn_points.size()])
	var began = Time.get_ticks_msec()
	for tick in 60:
		g.simulate(1./60.)
	print("PASS mechanical load 350 foes / 60 ticks: ",Time.get_ticks_msec()-began," ms")
	g.foes.clear()
	h.pos = Vector3(0,-14,0)
	h.hp = 100
	h.maxshield = 500
	h.shield = 500
	g.update_phase(.016)
	assert(h.hp==100 and h.shield==500 and h.pos.y>0)
	h.flags.peak = 32
	h.movement = 0
	g.environment_tick(h,1,.016)
	assert(h.hp==100 and h.shield==500)
	g.clear_bolts()
	h.hit = 0
	h.shield = 0
	var shooter = {"pos":h.pos+Vector3(0,.95,-6),"kind":9}
	g.launch_bolt(-1,shooter,h,10)
	assert(h.hp==100 and g.bolts.size()==1)
	for i in 45:
		g.advance_bolts(1./60)
	assert(h.hp<100 and g.bolts.is_empty() and "Боевой дрон" in g.damage_note.text)
	var before = h.hp
	h.hit = 0
	g.launch_bolt(-1,shooter,h,10)
	h.pos.x += 3
	for i in 200:
		g.advance_bolts(1./60)
	assert(h.hp==before)
	h.pos.x -= 3
	var cover = a.brick(a,h.pos+Vector3(0,1,-3),Vector3(2,2,.4),Color.GRAY,true).get_parent()
	await g.get_tree().physics_frame
	await g.get_tree().physics_frame
	g.launch_bolt(-1,shooter,h,10)
	for i in 45:
		g.advance_bolts(1./60)
	assert(h.hp==before and g.bolts.is_empty())
	cover.queue_free()
	print("PASS fall recovery, landing, delayed hit, source, dodge and cover")
	print("PASS parkour")
	g.end_check()
