extends SceneTree
## Optional rendering sweep. Pass a writable output directory after --.
const Game = preload("res://game/main.gd")
const Story = preload("res://game/core/campaign.gd")
const Store = preload("res://game/core/checkpoint.gd")
const C = preload("res://game/core/catalog.gd")
var game
var output
var captures := 0

func _initialize():
	sweep.call_deferred()

func capture(file: String, frames: int = 5):
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	var result = root.get_texture().get_image().save_png(output.path_join(file+".png"))
	assert(result==OK)
	captures+=1

func sweep():
	preload("res://game/ui/ink.gd").check_pairs=true
	var args = OS.get_cmdline_user_args()
	if args.size()!=1 or not DirAccess.dir_exists_absolute(args[0]):
		printerr("Pass the output directory after --")
		quit(1)
		return
	output=args[0]
	game=Game.new()
	game.tests=true
	game.checkpoint=Store.new(OS.get_temp_dir().path_join("marigold-gallery-%d.sav" % OS.get_process_id()))
	root.add_child(game)
	# This sweep poses Kit explicitly. Held keys should not change a capture.
	game.set_process_input(false)
	game.set_physics_process(false)
	var s = game.career.s
	s.owned=C.MODELS.keys()
	s.cash=15203
	s.skills=["spec","docs","search","design","agents"]
	s.plans={"google":1,"openai":2}
	s.party=["oss","banana","audio","omni","gpro","sonnet"]
	for district in Story.CHAPTERS.size():
		s.seals=range(district).map(func(n):return n%2)
		s.area=district
		if game.city:game.city.queue_free()
		game._create_city(game.Plan.SPAWN if district==0 else Vector2(-19.77,0))
		game._intro()
		await capture("intro%02d"%district,10)
		game.city.begin_dialogue()
		game.city.arrival=0.0
		game.city.place(Vector2(1.83,-1.531))
		game.show_mode("walk")
		await capture("town%02d"%district,12)
		game.city.place(Vector2(8.731,-11.572))
		await capture("north%02d"%district,6)
		var views = [Vector2(13.6,11.38),Vector2(-6.71,0.3),Vector2(4.83,-13.56),
			Vector2(14.7,-1.82),Vector2(-16.11,-1.32),Vector2(-13.24,-2.42),
			Vector2(12.36,11.98),Vector2(-13.24,-1.037),Vector2(15.397,-1.498),
			Vector2(-12.03,-1.52),Vector2(-4.679,-0.45),Vector2(-13.87,-0.63)]
		game.city.place(views[district])
		await capture("sight%02d"%district,6)
		if district in [0,1,2,3,4,6,7,8,9,11]:
			var role=[8,0,7,0,1,0,7,0,7,0,0,2][district]
			var subject=game.city.find("job",role)
			var angle=Vector2(1.6,0.28) if district==0 else Vector2(-1.415,0.728)
			game.city.place(subject.p+angle)
			game.city.focus(subject)
			game.city._view(0,true)
			game.speak(subject.name,Story.contract(district,role).speech,func():game.show_mode("walk"))
			await capture("cast%02d"%district,21)
			game.show_mode("walk")
		if district==2:
			game.city.place(Vector2(0.0,-12.54))
			await capture("perch",6)
			game.city.place(Vector2(-1.97,-14.718))
			for bird in game.city.streets.gulls:bird.coast(0.83,game.city.player)
			await capture("flight",5)
		for i in 7:s.done[Story.id(district,i)]=16
		s.switches.append(district)
		game.job=Story.contract(district,7)
		game.show_mode("offer")
		await capture("offer%02d"%district)
		if district==6:
			s.skills.erase("agents")
			await capture("racing_tip")
			s.skills.append("agents")
		if district==11:
			game.choose("party")
			for id in ["oss","opus","gpro","qvl","vox","scout","seek"]:
				game.book.inspect_model(id,id=="gpro")
				game.turntable.age=0.61
				await capture("chip_"+id)
				game.choose("back")
			game.choose("swap/omni2")
			await capture("swap")
			game.choose("back")
			game.choose("back")
		game.show_mode("decision")
		game.turntable.age=0.91
		await capture("seal%02d"%district)
		game.show_mode("offer")
		game.start_battle()
		await capture("match%02d"%district,12)
		if district==6:
			game.set_process(false)
			game.battle.rng.seed=654
			game.battle.player.usage.google=1960
			game.duel._menu()
			await capture("overage")
			game.choose("pick/gpro")
			await capture("levels")
			game.choose("pick/high")
			await capture("skills")
			game.choose("pick/agents")
			game.duel.tick(game.duel.duration*0.316)
			await capture("rival")
			for kind in C.SPECIALTIES:
				game.arena.brief_fx.set_brief(kind)
				await capture("work_"+kind,3)
			game.arena.brief_fx.set_brief(game.duel.event.kind)
			game.duel.tick(2.1)
			await capture("race_totals")
			# Exercise both visual outcomes without needing a lucky roll.
			for miss in [false,true]:
				var call_data=game.duel.event.duplicate(true)
				call_data.failed=miss
				call_data.complete=not miss
				call_data.after=call_data.before if miss else 1.0
				game.duel.event=call_data
				game.duel.busy=true
				game.duel.busy_ratio=0.68
				game.duel.queue_redraw()
				game.arena.start(call_data)
				game.arena.step(0.68)
				await capture("miss" if miss else "delivered")
				game.arena.step(1.0)
			game.duel.busy=false
			game.set_process(true)
		game._free_stage()
		game.city.show()
		game.city.process_mode=Node.PROCESS_MODE_INHERIT
		game.city.camera.current=true
		game.show_mode("walk")
		game.choose("map")
		await capture("map%02d"%district)
		game.choose("back")
	s.done["0.8"]=3
	for site in ["home","cafe"]:
		s.area=0
		game.site_kind=site
		game.show_mode("site")
		await capture(site,18)
		game.show_mode("walk")
	s.area=11
	s.seals=range(12).map(func(i):return i%2)
	s.seconds=13442.0
	game.book.open("career")
	game.choose("album")
	game.choose("seal/7")
	game.turntable.age=1.26
	await capture("album")
	game.choose("back")
	game.show_mode("ending")
	await capture("finale",41)
	game.show_mode("walk")
	for panel in [game.hud,game.duel,game.book,game.junction]:
		if not panel.layout_errors.is_empty():
			printerr("UI bounds issues ",panel.layout_errors)
			quit(1)
			return
	game.queue_free()
	await process_frame
	print("Gallery: %d frames captured, no text overflow warnings."%captures)
	quit()

