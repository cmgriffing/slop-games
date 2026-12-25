extends "res://game/ui/ink.gd"
## Title, streets, conversations and checkpoint interactions.

const Seal = preload("res://game/world/seal.gd")
const ART = preload("res://assets/art/homeward.png")
const HINTS = [
	["Walk the city", "Move with WASD, arrows, or the left stick. Hold Shift to run. Click a street or a marker to walk there. E, Space, Enter or the bottom controller button interacts."],
	["Build your party", "Tab opens the field guide. B opens the shop. Choose up to six models in Party. Cover every task in a job. Look for separate input and output abilities."],
	["Ship each task", "Choose a model, then effort and an optional skill. The final choice spends immediately. A miss still costs tokens. Switch providers between turns for 12% extra work."],
	["Watch your balance", "Plans cover a shared pool per provider each encounter. Orange overage prices are real deductions from Kit’s wallet. A rival can also run out of cash."],
	["Keep a checkpoint", "Save at Home or the mint internet cafés. Insolvency restores that save. Lost races and missed deadlines cost the API fees you spent. Deliver parcels from a café to earn cash."],
	["Win the city", "Follow gold markers, beat the council and earn a seal in each district. Repair the gold junction box before the chair’s test. Blue jobs and postcards are optional."],
]
var menu_open = false
var clock_line = 0.0
var fade_tex: GradientTexture2D

func _ready():
	super()
	var grad = Gradient.new()
	grad.colors = PackedColorArray([Color(0.022,0.064,0.176,0.68),Color(0.025,0.045,0.14,0)])
	fade_tex = GradientTexture2D.new()
	fade_tex.gradient = grad
	fade_tex.fill_from = Vector2(0,1)
	fade_tex.fill_to = Vector2(0,0)

func _paint():
	var title_bg = g.city == null
	if title_bg:
		_title_art()
		# When the canvas itself is fullscreen the page's loading art is behind it.
		if g.browser and g.crossing:
			panel(rect(86,638,522,142))
			icon("marker",Vector2(134,685),32,GOLD)
			label(Story.CHAPTERS[g.career.s.area].name,rect(169,655,406,60),31,PAPER,HEAD)
			label("Preparing the streets and lighting…",rect(119,715,453,42),23,AQUA)
			return
	if g.mode=="title":
		_title()
	elif g.mode=="walk":
		_walk()
	elif g.mode=="dialogue":
		_dialogue()
	elif g.mode=="offer":
		_offer()
	elif g.mode=="site":
		_site()
	elif g.mode=="album":
		_album()
	elif g.mode=="decision":
		_decision()
	elif g.mode=="help":
		_help()
	elif g.mode=="settings":
		_settings()
	elif g.mode=="pause":
		_pause()
	elif g.mode=="notice":
		_notice()
	elif g.mode=="confirm":
		_confirm()
	elif g.mode=="ending":
		_ending()
	elif g.mode=="intro":
		_chapter()
	if g.toast_time>0:
		var w = clampf(width_of(g.toast,23,HEAVY)+92,220,1160)
		var r = rect(800-w*0.5,112,w,56)
		box(r,INK,28,AQUA,2,8)
		icon("spark",Vector2(r.position.x+32,r.get_center().y),24,AQUA)
		label(g.toast,r.grow_individual(-54,0,-29,0),23,PAPER,HEAVY,CENTER)

func _title_art():
	draw_texture_rect(ART,SCREEN,false)
	draw_texture_rect(fade_tex,rect(0,426,1600,474),false)
	# Slow foreground leaves, with individual spin and fall times.
	if not g.options.motion:return
	for i in 18:
		var z = fmod(i*5.27+0.13,1.0)
		var d = time*(0.53+z*0.421)+i*6.24
		var p = Vector2(fposmod(i*271+time*(18.0+z*18.0)+58*sin(d),1720.0)-60,
			fposmod(i*91+time*(38.0+z*51.0),1040.0)-66)
		var scale_factor = 0.341+z*0.647
		draw_set_transform(p,d*1.231,Vector2(sin(d)*0.864+0.31,1.0)*scale_factor)
		draw_colored_polygon(PackedVector2Array([Vector2(0,12),Vector2(-12,-4),Vector2(-8,-9),Vector2(-1,-12),Vector2(1,-6),Vector2(5,-10),Vector2(13,-6)]),fade(GOLD,0.71+0.23*z))
		draw_set_transform(Vector2.ZERO)

func _word(text: String, p: Vector2, pts: int, filling: Color, stroke: int, tilt: float):
	draw_set_transform(p,tilt,Vector2(1.0,1.0))
	var w = width_of(text,pts,HEAD)
	for row in [[Vector2(1,8),stroke+8,PAPER],[Vector2(0,9),stroke+4,INK],[Vector2.ZERO,stroke,INK]]:
		draw_string_outline(DISPLAY,Vector2(-w*0.5,0)+row[0],text,LEFT,-1,pts,row[1],row[2])
	draw_string(DISPLAY,Vector2(-w*0.5,4),text,LEFT,-1,pts,Color("ec7425") if filling==GOLD else Color("78d4e3"))
	draw_string(DISPLAY,Vector2(-w*0.5,0),text,LEFT,-1,pts,filling)
	draw_set_transform(Vector2.ZERO)

func _title():
	var drift = sin(time*1.637)*3.85 if g.options.motion else 0.0
	_word("GOTTA",Vector2(287,156+drift),72,PAPER,17,-0.105)
	_word("PROMPT",Vector2(385,268+drift),123,GOLD,22,-0.105)
	_word("THEM ALL",Vector2(432,355+drift),77,PAPER,15,-0.105)
	icon("spark",Vector2(504,97+drift),61,INK,0.186)
	icon("spark",Vector2(504,97+drift),41,GOLD,0.186)
	icon("spark",Vector2(548,117+drift),23,PAPER,-0.162)
	icon("spark",Vector2(140,359+drift),35,PAPER,-0.162)
	var available = not g.resume_data.is_empty()
	var first = 516 if available else 586
	var choices = [["new","New game","play"],["help","How to play","book"],["settings","Settings","settings"]]
	if available:
		choices.push_front(["continue","Continue","right"])
	for i in choices.size():
		var row = choices[i]
		var bounds = rect(97,first+i*72,370,61)
		var hot = target(row[0],bounds)
		var r = bounds
		if hot:
			r.position.x+=8
		var color = INK if hot else PAPER
		box(r, GOLD if hot else fade(INK,0.935),17, PAPER if hot else fade(PAPER,0.246),2,7)
		icon(row[2],r.position+Vector2(39,31),hot_size(hot),color)
		label(row[1],r.grow_individual(-73,0,-48,0),29,color,HEAVY)
		if hot:
			icon("right",Vector2(r.end.x-34,r.get_center().y),21,color)
	if available:
		var run = g.resume_data
		var name_text = Story.CHAPTERS[run.area].name
		box(rect(101,453,380,46),fade(INK,0.88),18)
		label("%s   /   %d of 12 seals" % [name_text,run.seals.size()],rect(119,453,344,46),20,PAPER,BOLD,CENTER)
	if g.browser and not g.browser.persistent:
		box(rect(955,792,571,62),fade(INK,0.94),17)
		label("Browser storage blocked   ·   Saves last one session",rect(978,798,525,50),21,GOLD,BOLD,CENTER)
	else:
		label("SAN FARO   /   MARIGOLD LINE",rect(1032,823,505,38),17,fade(WHITE,0.79),CODE,RIGHT)

func hot_size(value: bool) -> int:
	return 28 if value else 25

func _walk():
	var state = g.career.s
	var area = state.area
	var chapter = Story.CHAPTERS[area]
	var nearby = g.city.nearest()
	var destination = g.destination()
	_markers(destination,nearby)
	# District and primary route.
	var funds = C.money(state.cash)
	var goal = g.objective()
	var size_x = clampf(width_of(goal,20,BOLD)+64,335,537)
	var block = rect(31,29,size_x,102)
	box(block,fade(INK,0.945),20,fade(WHITE,0.21),2,8)
	icon("marker",Vector2(66,63),29,GOLD)
	label(chapter.name,rect(90,39,size_x-83,41),28,WHITE,HEAVY)
	var hot = target("navigate",rect(42,81,size_x-22,43),true,false)
	box(rect(42,81,size_x-22,40),MID if not hot else DARK,12)
	icon("right",Vector2(66,101),17,GOLD)
	label(goal,rect(87,83,size_x-74,35),20,GOLD,BOLD)
	var cash_width = maxf(170,width_of(funds,27,HEAVY)+88)
	box(rect(1570-cash_width,30,cash_width,60),fade(INK,0.958),19,fade(PAPER,0.24),2,8)
	icon("wallet",Vector2(1604-cash_width,60),29,GOLD)
	label(funds,rect(1628-cash_width,37,cash_width-79,43),27,AQUA if state.cash>500 else RED,HEAVY,RIGHT)
	var tabs = [["book","Guide","Tab","book"],["store","Shop","B","bag"],["map","Map","M","map"]]
	if g.gamepad:tabs=[["book","Guide","Y"],["navigate","Route","LB"],["map","Map","RB"]]
	for i in tabs.size():
		var row = tabs[i]
		var r = rect(31+153*i,817,143,53)
		var focus = target(row[0],r,true,false)
		box(r,GOLD if focus else fade(INK,0.933),15,fade(WHITE,0.246),2,6)
		keycap(row[2],r.position+Vector2(13,11),42,focus)
		label(row[1],r.grow_individual(-66,0,-12,0),21,INK if focus else PAPER,BOLD)
	var pr = rect(1510,816,60,55)
	var pause = target("pause",pr,true,false)
	box(pr,GOLD if pause else fade(INK,0.91),16,fade(WHITE,0.23),2,7)
	icon("pause",pr.get_center(),25,INK if pause else WHITE)
	if not nearby.is_empty():
		var caption=nearby.name
		if nearby.kind=="job" and nearby.slot==7 and area>=state.seals.size():
			caption+="   ·   %d/7"%g.city.council.ready_count
		var width = clampf(width_of(caption,25,HEAVY)+114,177,486)
		var r = rect(800-width*0.5,736,width,63)
		var active = target("interact",r,true,false)
		box(r,PAPER if active else GOLD,23,INK,4,7)
		keycap("A" if g.gamepad else "E",r.position+Vector2(16,16),37,true)
		label(caption,r.grow_individual(-66,0,-19,0),25,INK,HEAVY,CENTER)
	elif state.done.is_empty() and not g.courier:
		box(rect(535,815,530,54),fade(INK,0.91),16)
		var controls = "Left stick   Move       X   Run       A   Talk       Start   Pause" if g.gamepad else "WASD   Move       Shift   Run       E   Talk       or click to walk"
		label(controls,rect(554,818,492,45),19,PAPER,BOLD,CENTER)

func _markers(destination: Dictionary, nearby: Dictionary):
	var state = g.career.s
	var camera = g.city.camera
	for entry in g.city.landmarks:
		var main_goal = entry == destination
		if entry.kind in ["west","east","switch","card"] and not main_goal: continue
		var pin = "spark"
		var color = SOFT
		var size_px = 32
		var symbol = INK
		if entry.kind=="job":
			if Story.id(state.area,entry.slot) in state.done:
				if not main_goal:continue
			elif not Story.gate(state,state.area,entry.slot).is_empty():
				if entry != nearby: continue
				pin = "lock"
			else:
				color = SKY if entry.slot>=8 else PAPER
				pin = "speech" if entry.slot!=7 else "star"
		elif entry.kind=="home" or entry.kind=="cafe":
			pin = "save"
			color = AQUA
		elif entry.kind=="tram":
			pin = "ticket"
			color = CORAL
			symbol = WHITE
		if main_goal:
			color = GOLD
			size_px = 45
			pin = "flag" if entry.kind!="job" else "star"
		var wp = Vector3(entry.p.x,entry.height,entry.p.y)
		if camera.is_position_behind(wp):continue
		var center = camera.unproject_position(wp)
		if not rect(44,43,1512,783).has_point(center):
			if not main_goal:continue
			var d = center-Vector2(800,450)
			center = Vector2(800,450) + d / maxf(absf(d.x)/731,absf(d.y)/322)
			draw_circle(center,26,INK,true,-1,true)
			icon("right",center,31,GOLD,d.angle())
		else:
			if center.x<562 and center.y<155 or center.x>1320 and center.y<119:continue
			if g.options.motion:center.y += sin(time*3.625+entry.p.x)*3.7
			var focus = target("point/"+str(g.city.landmarks.find(entry)),rect(center.x-24,center.y-24,48,50),true,false)
			if focus:size_px += 6
			var radius = size_px*0.5
			draw_circle(center,radius+3,INK,true,-1,true)
			draw_circle(center,radius,color,true,-1,true)
			icon(pin,center,size_px*0.666,symbol)
			if main_goal:icon("right",center+Vector2(0,33),22,GOLD,PI*0.5)


func _dialogue():
	var row = g.pages[g.page]
	draw_texture_rect(fade_tex,rect(0,455,1600,445),false)
	var r = rect(161,596,1278,256)
	panel(r,true,26)
	var name_width = clampf(width_of(row[0],26,HEAVY)+86,160,522)
	box(rect(194,564,name_width,64),INK,18,PAPER,2,5)
	if row[0]=="Pip":
		draw_texture_rect(BOT,rect(205,572,48,48),false)
	else:
		icon("speech",Vector2(231,595),27,GOLD)
	label(row[0],rect(267,572,name_width-84,44),26,WHITE,HEAVY)
	prose(row[1],rect(206,652,1187,134),32,INK,BODY)
	var dots = g.pages.size()
	for i in dots:
		draw_circle(Vector2(216+i*18,811),5.5,CORAL if g.page==i else Color("d5d2cb"),true,-1,true)
	var next = target("advance",r)
	label("Next",rect(1239,787,103,42),23,DARK,HEAVY,RIGHT)
	icon("right",Vector2(1372,810),24,CORAL if next else INK)
	if dots>1:
		var skip = target("skip",rect(1303,509,135,57))
		box(rect(1303,511,135,52),GOLD if skip else INK,17)
		label("Skip",rect(1311,514,118,45),22,INK if skip else PAPER,HEAVY,CENTER)

func _offer():
	var job = g.job
	var done = g.career.s.done.has(job.id)
	var locked = g.career.blocked(job)
	var conflicts = C.missing(job,g.career.s.party)
	var duel = not job.rival.is_empty()
	var short = g.opening_cost>g.career.s.cash
	var tint = RED if short else AQUA
	var wallet = "Balance  "+C.money(g.career.s.cash)
	if g.opening_cost>=0:
		wallet+="    /    "+("First call covered" if g.opening_cost==0 else "First call from "+C.money(g.opening_cost))
	var width = clampf(width_of(wallet,23,HEAVY)+99,272,685)
	var left=1543-width
	box(rect(left,37,width,64),fade(INK,0.953),19,fade(tint,0.508),2,8)
	icon("wallet",Vector2(left+38,69),30,GOLD)
	label(wallet,rect(left+73,48,width-96,43),23,tint,HEAVY)
	var coach = duel and not short and locked.is_empty() and "agents" not in g.career.s.skills
	if coach:
		box(rect(57,37,750,98),fade(INK,0.95),20,fade(GOLD,0.47),2,8)
		draw_texture_rect(BOT,rect(73,50,72,72),false)
		label("Pip   /   Racing tip",rect(161,46,614,35),22,GOLD,HEAVY)
		label("Subagent Orchestration trades accuracy for speed.",rect(161,81,619,42),23,PAPER,BOLD)
	draw_texture_rect(fade_tex,rect(0,320,1600,580),false)
	var r = rect(79,495,1442,369)
	panel(r)
	var stripe = "COUNCIL" if job.boss else ("SIDE JOB" if job.extra else "CONTRACT")
	tag("RIVAL" if duel else stripe,rect(116,522,143,34),PINK if duel else GOLD)
	label(job.name+"    /    "+job.role,rect(281,518,527,40),21,FOG,BOLD)
	label(job.title,rect(115,565,685,56),37,WHITE,HEAVY)
	var pay = roundi(job.pay*0.52) if done else job.pay
	icon("wallet",Vector2(134,656),30,AQUA)
	label(C.money(pay)+("  replay" if done else ""),rect(165,633,268,44),27,AQUA,HEAVY)
	icon("clock",Vector2(460,656),30,GOLD)
	label("%d turns" % job.limit,rect(487,633,213,44),27,PAPER,BOLD)
	var goals = []
	for brief in job.tasks:
		var name_text = C.need(brief.kind)
		if name_text not in goals:goals.append(name_text)
	if short:locked="You can’t fund the first call. Carry a parcel from a café or equip a cheaper model."
	var warning = not locked.is_empty()
	var race_note = ""
	if duel:
		var style = "Plays for speed" if job.rival.style=="fast" else "Conserves tokens"
		race_note = "%s with %s. Finish first or win a tie by spending fewer tokens." % [style,C.money(job.rival.budget)]
	var note = locked if warning else (race_note if duel else "Finish every task by the deadline. You pay for all attempts, even misses.")
	prose(note,rect(117,690,664,71),24,RED if warning else FOG,BOLD)
	rule(Vector2(825,533),Vector2(825,748))
	label("%d TASKS    /    PARTY CHECK" % job.tasks.size(),rect(865,520,564,40),19,FOG,HEAVY)
	var column = 0
	var row = 0
	for text in goals:
		var okay = true
		for kind in conflicts:
			if C.need(kind)==text:okay = false
		var p = Vector2(879+302*column,586+row*(39 if goals.size()>8 else 42))
		icon("check" if okay else "ban",p,25,AQUA if okay else RED)
		label(text,rect(p.x+26,p.y-17,250,34),21,PAPER if okay else RED,BOLD)
		column = 1-column
		if column==0:row+=1
	button("start","Race" if duel else "Take job",rect(115,777,321,61),true,not warning,"play")
	button("party","Party",rect(450,777,211,61),false,true,"team")
	button("store","Shop",rect(676,777,190,61),false,true,"bag")
	if duel:
		button("skills","Skills",rect(881,777,198,61),false,true,"bolt")
	button("back","Walk away",rect(1235,777,246,61))

func _modal(title: String, icon_name: String, r: Rect2):
	box(SCREEN,VEIL)
	panel(r)
	icon(icon_name,Vector2(r.position.x+58,r.position.y+62),41,GOLD)
	label(title,rect(r.position.x+99,r.position.y+29,r.size.x-147,61),37,PAPER,HEAVY)

func _site():
	var home = g.site_kind == "home"
	panel(rect(58,78,716,741))
	icon("home" if home else "cafe",Vector2(138,159),56,GOLD)
	label("Home" if home else "Internet café",rect(199,119,461,74),43,PAPER,HEAVY)
	label(Story.CHAPTERS[g.career.s.area].name,rect(111,218,333,42),24,AQUA,BOLD)
	label(C.money(g.career.s.cash),rect(457,209,258,57),29,GOLD,HEAVY,RIGHT)
	rule(Vector2(112,282),Vector2(719,282))
	var checkpoint = g.resume_data
	var detail = "No saved run"
	if not checkpoint.is_empty():
		var last = "Home" if checkpoint.site=="home" else Story.CHAPTERS[checkpoint.area].name+" café"
		detail = "Last save   ·   %s   /   %s" % [last,C.money(checkpoint.cash)]
	label(detail,rect(111,299,610,44),24,FOG,BOLD)
	var hint = "Save here before taking a risk. If you go broke, you’ll return to your last save with that balance and party."
	if g.browser:
		hint = "Save to this browser on this site. If you go broke, you’ll return here with the same balance and party." if g.browser.persistent else "Browser storage is blocked. Your checkpoint lasts until this tab closes or reloads."
	prose(hint,rect(111,362,606,94),24,PAPER,BODY)
	button("save","Save game",rect(110,465,610,61),true,true,"save")
	button("store","Model shop",rect(110,539,291,58),false,true,"bag")
	button("book","Field guide",rect(414,539,306,58),false,true,"book")
	var tip = "Deliver to "+g.city.find("job",g.parcel).name if g.courier else "Carry a parcel   +"+C.money(g.career.courier_fee())
	button("courier",tip,rect(110,610,610,58),false,not g.courier,"ticket")
	label("Follow the gold marker. This job costs no tokens.",rect(114,675,599,38),20,FOG,BOLD,CENTER)
	button("back","Back to the street",rect(110,724,610,59))

func _decision():
	var district = g.job.area
	var chapter = Story.CHAPTERS[district]
	box(SCREEN,VEIL)
	panel(rect(83,129,1434,642))
	_prize(district,Vector2(354,396),411)
	rule(Vector2(602,187),Vector2(602,709))
	label(chapter.name,rect(661,185,758,74),43,PAPER,HEAD)
	prose(chapter.decision,rect(662,284,787,132),30,PAPER,BOLD)
	for i in 2:
		var r = rect(659,445+i*131,795,110)
		var hot = target("vote/"+str(i),r)
		box(r,GOLD if hot else MID,17)
		icon("wired" if i==0 else "wallet",r.position+Vector2(44,54),38,INK if hot else AQUA)
		label(chapter.options[i],r.grow_individual(-90,-9,-21,-50),27,INK if hot else PAPER,HEAVY)
		var gain = "Permanent 2.5% discount on models. Stacks with earlier votes." if i==0 else "Take "+C.money(Career.grant(district))+" in immediate funding."
		label(gain,r.grow_individual(-90,-52,-21,-10),22,MID if hot else FOG,BOLD)

func _prize(district: int, center: Vector2, extent: int):
	var size_px=Vector2.ONE*extent
	for radius in [0.54,0.6]:
		draw_arc(center,extent*radius-15,0,TAU,94,fade(GOLD,0.173),2,true)
	draw_circle(center,extent*0.461,MID,true,-1,true)
	for i in 8:
		var delta=sin(time*3.44+i*4.276) if g.options.motion else 0.5
		var p=center+Vector2.RIGHT.rotated(i*TAU/8+0.246)*(extent*0.52)
		icon("spark",p,17+7*delta,AQUA if i%3==0 else GOLD)
	draw_texture_rect(g.turntable.get_texture(),Rect2(center-size_px*0.5,size_px),false)
	var y=center.y+extent*0.577
	label(Seal.TITLES[district],rect(center.x-224,y,448,51),31,GOLD,HEAVY,CENTER)
	label("COUNCIL SEAL   /   %02d" % [district+1],rect(center.x-202,y+55,404,35),19,FOG,CODE,CENTER)

func _album():
	var state=g.career.s
	var district=g.album_index
	var chapter=Story.CHAPTERS[district]
	var vote=state.seals[district]
	box(SCREEN,VEIL)
	panel(rect(86,54,1428,799))
	_prize(district,Vector2(364,338),373)
	rule(Vector2(613,117),Vector2(613,629))
	label("SEAL ALBUM   /   %02d OF 12" % state.seals.size(),rect(668,111,668,45),23,GOLD,HEAVY)
	label(chapter.name,rect(666,166,791,76),44,PAPER,HEAD)
	label(chapter.hub,rect(670,254,789,46),25,AQUA,HEAVY)
	prose(chapter.options[vote],rect(669,329,761,92),30,PAPER,HEAVY)
	prose(chapter.replies[vote],rect(668,420,752,157),26,FOG)
	var outcome = "2.5% off model licenses" if vote==0 else C.money(Career.grant(district))+" for the network"
	icon("wired" if vote==0 else "wallet",Vector2(690,605),34,GOLD)
	label(outcome,rect(729,584,677,42),24,GOLD,HEAVY)
	for i in 12:
		var active=i<state.seals.size()
		var bounds=rect(144+i*111,672,94,62)
		if active:button("seal/"+str(i),"%02d"%(i+1),bounds,false,true,"",district==i)
		else:
			box(bounds,MID,13)
			icon("lock",bounds.get_center(),26,SOFT)
	label("Left / Right    Browse seals",rect(149,761,667,52),22,FOG,BOLD)
	button("back","Back to Kit",rect(1195,757,260,56),false,true,"left")

func _help():
	_modal("Field manual","book",rect(127,64,1346,774))
	for i in HINTS.size():
		var p = Vector2(185+(i%2)*635,187+(i/2)*173)
		icon("spark",p+Vector2(13,19),25,GOLD)
		label(HINTS[i][0],Rect2(p+Vector2(40,0),Vector2(523,40)),27,AQUA,HEAVY)
		prose(HINTS[i][1],Rect2(p+Vector2(0,50),Vector2(567,109)),22,PAPER,BODY)
	button("back","Got it",rect(628,738,344,62),true)

func _settings():
	_modal("Settings","settings",rect(398,81,804,738))
	var prefs = [["music","Music"],["sfx","Sound effects"],["motion","Camera motion"],["quality","Cinematic lighting"],["fullscreen","Fullscreen"]]
	if g.browser and not g.browser.fullscreen_supported():prefs.pop_back()
	for i in prefs.size():
		var key = prefs[i][0]
		var r = rect(451,211+82*i,698,67)
		var hot = target("setting/"+key,r)
		box(r,GOLD if hot else MID,14)
		label(prefs[i][1],r.grow_individual(-22,0,-151,0),25,INK if hot else WHITE,BOLD)
		var on = g.options[key]
		tag("ON" if on else "OFF",rect(1034,r.position.y+15,90,37),INK if hot else (AQUA if on else DARK),PAPER if hot or not on else INK)
	var tip = "Lower lighting quality disables bloom, depth of field and ambient occlusion. Changes apply immediately."
	if g.browser:tip = "Turn off cinematic lighting to reduce shadows, glow and edge smoothing for a smoother frame rate."
	prose(tip,rect(453,637,696,68),21,FOG,BODY)
	button("back","Back",rect(452,724,695,60),true)

func _pause():
	_modal("Pause","pause",rect(505,95,590,710))
	var entries = [["back","Resume","play"],["book","Field guide","book"],["help","How to play","speech"],["settings","Settings","settings"],["reload","Reload save","save"],["leave","Title screen","exit"]]
	for i in entries.size():
		var row = entries[i]
		button(row[0],row[1],rect(552,224+i*81,496,64),i==0,row[0]!="reload" or not g.resume_data.is_empty(),row[2])
	label("Save at home or a mint internet café.",rect(553,714,495,47),21,FOG,BODY,CENTER)

func _notice():
	_modal(g.note.title,g.note.get("icon","spark"),rect(330,240,940,420))
	prose(g.note.text,rect(387,362,826,163),29,PAPER,BODY)
	button("advance",g.note.get("button","Continue"),rect(385,551,830,64),true)

func _confirm():
	_modal(g.note.title,"flag",rect(330,242,940,416))
	prose(g.note.text,rect(387,365,825,132),29,PAPER,BODY)
	button("cancel","Cancel",rect(385,550,396,66),true)
	button("accept",g.note.button,rect(796,550,419,66))

func _chapter():
	var chapter = Story.CHAPTERS[g.career.s.area]
	draw_texture_rect(fade_tex,rect(0,256,1600,644),false)
	var r = rect(80,521,1051,286)
	box(r,fade(INK,0.928),23,fade(PAPER,0.198),2,13)
	label("CHAPTER %02d     /     %s" % [g.career.s.area+1,chapter.name.to_upper()],rect(128,554,938,46),25,GOLD,HEAVY)
	label(chapter.title,rect(126,603,949,94),54,PAPER,HEAD)
	label(chapter.hub,rect(131,711,620,53),30,AQUA,BOLD)
	button("advance","Begin",rect(831,708,246,62),true,true,"right")

func _ending():
	var state = g.career.s
	var votes = g.career.community()
	draw_texture_rect(fade_tex,rect(0,207,1600,693),false)
	var route="The public line" if votes>=8 else ("The split charter" if votes>=5 else "The open channel")
	box(rect(47,40,456,112),fade(INK,0.934),25,fade(GOLD,0.57),2,10)
	icon("star",Vector2(107,94),52,GOLD)
	label("FOUNDERS’ NIGHT",rect(162,49,314,40),20,AQUA,HEAVY)
	label(route,rect(161,81,321,53),30,PAPER,HEAD)
	panel(rect(68,560,1464,313),false,25)
	var text = "The switchboard lights up in twelve colors. On every corner, neighbors take turns reading the first public broadcast. The new Marigold belongs to them."
	if votes<5:
		text = "The council signs a joint venture with Crest. Commerce pays the hosting bills. Kit keeps the only key that can open a public channel without a sponsor."
	elif votes<8:
		text = "The council settles on a split charter. Shops buy time on Marigold and the residents set its rules. No message gets lost in a bid again."
	prose(text,rect(124,590,808,128),27,PAPER,BODY)
	prose("The last slip in Pip’s printer says, “I saved you a seat.” Tomorrow you’ll take Ada’s place. Tonight, June kept the bakery open.",rect(124,728,807,123),27,AQUA,BOLD)
	draw_line(Vector2(974,595),Vector2(974,836),DARK,2)
	label("12 seals    /    "+g.career.playtime(),rect(1024,584,449,47),28,GOLD,HEAVY)
	label("%d jobs   ·   %d models   ·   %d postcards" % [state.done.size(),state.owned.size(),state.postcards.size()],rect(1024,627,452,47),22,PAPER,BOLD)
	prose("Save your ending at the café. You can keep collecting models and taking side jobs.",rect(1024,686,446,96),22,FOG,BOLD)
	button("advance","Back to San Faro",rect(1025,787,447,57),true,true,"right")
