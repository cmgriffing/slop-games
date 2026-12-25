extends SceneTree
## Real-time smoke test, run with a display and --disable-vsync. Discard shader warm-up.
const Game = preload("res://game/main.tscn")
const Store = preload("res://game/core/checkpoint.gd")
const Story = preload("res://game/core/campaign.gd")
const C = preload("res://game/core/catalog.gd")
const SAMPLES=100
const WARMUP=32
var game
var stamp: int
var flyby=false

func _initialize():
	run.call_deferred()

func sample(section: String):
	var timings=[]
	var calls=0
	var primitives=0
	var loaded=Time.get_ticks_usec()-stamp
	for i in WARMUP+SAMPLES:
		if flyby and i%20==2:
			var id=(i/20)%6
			game.arena.brief_fx.set_brief(["c","k","d","h","x","e"][id])
		var start=Time.get_ticks_usec()
		await process_frame
		if i<WARMUP:continue
		timings.append((Time.get_ticks_usec()-start)*0.001)
		calls+=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		primitives+=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	timings.sort()
	var mb=Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0
	print("%-25s  setup %4d ms  median %5.1f ms  p95 %5.1f ms  draws %4d  triangles %4dk  GPU memory %d MiB" % [
		section,roundi(loaded/1000.0),timings[50],timings[95],calls/SAMPLES,primitives/SAMPLES/1000,mb])

func run():
	if DisplayServer.get_name()=="headless":
		printerr("Run with a display and --disable-vsync")
		quit(1)
		return
	print("Frame sample at ",root.size,", ",RenderingServer.get_video_adapter_name())
	game=Game.instantiate()
	game.tests=true
	game.checkpoint=Store.new(OS.get_temp_dir().path_join("marigold-performance-%d.sav"%OS.get_process_id()))
	root.add_child(game)
	game.set_process_input(false)
	var state=game.career.s
	state.owned=C.MODELS.keys()
	state.party=["opus","gpt","audio","image2","omni2","gpro"]
	state.skills=["spec","agents","design","docs","search"]
	state.cash=200055
	for area in [0,3,8,11,0]:
		state.area=area
		game.options.quality=area!=0 or state.seals.is_empty()
		state.seals=range(11).map(func(i):return i%2)
		if game.city:
			game.city.queue_free()
			await process_frame
		stamp=Time.get_ticks_usec()
		game._create_city(Vector2(0.53,-0.78))
		game.show_mode("walk")
		game.city.walk_to(Vector2(16.219,0.36))
		await sample(Story.CHAPTERS[area].name+(" high" if game.options.quality else " reduced"))
		if area==11:
			for i in 7:state.done[Story.id(11,i)]=21
			state.switches=[11]
			game.job=Story.contract(11,7)
			stamp=Time.get_ticks_usec()
			game.start_battle()
			await sample("Rival planning")
			game.set_process(false)
			game.choose("pick/audio")
			game.choose("pick/standard")
			game.choose("pick/agents")
			game.duel.tick(0.57)
			flyby=true
			stamp=Time.get_ticks_usec()
			await sample("Rival effects")
			flyby=false
			game.set_process(true)
			game.duel.tick(3.0)
			game._free_stage()
			game.show_mode("walk")
	game.queue_free()
	await process_frame
	print("Performance sample finished.")
	quit()
