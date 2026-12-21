extends Node

# Original mono PCM. One bank per scene, no generation during combat.
const RATE = 16000
const VOICES = [146,355,78,570,192]
const CALLS = [193,620,92,427,275,319,126,69]
const TYPES = ["rifle","shotgun","rail","blade","hammer","spark","blood","auto","hook"]
var bank = {}
var deadlines = {}
var near_pool = []
var world_pool = []
var random = RandomNumberGenerator.new()
var volume = 70
var stride = 0.0
var bed = AudioStreamPlayer.new()

func _ready():
	random.seed = 111
	for i in 5:
		sample("voice%d"%i,.49,VOICES[i],1.22,.78,[.18,.08,.42,.02,.28][i],i+1)
		sample("pain%d"%i,.32,VOICES[i]*1.48,1.08,.46,.31,i+1)
		sample("jump%d"%i,.19,VOICES[i],.8,1.41,.2,i+1)
		sample("step%d"%i,.115,[88,148,60,264,114][i],1.3,.52,[.65,.78,.45,.3,.92][i])
	for i in 8:
		sample("call%d"%i,.44 if i<6 else 1.05,CALLS[i],.7,1.46,.22+i*.035,1+i%5)
		sample("fall%d"%i,.29 if i<6 else .91,CALLS[i],1.42,.27,.39,1+i%5)
	for i in TYPES.size():
		sample(TYPES[i],[.23,.43,.52,.28,.41,.38,.45,.16,.32][i],[168,105,870,422,92,660,215,203,475][i],1.4,.22,[.69,.75,.19,.91,.26,.12,.43,.68,.28][i],0,i in [1,4,8])
	sample("load",.46,445,1,.54,.64,0,true)
	sample("chip",.139,987,1,1.5,.018)
	sample("hit",.08,254,1.7,.58,.63)
	sample("prep",.48,396,.75,1,.05,0,true)
	sample("fight",.77,131,1.5,.8,.08,4)
	sample("shop",.69,528,1,1.5,.02,0,true)
	sample("win",1.3,330,1,2,.07,2)
	sample("loss",1.1,153,1,.4,.19,3)
	sample("crowd",2.0,65,1,1,.75,0,false,true)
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
	add_child(bed)
	bed.stream = bank.crowd
	bed.volume_db = -25
	random.randomize()

func sample(key,duration,freq,start,end,noise,voice=0,double=false,loop=false):
	var stream = AudioStreamWAV.new()
	var count = int(RATE*duration)
	var bytes = PackedByteArray()
	bytes.resize(count*2)
	var phase = 0.0
	var air = 0.0
	var low = 0.0
	for i in count:
		var t = float(i)/count
		var time = float(i)/RATE
		var u = fmod(t*2,1.0) if double else t
		var pitch = lerpf(start,end,u)
		if voice:
			pitch *= 1+.106*sin(time*(25+voice*8))+.035*sin(95*time)
		phase += TAU*freq*pitch/RATE
		var tone = .64*sin(phase)+.22*sin(phase*2)+.14*sin(phase*3)
		if voice:
			tone = .61*tone+.23*sin(phase*(voice+1))+.16*sin(phase*1.49)
		var white = random.randf_range(-1,1)
		air += .38*(white-air)
		low += .055*(air-low)
		var env = minf(1,time*500)*pow(1-u,2.4)
		if voice:
			env = sin(PI*t)*(.77+.21*cos(time*(14+voice)))
		if double:
			env *= minf(1,u*80)
		var value = lerpf(tone,air*1.26+white*.31,noise)*env
		if loop:
			value = .2*sin(TAU*62*time)+low*(1.4+.55*sin(TAU*t))
		bytes.encode_s16(i*2,int(clampf(value,-1,1)*29800))
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = count
	bank[key] = stream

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
		if p.volume_db<channel.volume_db:
			channel = p
	if channel.playing and channel.volume_db>level:
		return
	if pos!=null:
		channel.global_position = pos
	channel.stream = bank[key]
	channel.pitch_scale = random.randf_range(.94,1.055)
	channel.volume_db = level
	channel.play()

func motion(player,kind,dt,jump,was_grounded):
	if jump and player.velocity.y>1:
		cue("jump%d"%kind,null,-13)
	stride -= dt
	if player.is_on_floor() and (not was_grounded or (stride<=0 and player.get_real_velocity().length()>1)):
		cue("step%d"%kind,null,-18 if was_grounded else -11)
		stride = .34 if kind!=2 else .43

func silence():
	bed.stop()
	for p in world_pool+near_pool:
		p.stop()
		p.stream = null
