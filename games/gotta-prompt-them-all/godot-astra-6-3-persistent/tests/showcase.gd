extends SceneTree
## Spoiler-free reel. The first encounter is the opening run. Later districts use
## a demonstration roster. Everything is recorded through the normal renderer.
const Game = preload("res://game/main.gd")
const Store = preload("res://game/core/checkpoint.gd")
const Story = preload("res://game/core/campaign.gd")
const Plan = preload("res://game/world/plan.gd")
const C = preload("res://game/core/catalog.gd")
const FPS = 30
var g
var frames = 0
var slot=OS.get_temp_dir().path_join("marigold-demo-%d.sav"%OS.get_process_id())

func _initialize():record.call_deferred()

func hold(count: int):
	for i in count:
		await process_frame
		frames+=1

func fade(out: bool, count: int=7):
	for i in count:
		var u=float(i+1)/count
		g.curtain.modulate.a = smoothstep(0,1,u if out else 1.0-u)
		await hold(1)

func cue(id: String):
	print("%05d %5.2f   %s" % [frames,frames/float(FPS),id])

func select(id: String, duration: int):
	g.ui.selection=id
	g.audio.fx("move")
	await hold(duration)
	g.choose(id)

func visit(area: int, at: Vector2):
	g._free_stage()
	g.city.queue_free()
	var state=g.career.s
	state.area=area
	state.seals=range(8).map(func(i):return i%2)
	g._create_city(at)
	g.show_mode("walk")
	cue(Story.CHAPTERS[area].name)

func record():
	g=Game.new()
	g.tests=true
	g.checkpoint=Store.new(slot)
	root.add_child(g)
	g.set_process_input(false)
	var rendering=DisplayServer.get_name()!="headless"
	g.audio.configure({"sfx":true,"music":false},not rendering)
	# Let the title theme lead into the full encounter score, with in-game effects.
	var score=AudioStreamPlayer.new()
	root.add_child(score)
	score.stream=preload("res://assets/audio/home.ogg")
	score.volume_db=-10.0
	if rendering:score.play()
	cue("Title")
	await hold(82)
	await fade(true)
	g.choose("new")
	await fade(false)
	await hold(63)
	g.choose("advance")
	g.choose("skip")
	score.create_tween().tween_property(score,"volume_db",-48.0,1.37)
	await hold(44)
	cue("Juniper")
	var music_start=frames
	score.stream=preload("res://assets/audio/duel.ogg")
	score.volume_db=-10.0
	if rendering:score.play()
	g.choose("navigate")
	await hold(35)
	assert(g.mode=="dialogue")
	cue("June")
	await hold(109)
	g.choose("skip")
	await hold(56)
	await fade(true)
	g.choose("start")
	g.battle.rng.seed=191
	cue("First contract")
	await fade(false)
	await hold(42)
	g.choose("pick/oss")
	await hold(13)
	await select("pick/medium",31)
	await hold(68)
	cue("More work")
	g.choose("pick/oss")
	await select("pick/low",26)
	await hold(75)
	assert(g.battle.result.failed)
	cue("Switch providers after a miss")
	await select("pick/llama",13)
	await select("pick/standard",18)
	await hold(74)
	assert(g.battle.player.index>0)
	await fade(true)
	cue("Exchange")
	var s=g.career.s
	s.cash=17560
	s.owned=["oss","llama","mini","vox","coder","flash","voice","banana","gpro","audio","omni","sonnet","flash3"]
	s.skills=["spec","docs","search","design","agents"]
	s.plans={"google":1,"openai":2}
	s.party=["oss","banana","audio","omni","gpro","sonnet"]
	visit(3,Vector2(-4.15,-0.62))
	g.choose("store")
	g.choose("item/"+str(C.MODELS.keys().find("flashimg")))
	g.book.page=g.book.index/g.book.PER_PAGE
	await fade(false)
	await hold(31)
	await select("buy/flashimg",12)
	await hold(65)
	g.choose("back")
	await hold(5)
	await select("tab/plans",7)
	await hold(10)
	g.choose("item/2")
	await hold(39)
	await fade(true,5)
	visit(0,Plan.job_pos(0,8)+Vector2(1.6,0.28))
	g.interact(g.city.find("job",8))
	g.city._view(0,true)
	await fade(false,5)
	await hold(91)
	await fade(true,5)
	visit(3,Vector2(10.16,0.57))
	g.city.walk_to(Vector2(19.23,-0.997))
	await fade(false,5)
	await hold(58)
	await fade(true,5)
	visit(2,Vector2(0,-10.462))
	g.city.walk_to(Vector2(-2.003,-14.351))
	await fade(false,5)
	await hold(78)
	await fade(true,5)
	visit(1,Vector2.ZERO)
	g._intro()
	await fade(false,5)
	await hold(54)
	await fade(true,5)
	visit(8,Vector2(-0.41,-0.84))
	g.city.walk_to(Plan.CAFE)
	await fade(false,5)
	await hold(62)
	g.choose("interact")
	assert(g.mode=="site")
	cue("Café")
	await hold(57)
	await fade(true)
	visit(6,Vector2.ZERO)
	for i in 8:s.done[Story.id(6,i)]=17
	s.switches=[6]
	g.job=Story.contract(6,7)
	g.start_battle()
	g.battle.rng.seed=654
	cue("Developer race")
	await fade(false)
	await hold(36)
	await select("pick/gpro",18)
	await select("pick/high",28)
	await select("pick/agents",43)
	await hold(83)
	cue("Overage")
	assert(g.battle.result.over and g.battle.result.complete)
	await select("pick/gpro",32)
	await select("pick/medium",20)
	await select("pick/search",25)
	await hold(85)
	await fade(true)
	g.checkpoint=Store.new(slot+".empty")
	g._title()
	await fade(false)
	cue("Title reprise")
	var seconds=maxf(0.5,score.stream.get_length()-(frames-music_start)/float(FPS))
	await hold(maxi(27,roundi(seconds*FPS)-23))
	score.create_tween().tween_property(score,"volume_db",-49.0,0.704)
	await fade(true,23)
	for panel in [g.hud,g.duel,g.book,g.junction]:assert(panel.layout_errors.is_empty())
	g.audio.shutdown()
	score.stop()
	score.stream=null
	score.queue_free()
	g.queue_free()
	await create_timer(0.21).timeout
	for suffix in ["",".bak",".new"]:
		if FileAccess.file_exists(slot+suffix):DirAccess.remove_absolute(slot+suffix)
	print("Showcase: %d frames, %.2f seconds." % [frames,frames/float(FPS)])
	quit()
