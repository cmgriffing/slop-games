extends "res://scripts/interface.gd"
const C=preload("res://scripts/content.gd")
const Career=preload("res://scripts/career.gd")
const EncounterView=preload("res://scripts/three/encounter_view.gd")
const Street=preload("res://scripts/street.gd")
const Battle=preload("res://scenes/Encounter.tscn")
var game=Career.new()
var stage:Control
var overlay:Control
var street
var battle
var near_hint:Label
var modal_type=""
var current_job=""
var selected_model=""
var shop_tab=0
var toast=""
var toast_timer=0.0
var sound:AudioStreamPlayer
var main_view="world"

func _exit_tree():
	if is_instance_valid(sound):
		sound.stop()
		sound.stream=null

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	game.restore()
	sound=AudioStreamPlayer.new()
	add_child(sound)
	stage=Control.new()
	put(stage,self,Rect2(0,0,1440,900))
	world()

func tone(high=false):
	if DisplayServer.get_name()=="headless": return
	# Short interface chirps are synthesized locally.
	var wave=AudioStreamWAV.new()
	wave.mix_rate=22050
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	var frames=2205 if high else 1323
	var bytes=PackedByteArray()
	bytes.resize(frames*2)
	for i in frames:
		var t=float(i)/frames
		var hz=540+220*t if high else 340+50*t
		bytes.encode_s16(i*2,int(sin(TAU*hz*i/22050.0)*sin(PI*t)*2200))
	wave.data=bytes
	sound.stream=wave
	sound.play()

func _process(dt):
	if toast_timer>0:
		toast_timer-=dt
		if toast_timer<=0 and is_instance_valid(near_hint): update_hint(street.nearest)

func bar():
	box(stage,Rect2(0,0,1440,86),Color("#151e26"),Color.TRANSPARENT,0)
	box(stage,Rect2(0,85,1440,1),EDGE)
	pic(stage,Rect2(32,23,41,41),"res://assets/icon.svg")
	label(stage,Rect2(86,17,294,50),"Gotta Prompt Them All",30,WHITE,BOLD)
	var tabs=[["world","Overworld",world],["deck","Model deck",open_deck],["journal","Journal",open_journal]]
	for i in tabs.size():
		var tab=tabs[i]
		var x=485+i*153
		var selected=main_view==tab[0]
		var b=button(stage,Rect2(x,22,141,43),"      "+tab[1],tab[2])
		b.add_theme_stylebox_override("normal",style(Color("#263932") if selected else Color.TRANSPARENT,Color("#375246") if selected else Color.TRANSPARENT,6))
		b.add_theme_color_override("font_color",MINT if selected else MUTED)
		icon(b,Rect2(13,12,20,20),tab[0],MINT if selected else MUTED)
	icon(stage,Rect2(1192,30,26,26),"wallet",MINT)
	label(stage,Rect2(1228,26,82,34),"Balance",16,MUTED)
	label(stage,Rect2(1295,18,112,48),"$%.2f"%game.cash,27,MINT,BOLD,HORIZONTAL_ALIGNMENT_RIGHT)

func reset_page(view:String):
	close_modal()
	clear(stage)
	street=null
	near_hint=null
	main_view=view
	box(stage,Rect2(0,0,1440,900),BG,Color.TRANSPARENT,0)
	bar()

func heading(kicker:String,title:String):
	label(stage,Rect2(32,101,900,25),kicker,14,MINT,MONO)
	label(stage,Rect2(30,126,970,58),title,51,WHITE,BOLD)

func keycap(x:float,w:float,key:String,caption:String):
	var b=box(stage,Rect2(x,856,w,25),INNER,EDGE,4)
	label(b,Rect2(0,0,w,25),key,13,WHITE,MONO,HORIZONTAL_ALIGNMENT_CENTER)
	label(stage,Rect2(x+w+8,853,165,31),caption,15,MUTED)

func footer():
	box(stage,Rect2(32,840,1376,1),EDGE)
	if main_view=="world":
		keycap(33,62,"WASD","Move")
		keycap(183,29,"E","Interact")
		keycap(309,29,"M","Model deck")
		keycap(461,29,"J","Journal")
		keycap(585,55,"Q / R","Orbit")
		keycap(713,66,"WHEEL","Zoom")
	else:
		keycap(33,44,"ESC","Overworld")
		keycap(192,45,"TAB","Focus")
		keycap(320,70,"ENTER","Select")
	icon(stage,Rect2(1107,858,19,19),"home",MUTED)
	label(stage,Rect2(1136,850,272,36),"Checkpoint · "+game.last_save,15,MUTED,FACE,HORIZONTAL_ALIGNMENT_RIGHT)

func section(parent:Control,x:int,y:int,symbol:String,words:String,tone_:Color=MUTED):
	icon(parent,Rect2(x,y+3,19,19),symbol,tone_)
	label(parent,Rect2(x+29,y,300,26),words,14,tone_,MONO)

func lead_id() -> String:
	var local=""
	for place in C.PLACES[game.district]:
		if place[0]=="job" and place[1] not in game.cleared:
			if local=="":local=place[1]
			if game.requirements(place[1])=="":return place[1]
	if local!="":return local
	return C.PLACES[game.district][0][1]

func world():
	reset_page("world")
	var d:int=game.district
	street=Street.new()
	put(street,stage,Rect2(0,86,1440,753))
	street.start(game)
	street.arrived.connect(interact)
	street.proximity.connect(update_hint)
	var location=box(stage,Rect2(25,107,351,87),Color("#15242bed"),Color("#687e7c"),8)
	icon(location,Rect2(14,14,17,17),"pin",MINT)
	label(location,Rect2(38,6,292,29),"SAN FRANCISCO  /  DISTRICT 0%d"%(d+1),13,MINT,MONO)
	label(location,Rect2(14,31,324,50),C.DISTRICTS[d],35,WHITE,BOLD)
	var nav=button(stage,Rect2(1222,109,190,43),"     District map",travel)
	icon(nav,Rect2(14,11,21,21),"world",MINT)
	var lead=lead_id()
	var job:Dictionary=game.jobs[lead]
	var objective=box(stage,Rect2(1062,681,350,140),Color("#17252df2"),Color("#627773"),8)
	section(objective,15,9,"flag","CURRENT OBJECTIVE",GOLD)
	label(objective,Rect2(15,40,322,38),job.title,28,WHITE,BOLD)
	for place in C.PLACES[d]:
		if place[1]==lead:
			button(objective,Rect2(15,84,320,41),"Find "+job.name,func():street.walk_to(place))
			break
	var hint=box(stage,Rect2(26,776,519,45),Color("#16262eea"),Color("#5b716e"),6)
	near_hint=label(hint,Rect2(14,0,488,45),"",17,WHITE)
	update_hint([])
	footer()

func provider_bg(provider:String) -> Color:
	return {"deepseek":Color("#3156a2"),"openai":Color("#356559"),"google":Color("#665488"),"anthropic":Color("#8e614c")}.get(provider,INNER)

func update_hint(place:Array):
	if not is_instance_valid(near_hint):return
	if toast_timer>0:near_hint.text=toast
	elif place.is_empty():near_hint.text="Walk up to a client or click their marker"
	else:
		var who=game.jobs[place[1]].name if place[0]=="job" else place[1]
		near_hint.text="[ E ]   "+who

func feedback(words:String):
	toast=words
	toast_timer=3.5
	if is_instance_valid(near_hint):update_hint([])

func close_modal():
	if is_instance_valid(overlay):
		remove_child(overlay)
		overlay.queue_free()
	overlay=null
	if is_instance_valid(stage):stage.process_mode=Node.PROCESS_MODE_INHERIT
	modal_type=""
	if is_instance_valid(street):street.active=true

func modal(w:int,h:int,kind:String,kicker:String,title:String) -> Panel:
	close_modal()
	modal_type=kind
	stage.process_mode=Node.PROCESS_MODE_DISABLED
	if is_instance_valid(street):street.active=false
	overlay=Control.new()
	put(overlay,self,Rect2(0,0,1440,900))
	var shade=box(overlay,Rect2(0,0,1440,900),Color("#081018cf"),Color.TRANSPARENT,0)
	shade.mouse_filter=Control.MOUSE_FILTER_STOP
	var p=box(overlay,Rect2((1440-w)/2.0,(900-h)/2.0,w,h),PANEL,EDGE,12)
	label(p,Rect2(28,20,w-90,25),kicker,14,MINT,MONO)
	label(p,Rect2(27,46,w-92,55),title,39,WHITE,BOLD)
	button(p,Rect2(w-61,24,35,35),"×",close_modal)
	return p

func interact(place:Array):
	if modal_type!="" or not is_instance_valid(street):return
	tone()
	match place[0]:
		"travel":travel()
		"job":contract(place)
		"home","cafe":
			var p=modal(610,320,"save","CHECKPOINT   /   "+C.DISTRICTS[game.district].to_upper(),place[1])
			var desc="Your first apartment. Your diploma is still in its tube, and the rent is due. Back up your career here."
			if place[0]=="cafe":desc="The WiFi is on. Back up your balance, party, and contract history at this internet café."
			label(p,Rect2(28,111,550,79),desc,21,MUTED,FACE,HORIZONTAL_ALIGNMENT_LEFT,true)
			label(p,Rect2(28,193,550,36),"Last checkpoint  ·  "+game.last_save,16,MUTED)
			button(p,Rect2(28,248,553,45),"Save checkpoint",func():
				var ok=game.save_at(place)
				world()
				feedback("Checkpoint saved at "+place[1] if ok else "Checkpoint could not be written.")
				tone(ok),true)

func contract(place:Array):
	current_job=place[1]
	var j:Dictionary=game.jobs[current_job]
	var p=modal(755,445,"contract",j.role.to_upper()+"   /   CONTRACT",j.title)
	box(p,Rect2(28,112,136,224),INNER,EDGE,8)
	var portrait=EncounterView.new()
	put(portrait,p,Rect2(33,118,126,208))
	portrait.headshot(place[3])
	label(p,Rect2(187,111,510,39),j.name,26,WHITE,BOLD)
	label(p,Rect2(187,160,531,89),j.intro,21,MUTED,FACE,HORIZONTAL_ALIGNMENT_LEFT,true)
	label(p,Rect2(188,258,515,35),"%d brief%s    /    $%.2f payout"%[j.tasks.size(),"" if j.tasks.size()==1 else "s",j.reward],17,GOLD,MONO)
	var reason=game.requirements(current_job)
	label(p,Rect2(188,296,530,66),reason if reason else "Your party covers every required modality.",17,CORAL if reason else MINT,FACE,HORIZONTAL_ALIGNMENT_LEFT,true)
	button(p,Rect2(28,372,336,47),"Review model deck",open_deck)
	button(p,Rect2(378,372,349,47),"Start encounter" if reason=="" else "Requirements unmet",begin_battle,true,reason!="")

func travel():
	var p=modal(662,456,"travel","MUNICIPAL TRANSIT","District map")
	for i in C.DISTRICTS.size():
		var y=117+78*i
		var b=button(p,Rect2(27,y,608,61),"",func():
			game.district=i
			var xy=C.POINTS[i][0]
			game.pos=Vector2(xy[0],xy[1])
			world()
			tone(true),false,i==game.district)
		label(b,Rect2(18,0,50,61),"%02d"%(i+1),19,MINT,MONO)
		label(b,Rect2(72,0,350,61),C.DISTRICTS[i],25,WHITE,BOLD)
		label(b,Rect2(450,0,137,61),"You are here" if i==game.district else "Ride  →",16,MUTED,FACE,HORIZONTAL_ALIGNMENT_RIGHT)

func begin_battle():
	if game.requirements(current_job)!="":return
	close_modal()
	if is_instance_valid(street):street.active=false
	stage.hide()
	battle=Battle.instantiate()
	add_child(battle)
	battle.finished.connect(end_battle)
	battle.start(game,current_job)

func end_battle(outcome:String):
	var job:Dictionary=game.jobs[current_job]
	battle.queue_free()
	battle=null
	var msg=""
	var title=""
	if outcome=="broke":
		game=Career.new()
		game.restore()
		title="Out of runway"
		msg="Your API bill exhausted your balance. You’re back at %s with $%.2f."%[game.last_save,game.cash]
	elif outcome=="win":
		if current_job not in game.cleared:game.cleared.append(current_job)
		game.cash=snappedf(game.cash+job.reward,.01)
		title="Contract delivered" if current_job!="final" else "Hackathon champion"
		msg=("%s paid $%.2f. Your balance is now $%.2f."%[job.name,job.reward,game.cash]) if current_job!="final" else "From a new graduate to the Bay Area champion. You earned the $120 prize. The city is yours to explore."
	else:
		title="Outpaced" if outcome=="race" else "Contract closed"
		msg="Your rival shipped first. API charges stand. You can challenge them again." if outcome=="race" else "You returned to the street. Tokens used during the encounter have been billed."
	stage.show()
	world()
	var p=modal(610,295,"result","ENCOUNTER RESULT",title)
	label(p,Rect2(29,108,549,92),msg,21,MUTED,FACE,HORIZONTAL_ALIGNMENT_LEFT,true)
	button(p,Rect2(28,224,554,44),"Return to the district",close_modal,true)
	tone(outcome=="win")

func _unhandled_key_input(e):
	if not e is InputEventKey or not e.pressed or e.echo:return
	if is_instance_valid(battle):return
	if e.keycode==KEY_ESCAPE:
		if modal_type!="":close_modal()
		elif main_view!="world":world()
		get_viewport().set_input_as_handled()
		return
	if modal_type!="":return
	match e.keycode:
		KEY_M:
			if main_view=="deck":world()
			else:open_deck()
		KEY_J:
			if main_view=="journal":world()
			else:open_journal()
		KEY_E:
			if is_instance_valid(street) and not street.nearest.is_empty():interact(street.nearest)
		_:return
	get_viewport().set_input_as_handled()

func open_deck():
	if selected_model=="" or selected_model not in game.models:selected_model=game.party[0]
	reset_page("deck")
	heading("INVENTORY   /   MODEL EXCHANGE","Model deck")
	for i in 3:
		var names=["Models","Skills","Subscriptions"]
		button(stage,Rect2(901+i*172,126,158,43),names[i],func():shop_tab=i;open_deck(),shop_tab==i)
	match shop_tab:
		0:model_market()
		1:skill_market()
		2:plan_market()
	footer()

func model_market():
	var list=box(stage,Rect2(32,203,550,623),PANEL,EDGE)
	section(list,20,16,"deck","MODEL CATALOG")
	var index=0
	for key in game.models:
		var m:Dictionary=game.models[key]
		var b=button(list,Rect2(16,57+index*78,518,66),"",func():selected_model=key;open_deck())
		if selected_model==key:b.add_theme_stylebox_override("normal",style(Color("#263a36"),MINT))
		box(b,Rect2(13,11,44,44),provider_bg(m.provider))
		pic(b,Rect2(21,19,28,28),"res://assets/logos/"+m.provider+".svg")
		label(b,Rect2(72,6,277,31),m.name,24,WHITE,BOLD)
		label(b,Rect2(72,35,270,23),C.PROVIDERS[m.provider],15,MUTED)
		label(b,Rect2(345,8,153,50),"In party" if key in game.party else ("Owned" if key in game.owned else "$%.2f"%m.price),17,MINT if key in game.party else GOLD,FACE,HORIZONTAL_ALIGNMENT_RIGHT)
		index+=1
	var profile:Dictionary=game.models[selected_model]
	var p=box(stage,Rect2(600,203,808,623),PANEL,EDGE)
	section(p,25,18,"chip","MODEL PROFILE")
	label(p,Rect2(24,55,590,62),profile.name,43,WHITE,BOLD)
	pic(p,Rect2(710,28,60,60),"res://assets/logos/"+profile.provider+".svg")
	label(p,Rect2(25,125,750,36),"$%.2f / 1k tokens    ·    %d tokens/sec"%[profile.rate,profile.tps],20,MINT)
	label(p,Rect2(25,176,748,35),"Input    "+", ".join(profile.inputs),19,WHITE)
	label(p,Rect2(25,211,748,35),"Output    "+", ".join(profile.outputs),19,WHITE)
	label(p,Rect2(25,246,748,35),"Effort    "+", ".join(profile.efforts),19,MUTED)
	box(p,Rect2(25,298,755,1),EDGE)
	index=0
	for stat in profile.stats:
		var x=25+(index%2)*384
		var y=316+floori(index/2.0)*44
		label(p,Rect2(x,y,170,36),("Tool calling" if stat=="tool" else str(stat).capitalize()),17,MUTED)
		label(p,Rect2(x+170,y,62,36),"%.1f"%profile.stats[stat],18,WHITE,MONO)
		box(p,Rect2(x+240,y+14,103,8),INNER)
		if profile.stats[stat]>0:box(p,Rect2(x+240,y+14,10.3*profile.stats[stat],8),MINT)
		index+=1
	var owned=selected_model in game.owned
	var equipped=selected_model in game.party
	var blocked=(equipped and game.party.size()==1) or (owned and not equipped and game.party.size()>=3) or (not owned and game.cash<=profile.price)
	var caption="Remove from party" if equipped else ("Equip model" if owned else "Unlock model   ·   $%.2f"%profile.price)
	if blocked:
		if equipped:caption="Keep at least one model equipped"
		elif owned:caption="Party full · remove a model first"
		else:caption="Insufficient balance"
	button(p,Rect2(25,540,755,54),caption,func():
		if equipped:game.party.erase(selected_model)
		elif owned:game.party.append(selected_model)
		else:
			game.cash=snappedf(game.cash-profile.price,.01)
			game.owned.append(selected_model)
			if game.party.size()<3:game.party.append(selected_model)
		tone(true)
		open_deck(),true,blocked)

func skill_market():
	for i in C.SKILLS.size():
		var key=C.SKILLS.keys()[i]
		var skill:Array=C.SKILLS[key]
		var y=204+i*120
		var p=box(stage,Rect2(32,y,1376,105),PANEL,EDGE)
		icon(p,Rect2(22,33,36,36),"chip",MINT)
		label(p,Rect2(80,13,530,42),key,28,WHITE,BOLD)
		label(p,Rect2(80,56,875,35),skill[2]+"   ·   %.2f× tokens"%skill[1],17,MUTED)
		var bought=key in game.skills
		button(p,Rect2(1080,27,269,49),"Purchased" if bought else "Buy skill   ·   $%d"%skill[0],func():
			game.cash=snappedf(game.cash-skill[0],.01)
			game.skills.append(key)
			tone(true)
			open_deck(),false,bought or game.cash<=skill[0])

func plan_market():
	label(stage,Rect2(33,187,1370,44),"Each plan covers one provider. Included tokens refill at the start of every encounter. Overage uses API pricing.",19,MUTED)
	var i=0
	for provider in C.PROVIDERS:
		var p=box(stage,Rect2(32,253+i*139,1376,120),PANEL,EDGE)
		pic(p,Rect2(24,28,53,53),"res://assets/logos/"+provider+".svg")
		label(p,Rect2(102,18,380,45),C.PROVIDERS[provider],29,WHITE,BOLD)
		label(p,Rect2(102,64,390,34),"Current plan  ·  "+game.plans.get(provider,"API billing"),17,MUTED)
		var j=0
		for tier in C.PLANS:
			var info:Array=C.PLANS[tier]
			var old=game.plans.get(provider,"")
			var disabled=game.allowance(provider)>=info[1]
			var price:float=info[0]-(C.PLANS[old][0] if old!="" else 0)
			var caption="%s  ·  %s tokens  ·  $%d"%[tier,info[1],maxf(0.0,price)]
			if disabled:caption=tier+"  ·  "+("Active" if old==tier else "Included")
			button(p,Rect2(624+j*364,35,344,49),caption,func():
				game.cash=snappedf(game.cash-price,.01)
				game.plans[provider]=tier
				tone(true)
				open_deck(),false,disabled or game.cash<=price)
			j+=1
		i+=1

func open_journal():
	reset_page("journal")
	heading("CAREER   /   CONTRACT TRACKER","Field journal")
	badge(stage,Rect2(1193,132,215,36),"%02d / 08 DELIVERED"%game.cleared.size(),MINT)
	for d in 4:
		var p=box(stage,Rect2(32+(d%2)*697,205+floori(d/2.0)*309,680,292),PANEL,EDGE)
		section(p,20,14,"pin","DISTRICT 0%d"%(d+1))
		label(p,Rect2(21,42,635,51),C.DISTRICTS[d],34,WHITE,BOLD)
		var i=0
		for place in C.PLACES[d]:
			if place[0]!="job":continue
			var id=place[1]
			var j:Dictionary=game.jobs[id]
			var done=id in game.cleared
			var why=game.requirements(id)
			var y=98+91*i
			icon(p,Rect2(22,y+12,25,25),"check" if done else ("lock" if why else "job"),MINT if done else GOLD)
			label(p,Rect2(61,y,570,39),j.title,23,WHITE,BOLD)
			label(p,Rect2(61,y+38,590,46),"Delivered  ·  Replay available" if done else (why if why else "%s  ·  $%d reward"%[j.name,j.reward]),16,MUTED,FACE,HORIZONTAL_ALIGNMENT_LEFT,true)
			i+=1
	footer()
