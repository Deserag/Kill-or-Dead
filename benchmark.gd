extends RefCounted

# Isolated run, no checkpoints. Wall clock intervals include rendering and presentation.
const LOADS = [20,35,50]
const WARMUP = 2.0
const SAMPLE = 8.0
var stage = 0
var start = 0
var last = 0
var frames = []
var draws = 0.0
var physics = 0.0
var log_file
var angle = 0.0
var finished = false
var sequence = 0

func setup(g):
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	g.start_fight()
	g.reinforcements_enabled = false
	g.fps_label.show()
	log_file = FileAccess.open("user://spiral-benchmark.csv",FileAccess.WRITE)
	log_file.store_line("enemies,frames,avg_fps,p99_ms,one_percent_low_fps,avg_draw_calls,avg_physics_ms")
	print("BENCH ",RenderingServer.get_video_adapter_name()," ",g.get_viewport().size," scale ",g.get_viewport().scaling_3d_scale," vsync ",DisplayServer.window_get_vsync_mode())
	reset_stage(g)

func reset_stage(g):
	g.foes.clear()
	angle = 0.0
	sequence = 0
	frames.clear()
	draws = 0.0
	physics = 0.0
	start = Time.get_ticks_usec()
	last = start

func drive(g,h,dt):
	if finished:
		return
	h.hp = 10000
	h.maxhp = 10000
	g.phase_time = 60
	angle += dt*.6
	var radial = Vector3(sin(angle),0,cos(angle))
	g.player.position = radial*9+Vector3.UP*(2+3*(1-cos(angle*2)))
	h.pos = g.player.position
	g.player.look_at(Vector3(0,h.pos.y,0))
	g.player.eye.rotation.x = -.21
	h.aim = -g.player.eye.global_basis.z
	h.fire = true
	g.player.loading = h.triggers[0].loading>0
	if g.local_fire<=0 and not g.player.loading:
		g.player.shoot(h.main)
		g.local_fire = g.eco.item(h.main).interval
	g.player.step(dt,0,false,Vector2.ZERO)
	g.player.velocity = Vector3.ZERO
	while g.foes.size()<LOADS[stage]:
		var a = sequence*2.39996
		var point = Vector3(sin(a),0,cos(a))*(6+sequence%13)+Vector3.UP*(1+sequence%7)
		g.spawn([0,1,2,3,5][sequence%5],point)
		sequence += 1

func measure(g):
	if finished:
		return
	var now = Time.get_ticks_usec()
	var elapsed = (now-start)*.000001
	if elapsed>WARMUP:
		frames.append((now-last)*.001)
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		physics += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000
	last = now
	if elapsed<WARMUP+SAMPLE:
		return
	frames.sort()
	var count = frames.size()
	var slow = frames.slice(floori(count*.99))
	var line = "%d,%d,%.2f,%.2f,%.2f,%.1f,%.3f"%[LOADS[stage],count,1000*count/frames.reduce(func(a,b):return a+b),slow[0],1000*slow.size()/slow.reduce(func(a,b):return a+b),draws/count,physics/count]
	print("BENCH ",line)
	log_file.store_line(line)
	log_file.flush()
	stage += 1
	if stage<LOADS.size():
		reset_stage(g)
	else:
		finished = true
		log_file.close()
		print("PASS benchmark ",ProjectSettings.globalize_path("user://spiral-benchmark.csv"))
		g.end_check()
