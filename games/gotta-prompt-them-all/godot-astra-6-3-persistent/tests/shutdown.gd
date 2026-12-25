extends SceneTree
## Run the normal quit prompt while music streams. Do not force an engine exit.
const Game = preload("res://game/main.gd")
const Store = preload("res://game/core/checkpoint.gd")

func _initialize():
	run.call_deferred()

func run():
	var game=Game.new()
	game.tests=true
	game.checkpoint=Store.new(OS.get_temp_dir().path_join("marigold-quit-%d.sav"%OS.get_process_id()))
	root.add_child(game)
	game.audio.configure(game.options,false)
	await create_timer(0.25).timeout
	if not game.audio.decks[game.audio.deck].playing:
		printerr("No title audio")
		quit(1)
		return
	game._back()
	await create_timer(0.18).timeout
	assert(game.mode=="confirm")
	game.choose("accept")
	await process_frame
	assert(game.crossing and game.quitting)
	for voice in game.audio.decks+game.audio.cues:
		assert(not voice.playing and not voice.stream)
	print("Shutdown: audio released on normal quit.")
