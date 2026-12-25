extends SceneTree
## Start with the two starter models and $14. Walk, talk, earn, spend and race to the credits.
## Run with -- <seed> [main] [no-cards] [community|grant] to vary the route.
const Game = preload("res://game/main.gd")
const Store = preload("res://game/core/checkpoint.gd")
const Story = preload("res://game/core/campaign.gd")
const C = preload("res://game/core/catalog.gd")
const Strategy = preload("res://tests/strategy.gd")
const Plan = preload("res://game/world/plan.gd")
var game
var store_path = OS.get_temp_dir()+"/marigold-campaign-"+str(OS.get_process_id())+".sav"
var checks := 0
var turns := 0
var losses := 0
var resets := 0
var moves := 0
var frames_walked := 0
var base_seed := 1081
var extras := true
var cards := true
var vote := -1
var cast_seconds := 0.0
var words := 0
var choices := 0
var mistakes := 0
var checkpoints := ""

func _initialize():
	run.call_deferred()

func check(value, what: String) -> bool:
	checks+=1
	if not value:
		printerr("FAILED ",what," in ",game.mode," district ",game.career.s.area)
		mistakes+=1
		return false
	return true

func walk(kind: String, slot: int=0) -> bool:
	var entry = game.city.find(kind,slot)
	if not check(not entry.is_empty(),"find %s %d" % [kind,slot]):return false
	game.navigate(entry)
	for i in 1660:
		if game.mode!="walk":break
		frames_walked+=1
		game.city.step(1.0/60.0,Vector2.ZERO,true)
	if kind=="east":return check(game.mode=="intro","east street opens the next district")
	return check(game.mode!="walk" and game.city.player.distance_to(entry.p)<=Plan.INTERACT,"reach %s %d" % [kind,slot])

func read_dialogue():
	for i in 12:
		if game.mode!="dialogue":break
		words+=game.pages[game.page][1].split(" ",false).size()
		game.choose("advance")

func save_checkpoint():
	if not walk("cafe"):return false
	game.choose("save")
	return check(game.resume_data==game.career.s,"café save roundtrip")

func snapshot(name: String):
	if checkpoints.is_empty():return
	var dest = checkpoints.path_join(name+".sav")
	check(DirAccess.copy_absolute(store_path,dest)==OK,"export test checkpoint")

func deliver():
	if not walk("cafe"):return false
	var cash = game.career.s.cash
	game.choose("courier")
	if not walk("job",game.parcel):return false
	read_dialogue()
	return check(game.mode=="walk" and not game.courier and game.career.s.cash==cash+game.career.courier_fee(),"parcel income")

func prepare(job, retry: int) -> bool:
	var s = game.career.s
	var minimum = Strategy.RESERVES[s.area]
	var budget = minimum * (1.5 if retry>0 else 1.0)
	for i in 60:
		Strategy.stock(game.career)
		var gaps = Strategy.party(game.career,job)
		if gaps.is_empty() and s.cash>=budget:break
		if not gaps.is_empty():
			var candidates = C.MODELS.keys().filter(func(id):
				return C.supports(id,gaps[0]) and C.MODELS[id].district<=s.area and id not in s.owned)
			candidates.sort_custom(func(a,b):return game.career.model_price(a)<game.career.model_price(b))
			if not check(not candidates.is_empty(),"available model for "+str(gaps)):return false
			if s.cash >= game.career.model_price(candidates[0])+minimum:
				game.career.buy_model(candidates[0])
				continue
		if not deliver():return false
	if not check(game.career.blocked(job)=="","unblock "+job.title+" "+game.career.blocked(job)):return false
	return save_checkpoint()

func play_job(job, attempt) -> bool:
	if not prepare(job,attempt):return false
	if job.boss and attempt==0:snapshot("council-%02d"%job.area)
	if not walk("job",job.slot):return false
	read_dialogue()
	if not check(game.mode=="offer" and game.job.id==job.id,"offer "+job.id):return false
	game.choose("start")
	if not check(game.mode=="battle","enter battle"):return false
	game.battle.rng.seed=base_seed+job.area*51681+job.slot*6067+attempt
	for i in job.limit:
		if game.duel.phase=="result":break
		var opt = Strategy.pick(game.battle)
		if not check(not opt.is_empty(),"legal action"):return false
		var cash = game.career.s.cash
		choices+=2
		game.choose("pick/"+opt.id)
		game.choose("pick/"+opt.effort)
		if game.duel.phase=="skill":
			choices+=1
			game.choose("pick/"+opt.skill)
		if not check(game.duel.busy and game.career.s.cash==cash-opt.price,"call quote equals debit"):return false
		cast_seconds+=game.duel.duration
		game.duel.tick(2.5)
		turns+=1
	if not check(game.duel.phase=="result","settled battle"):return false
	var state = game.duel.end_state
	game.choose("return")
	if state=="won":
		read_dialogue()
		if job.boss:
			if not check(game.mode=="decision","council vote"):return false
			game.choose("vote/"+str(job.area%2 if vote==-1 else vote))
			read_dialogue()
		return check(job.id in game.career.s.done,"job recorded")
	losses+=1
	if state=="broke":
		resets+=1
		check(game.career.s==game.resume_data,"recover previous save")
	check(game.mode=="walk","retry from world")
	return false

func switch():
	if not walk("switch"):return false
	var board = game.junction.board
	for i in board.tiles.size():
		for j in 3:
			if board.solved() or board.tiles[i]==board.solution[i]:break
			game.choose("tile/"+str(i))
			moves+=1
	if not check(game.mode=="notice" and board.solved(),"connect all wires"):return false
	game.choose("advance")
	return true

func run():
	var args = OS.get_cmdline_user_args()
	if not args.is_empty():base_seed=int(args[0])
	extras="main" not in args
	cards="no-cards" not in args
	if "community" in args:vote=0
	if "grant" in args:vote=1
	if "snapshots" in args:
		var index = args.find("snapshots")+1
		checkpoints=args[index] if index<args.size() else ""
		if not checkpoints.is_absolute_path() or DirAccess.make_dir_recursive_absolute(checkpoints)!=OK:
			printerr("Pass an absolute directory for test checkpoints")
			quit(1)
			return
	game=Game.new()
	game.tests=true
	game.checkpoint=Store.new(store_path)
	root.add_child(game)
	game.choose("new")
	for a in Story.CHAPTERS.size():
		if not check(game.mode=="intro" and game.career.s.area==a,"enter chapter"):break
		game.choose("advance")
		read_dialogue()
		if cards:
			for i in 3:
				if not walk("card",i):break
				words+=Story.CHAPTERS[a].notes[i].split(" ",false).size()
				game.choose("advance")
		var order = [0,1,2,8,3,4,5,6,9,7] if extras else range(8)
		var start_turns=turns
		var start_lost=losses
		var couriers=game.career.s.couriers
		for slot in order:
			if slot==7:
				if not check(Story.gate(game.career.s,a,7)!="","junction gates boss") or not switch():break
				if not check(game.city.council.active and game.city.council.ready_count==7,"council is visibly ready"):break
			var job=Story.contract(a,slot)
			var attempt=0
			while not play_job(job,attempt):
				attempt+=1
				if mistakes>0 or not check(attempt<24,"attempt limit on "+job.id):break
				await process_frame
			if mistakes:break
			await process_frame
		var s = game.career.s
		print("%s   %d turns, %d losses, %d parcels, %s, %d models, %s" % [Story.CHAPTERS[a].name,
			turns-start_turns,losses-start_lost,s.couriers-couriers,C.money(s.cash),s.owned.size(),str(s.party)])
		if mistakes or not check(s.seals.size()==a+1,"seal progression"):break
		if a==Story.FINAL:
			check(game.mode=="ending","reach credits")
			game.choose("advance")
		check(game.city.council.earned.visible,"council reflects choice")
		if not save_checkpoint():break
		if a==Story.FINAL:snapshot("ending")
		if a<Story.FINAL:
			if not walk("east"):break
	check(game.career.s.done.size()==(120 if extras else 96),"completed route")
	check(game.career.s.postcards.size()==(36 if cards else 0) and game.career.s.switches.size()==12,"district completion")
	check(game.career.community()==[12,0,6][vote],"choices preserved at ending")
	print("Pacing: %d calls to choose a model, effort or skill, %.0fs normal effects, %d conversation and postcard words, %d community votes." % [
		choices,cast_seconds,words,game.career.community()])
	print("Campaign: %d checks, %d failures. %d jobs, %d turns, %d losses (%d rollbacks), %d parcels, %d tile rotations, %.0fs walking." % [
		checks,mistakes,game.career.s.done.size(),turns,losses,resets,game.career.s.couriers,moves,frames_walked/60.0])
	game.queue_free()
	await process_frame
	for suffix in ["",".bak",".new"]:
		if FileAccess.file_exists(store_path+suffix):DirAccess.remove_absolute(store_path+suffix)
	quit(1 if mistakes else 0)
