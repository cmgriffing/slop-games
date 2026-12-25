extends SceneTree
## Exercise the scene director and real UI. Never touch the player's save.
const Game = preload("res://game/main.tscn")
const Store = preload("res://game/core/checkpoint.gd")
const Plan = preload("res://game/world/plan.gd")
const Story = preload("res://game/core/campaign.gd")
var game
var errors = 0
var shots = ""
var temp = ""
var checks = 0

func _initialize():
	run.call_deferred()

func expect(value: bool, message: String):
	checks+=1
	if not value:
		errors+=1
		printerr("FAILED ",message)

func frame(label: String, n: int = 2):
	if shots.is_empty():
		await process_frame
		return
	for i in n:
		await process_frame
	await RenderingServer.frame_post_draw
	var err = root.get_texture().get_image().save_png(shots+"/"+label+".png")
	expect(err==OK,"save capture "+label)

func run():
	preload("res://game/ui/ink.gd").check_pairs=true
	var args = OS.get_cmdline_user_args()
	if not args.is_empty():shots=args[0]
	temp=OS.get_temp_dir()+"/marigold-play-"+str(OS.get_process_id())+".sav"
	game=Game.instantiate()
	game.tests=true
	game.checkpoint=Store.new(temp)
	root.add_child(game)
	# The route below steps the city directly. Exercise live input in controls.gd.
	game.set_process_input(false)
	game.set_physics_process(false)
	await frame("main_menu")
	game.choose("new")
	expect(game.mode=="intro","new game chapter card")
	game.choose("advance")
	game.choose("skip")
	expect(game.mode=="walk","arrive at home")
	game.choose("interact")
	expect(game.mode=="site","recognize home")
	await frame("flat")
	game.choose("save")
	expect(game.resume_data.cash==1400 and game.resume_data.site=="home","initial save")
	await frame("juniper",10)
	game.choose("navigate")
	for i in 320:
		if game.mode!="walk":break
		game.city.step(1.0/60,Vector2.ZERO,true)
	expect(game.mode=="dialogue","path to June")
	await frame("bakery",40)
	game.choose("skip")
	expect(game.mode=="offer","June party check")
	game.choose("start")
	expect(game.mode=="battle","start")
	game.battle.rng.seed=191
	await frame("models",24)
	game.choose("pick/oss")
	await frame("effort")
	game.choose("pick/medium")
	expect(game.duel.busy and game.career.s.cash==1247,"automatic debit")
	game.duel.tick(0.54)
	await frame("call")
	for i in 12:
		if game.duel.phase=="result":break
		if game.duel.busy:game.duel.tick(3)
		else:
			game.choose("pick/oss")
			game.choose("pick/high")
	expect(game.duel.end_state=="won","finish June")
	await frame("paid")
	game.choose("return")
	if game.mode=="dialogue":game.choose("skip")
	expect(game.mode=="walk" and game.career.s.done.has("0.0"),"record progress")
	game.choose("book")
	for tab in game.book.TABS:
		game.choose("tab/"+tab)
		await frame("guide_"+tab)
	game.choose("back")
	game.city.place(Plan.CAFE+Vector2(0,1.15))
	game.choose("interact")
	await frame("cafe")
	game.choose("save")
	expect(game.resume_data.site=="cafe" and game.resume_data.done.has("0.0"),"save in café")
	game.city.place(Plan.SWITCH+Vector2(0,1.5))
	game.choose("interact")
	await frame("junction")
	for i in 12:
		if game.mode=="junction":game.choose("hint")
	expect(game.mode=="notice" and 0 in game.career.s.switches,"power the switch")
	game.choose("advance")
	game.career.s.cash=112
	game.job=Story.contract(0,1)
	game.start_battle()
	game.choose("pick/oss")
	game.choose("pick/low")
	game.duel.tick(3.0)
	expect(game.duel.end_state=="broke","bankruptcy")
	game.choose("return")
	expect(game.mode=="walk" and game.career.s.cash==game.resume_data.cash and game.career.s.switches.is_empty(),"rollback after loss")
	expect(game.city.nearest().kind=="cafe","restore café position")
	game.choose("interact")
	game.choose("courier")
	var destination = game.destination()
	game.choose("interact")
	game.choose("save")
	game.parcel=-1
	game.recover()
	expect(game.courier and game.destination()==destination,"restore active parcel destination")
	game.career.s.seals=range(12).map(func(i):return i%2)
	game.on_next=func():game.show_mode("walk")
	game.show_mode("ending")
	await frame("finale",36)
	expect(game.room.bulbs.size()==12 and not game.city.visible,"all twelve relay lights")
	game.choose("advance")
	expect(game.mode=="walk" and not game.room and game.city.visible,"back from the ceremony")
	for ui in [game.hud,game.book,game.duel,game.junction]:
		expect(ui.layout_errors.is_empty(),"UI bounds "+str(ui.layout_errors))
	for suffix in ["",".bak",".new"]:
		if FileAccess.file_exists(temp+suffix):DirAccess.remove_absolute(temp+suffix)
	game.queue_free()
	await process_frame
	print("Play: %d checks, %d failures" % [checks,errors])
	quit(1 if errors else 0)

