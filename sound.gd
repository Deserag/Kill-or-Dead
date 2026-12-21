extends Node

const TYPES = ["rifle","shotgun","rail","blade","hammer","spark","blood","auto","hook"]
var bank = {}
var deadlines = {}
var near_pool = []
var world_pool = []
var random = RandomNumberGenerator.new()
var volume = 70
var stride = 0.0

func _ready():
	var keys = TYPES + ["steel_hit","load","chip","hit","prep","fight","shop","win","loss"]
	for i in 5:
		for prefix in ["voice","pain","jump","step"]:
			keys.append(prefix+str(i))
	for i in 8:
		keys.append("call%d"%i)
		keys.append("fall%d"%i)
	for key in keys:
		var path = "res://audio/%s.wav"%key
		# Play.cmd also runs directly from a checkout without editor imports.
		bank[key] = load(path) if ResourceLoader.exists(path) else AudioStreamWAV.load_from_file(path)
	for i in 16:
		if i<6:
			var local = AudioStreamPlayer.new()
			add_child(local)
			near_pool.append(local)
		else:
			var spatial = AudioStreamPlayer3D.new()
			spatial.unit_size = 5
			spatial.max_distance = 36
			spatial.max_db = 0
			add_child(spatial)
			world_pool.append(spatial)
	random.randomize()

func gain(amount):
	volume = int(amount)
	AudioServer.set_bus_mute(0,volume==0)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume*.01,.001)))

func cue(key,pos=null,level=-10.0,delay=70):
	if not volume or not bank.has(key):
		return
	var now = Time.get_ticks_msec()
	var group = ("world" if pos!=null else "self")+key
	if deadlines.get(group,0)>now:
		return
	deadlines[group] = now+delay
	var pool = near_pool if pos==null else world_pool
	var channel = pool[0]
	for p in pool:
		if not p.playing:
			channel = p
			break

	if channel.playing:
		return
	if pos!=null:
		channel.global_position = pos
	channel.stream = bank[key]
	channel.pitch_scale = random.randf_range(.97,1.03)
	channel.volume_db = level - (4 if pos!=null else 2)
	channel.play()

func motion(player,kind,dt,jump,was_grounded):
	if jump and player.velocity.y>1:
		cue("jump%d"%kind,null,-13)
	stride -= dt
	if player.is_on_floor() and (not was_grounded or (stride<=0 and player.get_real_velocity().length()>1)):
		cue("step%d"%kind,null,-18 if was_grounded else -11)
		stride = .34 if kind!=2 else .43

func silence():
	for p in world_pool+near_pool:
		p.stop()
		p.stream = null
