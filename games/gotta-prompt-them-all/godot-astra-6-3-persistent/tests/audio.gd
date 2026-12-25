extends SceneTree
const Player = preload("res://game/core/audio.gd")
func _initialize():run.call_deferred()

func run():
	var player=Player.new()
	root.add_child(player)
	var options = {"music":true,"sfx":true}
	player.configure(options,false)
	var errors = 0
	var tracks = Player.TRACKS
	var story = preload("res://game/core/campaign.gd")
	for spec in preload("res://game/core/catalog.gd").SPECIALTIES.values():
		if Player.DEPLOY[spec[2]] not in Player.NOTES:errors+=1
	for row in [[0,0,"duel"],[1,7,"council"],[4,1,"sprint"],[6,7,"race"],
			[8,0,"overtime"],[9,7,"marathon"],[11,7,"beacon"]]:
		if Player.battle_theme(story.contract(row[0],row[1]))!=row[2]:
			printerr("Incorrect encounter theme ",row)
			errors+=1
	for id in tracks:
		player.set_track(id)
		var deck=player.decks[player.deck]
		if not deck.playing or not deck.stream.loop or deck.stream.get_length()<15.0:
			printerr("Missing music ",id)
			errors+=1
		await process_frame
	for id in Player.STREETS:
		if not player.positions.has(id):
			printerr("Failed to remember the street track ",id)
			errors+=1
	for id in player.NOTES:
		player.fx(id)
		if player.sounds[id].data.size()<1000:errors+=1
	player.configure(options,true)
	for voice in player.decks+player.cues:
		if voice.playing:errors+=1
	player.configure(options,false)
	await create_timer(0.95).timeout
	if not player.decks[player.deck].playing or player.decks[1-player.deck].playing:errors+=1
	player.shutdown()
	player.queue_free()
	await create_timer(0.25).timeout
	print("Audio: %d tracks, %d cues, %d failures" % [tracks.size(),Player.NOTES.size(),errors])
	quit(1 if errors else 0)
