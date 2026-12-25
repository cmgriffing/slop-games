extends SceneTree
## Play with live fades, normal turn timing and music. The checkpoint is isolated.
const Game = preload("res://game/main.tscn")
const Store = preload("res://game/core/checkpoint.gd")
var game
var path=OS.get_temp_dir().path_join("marigold-fade-%d.sav" % OS.get_process_id())
var checks=0
var failures=0

func _initialize():run.call_deferred()

func expect(ok, label):
	checks+=1
	if not ok:
		printerr("FAILED ",label," (",game.mode,")")
		failures+=1

func ready_for_input():
	await process_frame
	while game.input_delay>0 or game.crossing:await process_frame
	await process_frame
	expect(game.curtain.modulate.a<0.001,"unobstructed viewport")

func run():
	game=Game.instantiate()
	game.tests=true
	game.checkpoint=Store.new(path)
	root.add_child(game)
	# The normal game now owns its transitions. Keep input and preferences isolated.
	game.set_process_input(false)
	game.tests=false
	game.audio.configure(game.options,false)
	await ready_for_input()
	game.choose("new")
	expect(game.crossing,"new game fades")
	game.choose("new")
	await ready_for_input()
	expect(game.mode=="intro" and game.current_track=="hill","home arrival")
	game.choose("advance")
	game.choose("skip")
	game.choose("navigate")
	for i in 200:
		if game.mode!="walk":break
		await physics_frame
	expect(game.mode=="dialogue" and game.job.get("name")=="June","auto arrival")
	if game.mode!="dialogue":
		finish()
		return
	game.choose("skip")
	game.choose("start")
	expect(game.crossing,"start fades")
	await ready_for_input()
	expect(game.mode=="battle" and game.arena.camera.current and not game.city.visible,"battle takes camera")
	game.battle.rng.seed=191
	game.choose("pick/oss")
	game.choose("pick/medium")
	await create_timer(0.22).timeout
	game._request_close()
	await ready_for_input()
	var elapsed=game.duel.timer
	await create_timer(0.2).timeout
	expect(game.mode=="confirm" and game.duel.timer==elapsed,"close prompt pauses active turn")
	game._cancel()
	await ready_for_input()
	expect(game.mode=="battle" and game.duel.busy,"restore active turn")
	while game.duel.busy:await process_frame
	expect(game.battle.turn==1 and game.career.s.cash==1247,"resume without another charge")
	game.duel.back()
	game.choose("leave")
	game.choose("return")
	await ready_for_input()
	expect(game.mode=="walk" and game.city.visible and game.city.camera.current,"return to city")
	expect(game.current_track=="hill" and game.audio.track=="hill","restore district music")
	game.career.s.seals=[0]
	game.travel(1)
	await ready_for_input()
	expect(game.mode=="intro" and game.career.s.area==1 and game.current_track=="market","first visit by cable car")
	game.choose("advance")
	game.choose("skip")
	game.recover()
	await ready_for_input()
	expect(game.mode=="walk" and game.career.s.area==0 and game.career.s.cash==1400,"restore starting checkpoint")
	expect(game.city.camera.current and not game.arena and not game.room,"no stale scene after rollback")
	finish()

func finish():
	for suffix in ["",".bak",".new"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)
	game.audio.shutdown()
	game.queue_free()
	await create_timer(0.2).timeout
	print("Transitions: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
