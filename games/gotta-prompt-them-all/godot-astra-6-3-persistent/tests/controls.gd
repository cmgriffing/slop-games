extends SceneTree
## Feed keyboard, mouse and gamepad events to the same viewport the game uses.
const Game = preload("res://game/main.gd")
const Store = preload("res://game/core/checkpoint.gd")
var g
var checks := 0
var failures := 0

func _initialize():
	run.call_deferred()

func idle():
	# Exercise the actual debounce and deferred draw before attempting the next input.
	await process_frame
	while g.input_delay>0 or g.crossing:await process_frame
	await process_frame

func check(ok, why):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAILED ",why," (",g.mode,", ",g.ui.selection,")")

func key(code):
	var input = InputEventKey.new()
	input.keycode=code
	input.pressed=true
	root.push_input(input,true)
	input.pressed=false
	root.push_input(input,true)
	await idle()

func pad(button):
	var input = InputEventJoypadButton.new()
	input.button_index=button
	input.pressed=true
	root.push_input(input,true)
	input.pressed=false
	root.push_input(input,true)
	await idle()

func click(id: String):
	for action in g.ui.actions:
		if action.id!=id:continue
		var hover = InputEventMouseMotion.new()
		hover.position=action.bounds.get_center()
		root.push_input(hover,true)
		var input = InputEventMouseButton.new()
		input.position=hover.position
		input.button_index=MOUSE_BUTTON_LEFT
		input.pressed=true
		root.push_input(input,true)
		input.pressed=false
		root.push_input(input,true)
		await idle()
		return
	check(false,"missing mouse target "+id)

func run():
	g=Game.new()
	g.tests=true
	var path = OS.get_temp_dir()+"/marigold-controls-%d.sav"%OS.get_process_id()
	g.checkpoint=Store.new(path)
	root.add_child(g)
	await idle()
	check(g.ui.chosen()=="new","default new game")
	await key(KEY_DOWN)
	check(g.ui.chosen()=="help","title keyboard navigation")
	await key(KEY_F11)
	check(g.options.fullscreen and g.ui.chosen()=="help","fullscreen shortcut preserves selected action")
	await key(KEY_F11)
	check(not g.options.fullscreen and g.ui.chosen()=="help","return to windowed mode")
	await pad(JOY_BUTTON_A)
	check(g.mode=="help","open manual with gamepad")
	await pad(JOY_BUTTON_B)
	check(g.mode=="title","back to title")
	await key(KEY_ENTER)
	check(g.mode=="intro","begin")
	await click("advance")
	check(g.mode=="dialogue","mouse advance")
	g._request_close()
	await idle()
	check(g.mode=="confirm" and g.ui.chosen()=="cancel","quit defaults to stay")
	await key(KEY_ESCAPE)
	await key(KEY_SPACE)
	check(g.mode=="dialogue" and g.page==1,"preserve dialogue and callback")
	await key(KEY_ESCAPE)
	check(g.mode=="walk","skip rest")
	await key(KEY_E)
	check(g.mode=="site" and g.room!=null and g.room.camera.current,"home workspace")
	await click("book")
	check(g.mode=="guide" and g.book.section=="career","open field guide from room")
	g.career.s.stars=3
	await idle()
	for perk in ["focus","cache","tempo"]:
		await click("add/"+perk)
		check(g.career.s.perks[perk]==1,"distinct mouse hit box for "+perk)
	check(g.career.s.stars==0,"spend three specialization points")
	# Reset the synthetic levels before saving the real starter state.
	g.career.s.perks={"focus":0,"cache":0,"tempo":0}
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(g.book.section=="party","pad tabs")
	await click("chip/oss")
	check(g.turntable.model=="oss" and g.book.chip=="oss","inspect model")
	await key(KEY_TAB)
	check(g.book.section=="party" and g.book.chip=="oss","tab does not bypass preview")
	await pad(JOY_BUTTON_B)
	check(g.book.chip=="" and not g.turntable.coin,"preview closes and releases viewport")
	await key(KEY_TAB)
	check(g.book.section=="models","keyboard tabs")
	await key(KEY_PAGEDOWN)
	check(g.book.page==1,"list page")
	await key(KEY_ESCAPE)
	check(g.mode=="site" and g.room!=null,"return to home")
	await pad(JOY_BUTTON_A)
	check(g.mode=="walk" and not g.room and g.city.camera.current,"return from save")
	await key(KEY_M)
	check(g.mode=="guide" and g.book.section=="map","open city map")
	await click("place/"+str(g.city.landmarks.find(g.city.find("job",0))))
	for i in 140:
		if g.mode!="walk":break
		await physics_frame
	await idle()
	check(g.mode=="dialogue" and g.job.name=="June","map choice triggered correct meeting")
	if g.mode!="dialogue":
		cleanup(path)
		return
	await key(KEY_ESCAPE)
	check(g.mode=="offer" and g.ui.chosen()=="start","eligible job")
	check(g.opening_cost==87,"opening offer minimum")
	var balance=g.career.s.cash
	g.career.s.cash=86
	g.show_mode("offer")
	await idle()
	check(g.ui.chosen()!="start" and g.ui.actions.all(func(a):return a.id!="start"),"warn before an unaffordable attempt")
	g.career.s.plans.openai=1
	g.show_mode("offer")
	await idle()
	check(g.opening_cost==0 and g.ui.chosen()=="start","covered turn despite low funds")
	g.career.s.plans.clear()
	g.career.s.cash=balance
	g.show_mode("offer")
	await idle()
	await key(KEY_ENTER)
	check(g.mode=="battle" and g.duel.phase=="model","Enter begins job")
	if g.mode!="battle":
		cleanup(path)
		return
	g.battle.rng.seed=191
	await key(KEY_1)
	check(g.duel.phase=="effort","number selects first model")
	g._request_close()
	await idle()
	await key(KEY_ESCAPE)
	check(g.mode=="battle" and g.duel.phase=="effort" and g.ui.chosen()=="pick/low","preserve choice after cancel")
	await key(KEY_2)
	check(g.duel.busy and g.career.s.cash==1247,"last choice deploys")
	await key(KEY_1)
	check(g.battle.turn==1,"block repeat input while working")
	for i in 14:
		if g.duel.phase=="result":break
		if g.duel.busy:
			g.duel.tick(3.0)
			await idle()
			continue
		await key(KEY_1)
		await key(KEY_3)
	check(g.duel.end_state=="won","play using keys")
	await pad(JOY_BUTTON_A)
	await key(KEY_ESCAPE)
	check(g.mode=="walk","return to city")
	await pad(JOY_BUTTON_START)
	check(g.mode=="pause","pause game")
	await click("settings")
	await click("setting/motion")
	check(g.city.reduced==true and g.options.motion==false,"reduced motion")
	await click("setting/quality")
	check(g.city.camera.attributes==null and g.city.reduced,"quality rebuild retains motion option")
	await pad(JOY_BUTTON_B)
	await click("reload")
	await key(KEY_RIGHT)
	await key(KEY_ENTER)
	check(g.mode=="walk" and g.career.s.done.is_empty(),"manual rollback")
	await key(KEY_R)
	check(not g.city.intent.is_empty() and g.city.intent.name=="June","R finds objective")
	await roster()
	cleanup(path)

func roster():
	var s=g.career.s
	s.seals=range(11).map(func(i):return i%2)
	s.area=11
	for n in 7:s.done[g.Story.id(11,n)]=16
	s.switches=[11]
	s.owned=["oss","llama","mini","banana","audio","sonnet","omni2","gpro"]
	s.party=s.owned.slice(0,6)
	g.job=g.Story.contract(11,7)
	g.show_mode("offer")
	await idle()
	check(not g.career.blocked(g.job).is_empty() and g.ui.chosen()!="start","block video edit without active compatible model")
	await click("party")
	var target=g.book.current[g.book.index]
	check(target=="omni2","auto select benched model that can edit video")
	await click("swap/"+target)
	check(g.book.swapping==target,"open six active slots")
	await pad(JOY_BUTTON_B)
	check(g.book.swapping=="" and target not in s.party,"cancel means keep current roster")
	await click("swap/"+target)
	await click("replace/mini")
	check(s.party[2]==target and "mini" in s.owned,"equip using correct slot")
	await key(KEY_ESCAPE)
	check(g.mode=="offer" and g.ui.chosen()=="start","compatible party unlocks finale")
	await click("skills")
	check(g.mode=="guide" and g.book.section=="skills" and g.book.current[g.book.index]=="agents","offer links to the racing skill")
	await key(KEY_ESCAPE)
	check(g.mode=="offer" and g.ui.chosen()=="start","return to rival after reading skill")
	await key(KEY_ESCAPE)
	await pad(JOY_BUTTON_Y)
	await click("album")
	check(g.mode=="album" and g.album_index==10,"review latest earned seal")
	await key(KEY_RIGHT)
	check(g.album_index==0 and g.turntable.coin.area==0,"wrap past unearned seal")
	await click("seal/8")
	check(g.album_index==8 and g.turntable.coin.area==8,"inspect a specific seal")
	await pad(JOY_BUTTON_B)
	check(g.mode=="guide" and not g.turntable.coin,"stop preview on close")
	s.cash=77000
	g.book.open("models")
	await idle()
	var stock=g.book.current[g.book.index]
	var expected=s.cash-g.career.model_price(stock)
	await click("buy/"+stock)
	check(s.cash==expected and g.book.chip==stock and g.book.acquired and stock in s.owned,"charged once and preview acquired model")
	await click("slot")
	check(g.book.swapping==stock and not g.turntable.coin,"equip from preview when party full")
	await click("replace/llama")
	check(stock in s.party and g.book.swapping=="" and "llama" not in s.party,"swap from purchase")

func cleanup(path):
	for suffix in ["",".bak",".new"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)
	print("Controls: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
