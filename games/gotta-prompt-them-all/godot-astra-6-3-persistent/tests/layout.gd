extends SceneTree
## Run every scripted line and brief through Godot's actual font metrics & draw paths.
## The wide and narrow text cases are intentionally mixed within a single session.
const Game = preload("res://game/main.gd")
const Story = preload("res://game/core/campaign.gd")
const Battle = preload("res://game/core/battle.gd")
const C = preload("res://game/core/catalog.gd")
const Store = preload("res://game/core/checkpoint.gd")
var g
var frames = 0
var failed = 0

func _initialize():
	sweep.call_deferred()

func draw(mode: String, interactive: bool = true):
	if g.mode!=mode:g.show_mode(mode)
	g.ui.queue_redraw()
	await process_frame
	frames+=1
	for value in g.ui.layout_errors:
		printerr("Broken text bounds on ",mode," / ",value," / ",g.ui.layout_errors[value])
		failed+=1
	g.ui.layout_errors.clear()
	if interactive and g.ui.actions.is_empty():
		if failed<4:printerr("Expected interactive controls in ",mode)
		failed+=1
	for action in g.ui.actions:
		if action.tab and g.ui.at(action.bounds.get_center())!=action.id:
			if failed<6:printerr("Obscured target in ",mode,": ",action.id)
			failed+=1

func dialogue(lines: Array):
	g.pages=lines
	for j in lines.size():
		g.page=j
		await draw("dialogue")

func sample_turn(job: Dictionary, s: Dictionary):
	# Draw both sides of a call at fixed points in time, without needing the 3D arena.
	g.set_process(false)
	var battle=Battle.new(job,s,job.slot+15*job.area+13)
	g.battle=battle
	g.duel.begin()
	g.duel.back()
	await draw("battle")
	g.duel.back()
	var id=s.party.filter(func(item):return C.supports(item,battle.current().kind))[0]
	var model=C.MODELS[id]
	battle.player.usage[model.provider]=21000
	g.duel.old_balance=s.cash
	g.duel.old_rival=battle.rival.duplicate(true)
	g.duel.task_num=0
	g.duel.event=battle.play(id,model.efforts[-1],"agents")
	g.duel.busy=true
	for ratio in [0.28,0.85]:
		g.duel.busy_ratio=ratio
		await draw("battle",false)
	g.duel.busy=false
	g.duel._menu()
	await draw("battle")
	for state in ["lost","forfeited","won","broke"]:
		g.duel.phase="result"
		g.duel.end_state=state
		g.duel.receipt={"payment":job.pay,"bonus":roundi(job.pay*0.22),"advanced":job.extra}
		battle.reason="You can’t fund another compatible turn."
		battle.player.misses=job.slot%4
		g.duel._menu()
		await draw("battle")
	g.set_process(true)

func sweep():
	preload("res://game/ui/ink.gd").check_pairs=true
	g=Game.new()
	g.tests=true
	g.checkpoint=Store.new(OS.get_temp_dir().path_join("marigold-layout-%d.sav"%OS.get_process_id()))
	root.add_child(g)
	await draw("title")
	var s=g.career.s
	s.visited=[0]
	s.cash=9876543
	s.rep=260
	s.stars=12
	g.resume_data=s.duplicate(true)
	await draw("title")
	g._create_city(g.Plan.SPAWN)
	g.site_kind="cafe"
	for mode in ["walk","site","settings","help","pause"]:await draw(mode)
	var crew = ["sonnet","banana","gpro","audio","omni2","lyria"]
	s.owned=C.MODELS.keys()
	s.party=crew
	s.skills=["spec","docs","agents","search","design"]
	s.plans={"openai":3,"google":2}
	for area in Story.CHAPTERS.size():
		s.area=area
		s.visited.append(area)
		var chapter=Story.CHAPTERS[area]
		g.book.open("journal")
		for slot in Story.PER_DISTRICT:
			g.book.index=slot
			g.book.page=slot/g.book.PER_PAGE
			await draw("guide")
		await draw("intro")
		await dialogue(chapter.intro)
		g.junction.open(area)
		await draw("junction")
		for i in 3:
			s.postcards.append(Story.id(area,i))
			g.notice("Postcard   /   $12.00",chapter.notes[i],func():pass,"ticket")
			await draw("notice")
		for slot in Story.PER_DISTRICT:
			if slot==7:
				g.book.open("journal")
				await draw("guide")
				s.switches.append(area)
			var job = Story.contract(area,slot)
			g.book.open("journal")
			g.book.index=slot
			g.book.page=slot/g.book.PER_PAGE
			await draw("guide")
			g.job=job
			g.speak(job.name,job.speech,func():pass)
			await dialogue(g.pages)
			await draw("offer")
			s.party=["oss"]
			g.show_mode("offer")
			await draw("offer")
			s.party=crew
			if not job.rival.is_empty():
				s.skills.erase("agents")
				g.show_mode("offer")
				await draw("offer")
				s.skills.append("agents")
			g.battle=Battle.new(job,s,5567)
			g.duel.begin()
			for k in job.tasks.size():
				g.battle.player.index=k
				g.duel._menu()
				await draw("battle")
			await sample_turn(job,s)
			g.speak(job.name,job.reply,func():pass)
			await dialogue(g.pages)
			s.done[job.id]=job.limit
		g.job=Story.contract(area,7)
		await draw("decision")
		for reply in chapter.replies:
			await dialogue([["Marigold",reply],["Pip",chapter.outro]])
		s.seals.append(area%2)
		g.album_index=area
		await draw("album")
		g.book.open("journal")
		for i in 13:
			g.book.index=i
			g.book.page=i/g.book.PER_PAGE
			await draw("guide")
	for votes in [2,6,11]:
		s.seals=range(12).map(func(n):return 0 if n<votes else 1)
		await draw("ending")
	for tab in g.book.TABS:
		g.book.open(tab)
		await draw("guide")
		if tab in ["map","journal"]:continue
		for i in g.book.current.size():
			g.book.index=i
			g.book.page=i/g.book.PER_PAGE
			await draw("guide")
			if tab=="party":
				g.book.inspect_model(g.book.current[i],i%2==0)
				await draw("guide")
				g.choose("back")
	var job=Story.contract(11,7)
	job.tasks=[C.task_from_text("c10 Benchmark a long sequence of requests",10.0,11)]
	for id in C.MODELS:
		s.party=[id]
		s.plans[C.MODELS[id].provider]=3
		g.battle=Battle.new(job,s,991)
		g.battle.player.usage[C.MODELS[id].provider]=9887
		g.duel.begin()
		await draw("battle")
		g.duel.choose("pick/"+id)
		await draw("battle")
		for effort in C.MODELS[id].efforts:
			g.duel.choose("pick/"+effort)
			await draw("battle")
			g.duel.back()
	g.queue_free()
	await process_frame
	print("Layout: %d live panels, %d failures" % [frames,failed])
	quit(1 if failed else 0)
