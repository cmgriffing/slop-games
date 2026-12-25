extends Node
## Scene director. Persistent data lives in Career. Battle and street state are transient.
const Career = preload("res://game/core/career.gd")
const Store = preload("res://game/core/checkpoint.gd")
const Story = preload("res://game/core/campaign.gd")
const C = preload("res://game/core/catalog.gd")
const Battle = preload("res://game/core/battle.gd")
const Plan = preload("res://game/world/plan.gd")
const City = preload("res://game/world/city.gd")
const Hud = preload("res://game/ui/hud.gd")
const Book = preload("res://game/ui/guide.gd")
const Duel = preload("res://game/ui/duel.gd")
const Junction = preload("res://game/ui/junction.gd")
const MedalView = preload("res://game/ui/medal_view.gd")
const Stage = preload("res://game/world/arena.gd")
const Workspace = preload("res://game/world/workspace.gd")
const Finale = preload("res://game/world/finale.gd")
const Audio = preload("res://game/core/audio.gd")
const CONFIG = "user://preferences.cfg"

var career = Career.new()
var checkpoint = Store.new()
var resume_data = {}
var memory_only = false
var browser
var options = {"music":true,"sfx":true,"motion":true,"quality":true,"fullscreen":false}
var tests = false
var mode := "title"
var previous := ""
var city
var arena
var room
var battle
var audio
var hud
var book
var duel
var junction
var turntable
var album_index = 0
var ui
var curtain: ColorRect
var crossing := false
var input_delay := 0.0
var menu_origin := "walk"
var guide_origin := "walk"
var return_mode := "walk"
var note = {}
var pages = []
var page = 0
var on_next: Callable
var job = {}
var opening_cost = -1
var site_kind := ""
var latest := ""
var parcel: int:
	get:return career.s.get("parcel",-1)
	set(value):career.s.parcel=value
var courier: bool:
	get:return parcel>=0
var toast_time = 0.0
var toast := ""
var current_track := ""
var tracked := {}
var tracking_district := -1
var hold_repeat := 0.0
var gamepad := false
var quit_return = {}
var quitting = false

func _ready():
	if not tests:
		get_tree().auto_accept_quit=false
		var prefs = ConfigFile.new()
		if prefs.load(CONFIG) == OK:
			for key in options:
				options[key] = bool(prefs.get_value("settings",key,true if key!="fullscreen" else false))
		if OS.has_feature("web"):
			browser = preload("res://game/core/browser.gd").new()
			options.fullscreen = false
			_web_quality()
		elif options.fullscreen:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	audio = Audio.new()
	add_child(audio)
	_configure_audio()
	turntable = MedalView.new()
	add_child(turntable)
	var layer = CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	book = Book.new()
	duel = Duel.new()
	junction = Junction.new()
	for panel in [hud,book,duel,junction]:
		panel.g = self
		layer.add_child(panel)
		panel.hide()
	curtain = ColorRect.new()
	layer.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.color = Color("101931")
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.modulate.a = 0.0
	_title()

func _title():
	_free_stage()
	if city:
		city.queue_free()
		city = null
	_clear_tracking()
	if not memory_only:
		resume_data = checkpoint.restore()
	show_mode("title")
	if checkpoint.recovered:
		say("Recovered the previous intact checkpoint.")
	play_music("home")

func show_mode(next: String, focus: String = ""):
	previous = mode
	mode = next
	if mode=="offer":
		opening_cost=-1
		if career.blocked(job).is_empty():
			opening_cost=Battle.new(job,career.s,0).lowest_price()
	if mode=="decision":turntable.display(job.area,options.motion)
	elif mode=="album":turntable.display(album_index,options.motion)
	elif mode=="guide" and book.chip!="":turntable.show_model(book.chip,options.motion)
	elif turntable.coin:turntable.display(-1,false)
	if mode in ["site","ending"] and not room:
		room = Workspace.new() if mode=="site" else Finale.new()
		add_child(room)
		city.hide()
		city.process_mode=Node.PROCESS_MODE_DISABLED
		if mode=="ending":
			room.setup(career.s,options.quality,options.motion)
			play_music("home")
		else:
			room.setup(career.s,site_kind=="home",options.quality,options.motion)
			play_music("home" if site_kind=="home" else "market")
	elif room and mode in ["title","walk","intro","dialogue"]:
		room.queue_free()
		room=null
		if city:
			city.show()
			city.process_mode=Node.PROCESS_MODE_INHERIT
			city.camera.current=true
			_world_music()
	if ui:ui.hide()
	match mode:
		"guide":ui = book
		"battle":ui = duel
		"junction":ui = junction
		_:ui = hud
	ui.show()
	ui.selection = focus
	ui.hover = ""
	ui.actions.clear()
	ui.queue_redraw()
	if city:
		if mode == "walk":
			city.unfreeze()
		else:
			city.halt()
		city.paused = mode in ["guide","pause","settings","help","battle","junction","decision","album"]
	if mode!="walk":toast_time = 0
	latest=""
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	input_delay = 0.062

func _process(delta):
	if not ui:return
	if browser and mode=="settings":
		# Escape and browser chrome can exit fullscreen independently of the game.
		options.fullscreen = DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
	if mode in ["walk","offer","dialogue","battle","junction","guide","intro","decision","site"] and city:
		career.s.seconds += delta
	input_delay = maxf(0.0,input_delay-delta)
	toast_time = maxf(0.0,toast_time-delta)
	ui.time += delta
	ui.queue_redraw()
	if mode == "battle" and duel.busy:
		duel.tick(delta)
	if mode != "walk" and not crossing and input_delay == 0:
		_controller_nav(delta)

func _physics_process(delta):
	if mode=="walk" and city and not crossing:
		var move = Vector2(
			float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
			float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
		var stick = _stick()
		if stick.length_squared()>0.08:move=stick
		city.step(delta,move,Input.is_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0,JOY_BUTTON_X))

func _stick() -> Vector2:
	var v = Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))
	if Input.is_joy_button_pressed(0,JOY_BUTTON_DPAD_RIGHT):v.x = 1.0
	if Input.is_joy_button_pressed(0,JOY_BUTTON_DPAD_LEFT):v.x = -1.0
	if Input.is_joy_button_pressed(0,JOY_BUTTON_DPAD_UP):v.y = -1.0
	if Input.is_joy_button_pressed(0,JOY_BUTTON_DPAD_DOWN):v.y = 1.0
	return v

func _controller_nav(delta):
	var v = _stick()
	if v.length()<0.51:
		hold_repeat = 0.0
		return
	hold_repeat -= delta
	if hold_repeat <= 0.0:
		_direction(Vector2(signf(v.x),0.0) if absf(v.x)>absf(v.y) else Vector2(0.0,signf(v.y)))
		hold_repeat = 0.204

func _input(event):
	if crossing or not ui or (mode=="battle" and duel.busy):return
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value)>0.45):
		gamepad=true
		ui.hover=""
	elif event is InputEventMouse or event is InputEventKey:
		gamepad=false
	if event is InputEventMouseMotion:
		ui.mouse = event.position
		ui.hover = ui.at(event.position)
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if ui.hover!="" else Input.CURSOR_ARROW)
		if ui.hover!="" and ui.hover!=latest:
			audio.fx("move")
		latest = ui.hover
		return
	if input_delay>0:return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_back()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var id = ui.at(event.position)
			if id!="":
				choose(id)
			elif mode=="walk":
				city.click(event.position)
			elif mode=="dialogue":
				choose("advance")
		elif mode=="guide" and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			book.scroll(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
	elif event is InputEventKey and event.pressed and not event.echo:
		var key = event.keycode
		if key in [KEY_ESCAPE,KEY_BACKSPACE]:
			_back()
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E,KEY_Z]:
			_activate()
		elif key==KEY_F11:
			_setting("fullscreen")
		elif mode=="walk":
			match key:
				KEY_TAB,KEY_P:choose("book")
				KEY_M:choose("map")
				KEY_B:choose("store")
				KEY_R:choose("navigate")
		elif mode=="junction" and key==KEY_H:choose("hint")
		elif mode=="guide" and key in [KEY_Q,KEY_TAB,KEY_BRACKETLEFT,KEY_BRACKETRIGHT]:
			book.next_tab(-1 if key in [KEY_Q,KEY_BRACKETLEFT] else 1)
		elif mode=="guide" and key in [KEY_PAGEDOWN,KEY_PAGEUP]:
			book.scroll(1 if key==KEY_PAGEDOWN else -1)
		elif mode=="battle" and key==KEY_F:
			choose("quick")
		elif mode=="battle" and key>=KEY_1 and key<=KEY_6:
			var n = key-KEY_1
			if n<duel.shortcuts.size() and duel.shortcuts[n]!="":
				choose(duel.shortcuts[n])
		else:
			match key:
				KEY_UP,KEY_W:_direction(Vector2.UP)
				KEY_DOWN,KEY_S:_direction(Vector2.DOWN)
				KEY_LEFT,KEY_A:_direction(Vector2.LEFT)
				KEY_RIGHT,KEY_D:_direction(Vector2.RIGHT)
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_A:_activate()
			JOY_BUTTON_B:_back()
			JOY_BUTTON_START:_back()
			JOY_BUTTON_Y:
				if mode=="walk":choose("book")
				elif mode=="junction":choose("hint")
			JOY_BUTTON_X:
				if mode=="battle":choose("quick")
			JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER:
				var forward = event.button_index==JOY_BUTTON_RIGHT_SHOULDER
				if mode=="guide":book.next_tab(1 if forward else -1)
				elif mode=="walk":choose("map" if forward else "navigate")

func _direction(v: Vector2):
	audio.fx("move")
	if mode=="junction":
		junction.move(v)
	elif mode=="album" and v.x:
		choose("seal/"+str(posmod(album_index+int(v.x),career.s.seals.size())))
	else:
		ui.navigate(v)

func _activate():
	match mode:
		"walk":choose("interact")
		"junction":junction.activate()
		_:choose(ui.chosen())

func _back():
	audio.fx("back")
	match mode:
		"walk":show_mode("pause")
		"title":
			if not browser:confirm("Quit game?","Exit Gotta Prompt Them All?","Quit",_quit)
		"pause","site","offer","junction":show_mode("walk")
		"guide":book.back()
		"album":
			book.open("career")
			book.selection="album"
		"battle":duel.back()
		"dialogue":choose("skip")
		"settings","help":show_mode(menu_origin)
		"confirm":_cancel()
		"notice","intro","ending":choose("advance")

func choose(id: String):
	if id=="" or crossing:return
	audio.fx("ok")
	if mode=="guide":
		book.choose(id)
		return
	if mode=="battle":
		duel.choose(id)
		return
	if mode=="junction":
		junction.choose(id)
		return
	if id.begins_with("setting/"):
		_setting(id.get_slice("/",1))
	elif id.begins_with("point/"):
		var index = int(id.get_slice("/",1))
		if index < city.landmarks.size():
			navigate(city.landmarks[index])
	elif id.begins_with("vote/"):
		_decide(int(id.get_slice("/",1)))
	elif mode=="album" and id.begins_with("seal/"):
		var index=int(id.get_slice("/",1))
		if index>=0 and index<career.s.seals.size():
			album_index=index
			turntable.display(index,options.motion)
			ui.selection=id
	else:
		match id:
			"new":
				if resume_data.is_empty():
					new_game()
				else:
					confirm("Start over?","Starting at home will replace your current saved run, including the collection and all seals.","Start over",new_game)
			"continue":recover()
			"accept":on_next.call()
			"cancel":_cancel()
			"back":_back()
			"advance","skip":
				if mode=="dialogue" and page+1<pages.size() and id!="skip":
					page += 1
					input_delay = 0.045
				else:
					on_next.call()
			"pause":show_mode("pause")
			"leave":confirm("Return to title?","You’ll lose progress since your last home or café save.","Title screen",_title)
			"reload":confirm("Reload checkpoint?","This replaces unsaved progress with your last checkpoint.","Reload",recover)
			"help","settings":
				menu_origin = mode
				show_mode(id)
			"book","store","party","map","skills":
				guide_origin = mode
				book.open({"book":"career","store":"models","party":"party","map":"map","skills":"skills"}[id])
			"interact":
				var point = city.nearest()
				if not point.is_empty():
					interact(point)
				else:
					say("Walk closer to a person or landmark.")
			"navigate":navigate(destination())
			"start":start_battle()
			"save":_save()
			"courier":_courier()

func _web_quality():
	get_viewport().msaa_3d = Viewport.MSAA_2X if options.quality else Viewport.MSAA_DISABLED

func _configure_audio():
	# A headless run has no listener and may end without a mixer drain on --quit-after.
	# Audio and shutdown tests start the players explicitly.
	audio.configure(options,tests or DisplayServer.get_name()=="headless")

func _setting(key: String):
	if browser and key=="fullscreen":
		if not browser.fullscreen_supported():return
		options.fullscreen = DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
	options[key] = not options[key]
	if key=="fullscreen" and not tests:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if options.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		if browser:return
	if browser and key=="quality":_web_quality()
	if city:
		city.reduced = not options.motion
		if key=="quality":
			var position = city.player
			var yaw = city.kit.rotation.y
			city.queue_free()
			_create_city(position)
			city.kit.rotation.y = yaw
	_configure_audio()
	if not tests:
		var config = ConfigFile.new()
		for k in options:
			if browser and k=="fullscreen":continue
			config.set_value("settings",k,options[k])
		config.save(CONFIG)
	if mode=="settings":ui.selection = "setting/"+key

func say(message: String, duration: float = 2.9):
	toast = message
	toast_time = duration

func notice(title: String, text: String, follow: Callable, symbol: String = "spark", caption: String = "Continue"):
	note = {"title":title,"text":text,"icon":symbol,"button":caption}
	on_next = follow
	show_mode("notice")

func confirm(title: String, text: String, action: String, follow: Callable):
	return_mode = mode
	note = {"title":title,"text":text,"button":action}
	on_next = follow
	show_mode("confirm")

func _notification(what: int):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and not browser and not tests and ui:
		_request_close()

func _request_close():
	if quitting or not quit_return.is_empty():return
	if not city:
		_quit()
		return
	if crossing:
		await get_tree().process_frame
		_request_close()
		return
	# Preserve a dialogue continuation or in-progress turn across a window-close prompt.
	quit_return={"mode":mode,"selection":ui.selection,"note":note,"action":on_next,"parent":return_mode}
	confirm("Quit game?","Progress since your last home or café save will be lost.","Quit",_quit)

func _cancel():
	if quit_return.is_empty():
		show_mode(return_mode)
		return
	var resume=quit_return
	quit_return={}
	note=resume.note
	on_next=resume.action
	return_mode=resume.parent
	show_mode(resume.mode,resume.selection)

func _quit():
	if quitting:return
	quitting=true
	crossing=true
	audio.shutdown()
	# Give the audio mixer time to release its streaming buffers before exit.
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()

func dialogue(lines: Array, follow: Callable):
	pages = lines
	page = 0
	on_next = follow
	show_mode("dialogue")

func speak(who: String, words: String, follow: Callable):
	var rows = []
	for line in words.split("|"):
		rows.append([who,line])
	dialogue(rows,follow)

func play_music(track: String):
	current_track = track
	audio.set_track(track)

func _transition(change: Callable):
	# Paint the trip before the browser builds the first district and its shaders.
	# With motion disabled the player still needs a frame of loading feedback.
	if browser and not city:
		crossing = true
		browser.enter_city(Story.CHAPTERS[career.s.area].name)
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
		change.call()
		crossing = false
		return
	if tests or not options.motion:
		change.call()
		return
	crossing = true
	var tween = create_tween()
	tween.tween_property(curtain,"modulate:a",1.0,0.15)
	tween.tween_callback(change)
	tween.tween_interval(0.064)
	tween.tween_property(curtain,"modulate:a",0.0,0.225)
	tween.tween_callback(func():crossing=false)

func new_game():
	career.fresh()
	_clear_tracking()
	career.s.visited.append(0)
	var saved = checkpoint.save(career.s,Plan.SPAWN)
	memory_only = not saved
	if saved:resume_data = checkpoint.restore()
	else:resume_data = career.s.duplicate(true)
	_transition(func():
		_create_city(Plan.SPAWN)
		if saved and browser and not browser.persistent:
			notice("Temporary session","This browser blocked storage. Home and café checkpoints work until you close or reload this tab. Allow site data to keep saves between visits.",_intro)
		elif saved:_intro()
		else:notice("Home is offline","The initial save could not be written. This run can recover only in memory. Try saving at a café.",_intro)
	)

func recover():
	var saved = {} if memory_only else checkpoint.restore()
	if saved.is_empty():
		if resume_data.is_empty():
			notice("No checkpoint","There’s no readable checkpoint for this run.",_title)
			return
		saved = resume_data.duplicate(true)
	career.s = saved
	resume_data = saved.duplicate(true)
	_clear_tracking()
	_transition(func():
		_free_stage()
		if city:city.queue_free()
		_create_city(Plan.SPAWN if saved.site=="home" else Plan.CAFE+Vector2(0,1.41))
		show_mode("walk")
		say("Restored at " + ("home" if saved.site=="home" else "the internet café") + "   ·   "+C.money(saved.cash))
	)

func _save():
	if not checkpoint.save(career.s,city.player):
		notice("Save unavailable","Stand near your front door or an internet café. Check that Godot can write to your saves folder.",func():show_mode("walk"))
		return
	memory_only = false
	resume_data = checkpoint.restore()
	audio.fx("save")
	show_mode("walk")
	if browser and not browser.persistent:
		say("Saved for this tab only   ·   Browser storage is blocked",4.0)
	else:
		say("Game saved   ·   "+Story.CHAPTERS[career.s.area].name+"   /   "+career.playtime())


func _create_city(at: Vector2):
	city = City.new()
	add_child(city)
	city.setup(career.s,at,options.quality,not options.motion)
	city.reached.connect(interact)
	city.footstep.connect(func():audio.fx("step"))
	city.streets.street_sound.connect(audio.fx)
	_world_music()

func _world_music():
	play_music(["hill","market","bay","park","market","night","hill","park","night","market","night","bay"][career.s.area])

func _intro():
	var chapter = Story.CHAPTERS[career.s.area]
	city.begin_chapter()
	on_next = func():
		city.begin_dialogue()
		dialogue(chapter.intro,func():
			show_mode("walk")
			if career.s.area==0:say("Follow the gold star   ·   R to walk to June",4.25)
		)
	show_mode("intro")

func travel(area: int, by_tram: bool = true):
	if area<0 or area>=Story.CHAPTERS.size() or area>career.district():
		say("Earn the next council seal to open that route.")
		return
	if courier:
		say("Deliver the parcel before leaving this district.")
		return
	if area == career.s.area:
		show_mode("walk")
		return
	var start = Plan.TRAM+Vector2(-1.23,-0.34)
	if not by_tram:
		start = Vector2(-19.77 if area>career.s.area else 19.77,0.0)
	_transition(func():
		var first_visit = area not in career.s.visited
		career.s.area = area
		if first_visit:career.s.visited.append(area)
		_clear_tracking()
		city.queue_free()
		_create_city(start)
		if first_visit:_intro()
		else:show_mode("walk")
	)

func _clear_tracking():
	tracked = {}
	tracking_district = -1

func destination() -> Dictionary:
	if courier:
		return city.find("job",parcel)
	if tracking_district==career.s.area and not tracked.is_empty():
		return tracked
	return city.destination()

func objective() -> String:
	if courier:
		return "Delivery   ·   "+city.find("job",parcel).name
	if tracking_district==career.s.area and not tracked.is_empty():
		return "Find "+tracked.name
	return Story.objective(career.s)

func navigate(target: Dictionary):
	if target.is_empty():
		say("No active route. Pick a stop on the map.")
		return
	if target.p.distance_to(city.player)<=Plan.INTERACT:
		interact(target)
	elif not city.walk_to(target.p,target):
		say("Look for another route.")

func track(target: Dictionary):
	if target.is_empty():return
	tracking_district = career.s.area
	tracked = target
	show_mode("walk")
	navigate(target)

func _courier():
	var state = career.s
	if courier:return
	# Alternate between north and south addresses to keep all routes walkable.
	parcel = 3 if state.couriers%2==0 else 9
	if city.find("job",parcel).p.distance_to(city.player)<11.0:
		parcel = 7 if state.couriers%2==0 else 2
	_clear_tracking()
	show_mode("walk")
	say("Parcel for "+city.find("job",parcel).name+"   ·   Earn "+C.money(career.courier_fee()))

func interact(entry: Dictionary):
	if mode!="walk" or crossing or entry.p.distance_to(city.player)>Plan.INTERACT:
		return
	if entry==tracked:_clear_tracking()
	city.halt()
	var area = career.s.area
	match entry.kind:
		"home","cafe":
			site_kind = entry.kind
			show_mode("site")
		"card":
			var tip = career.collect(entry.slot)
			city.refresh()
			audio.fx("save")
			notice("Postcard   /   "+C.money(tip),Story.CHAPTERS[area].notes[entry.slot],func():show_mode("walk"),"ticket")
		"switch":
			if area in career.s.switches:
				say("Signal restored. This relay is online.")
			else:
				junction.open(area)
		"east","west":
			var to = area+(1 if entry.kind=="east" else -1)
			if to<0 or to>Story.FINAL:
				say("End of the Marigold Line. Use the map to ride back.")
			elif to>career.district():
				say("The council seal opens this street. Follow the gold star.")
			else:
				travel(to,false)
		"tram":
			if courier:say("The parcel goes to "+city.find("job",parcel).name+" first.")
			else:
				guide_origin = mode
				book.open("map")
		"job":
			city.focus(entry)
			if courier and entry.slot==parcel:
				var fee = career.courier_fee()
				career.s.cash+=fee
				career.s.couriers+=1
				parcel = -1
				audio.fx("save")
				speak(entry.name,"A parcel from the café! Thanks for bringing it all the way here. Here’s "+C.money(fee)+" for the trip.",func():show_mode("walk"))
				return
			job = Story.contract(area,entry.slot)
			var gate = Story.gate(career.s,area,entry.slot)
			if gate!="":
				speak(job.name,gate+" I’ll be here when you’re ready.",func():show_mode("walk"))
			elif job.id in career.s.done:
				speak(job.name,"We’re all set. Want a practice run? It pays a reduced fee, and the API charges still apply.",func():show_mode("offer"))
			else:
				speak(job.name,job.speech,func():show_mode("offer"))

func start_battle():
	if career.blocked(job)!="":return
	battle = Battle.new(job,career.s)
	if not battle.can_play():
		notice("Out of funds","There isn’t enough for the cheapest compatible turn. Returning to the last checkpoint.",recover,"wallet","Restore save")
		return
	_transition(func():
		city.hide()
		city.process_mode=Node.PROCESS_MODE_DISABLED
		arena=Stage.new()
		add_child(arena)
		arena.setup(job,options.quality,options.motion)
		play_music(Audio.battle_theme(job))
		duel.begin()
	)

func _free_stage():
	if arena:
		arena.queue_free()
		arena = null
	battle = null

func return_from_battle():
	var won = duel.end_state=="won"
	if duel.end_state=="broke":
		recover()
		return
	var repeated = duel.receipt.get("again",false)
	_transition(func():
		_free_stage()
		city.show()
		city.process_mode = Node.PROCESS_MODE_INHERIT
		city.camera.current = true
		_world_music()
		if won and not repeated:
			city.people[job.slot].act("win")
			speak(job.name,job.reply,func():
				if job.boss:show_mode("decision")
				else:
					show_mode("walk")
					if Story.next_stop(career.s)==10:say("The gold junction box is next. Save at a café before the final job.",5.0)
					elif job.slot==0:say("Save at the striped internet café. Find it on the map with M.",4.0)
			)
		else:show_mode("walk")
	)

func _decide(vote: int):
	if not career.choose_seal(job.area,vote):return
	var chapter = Story.CHAPTERS[job.area]
	audio.fx("win")
	dialogue([["Marigold",chapter.replies[vote]],["Pip",chapter.outro]],func():
		if career.s.seals.size()>Story.FINAL:
			on_next = func():_transition(func():show_mode("walk"))
			_transition(func():show_mode("ending"))
		else:
			show_mode("walk")
			say(Story.CHAPTERS[career.district()].name+" opened    /    Save at a café before you go",5.0)
	)

