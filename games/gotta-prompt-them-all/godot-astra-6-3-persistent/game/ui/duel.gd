extends "res://game/ui/ink.gd"

const Battle = preload("res://game/core/battle.gd")
const SPECIAL = {"c":"code","k":"book","d":"team","p":"image","i":"image","x":"image","a":"audio","r":"audio","s":"audio","v":"video","f":"video","m":"video","e":"video","h":"audio"}
var b
var phase := "model"
var picked := ""
var level := ""
var last := ""
var timer := 0.0
var duration := 1.56
var busy := false
var busy_ratio := 0.0
var event = {}
var sounded := false
var end_state := ""
var receipt = {}
var shortcuts = []
var options = []
var task_num = 0
var old_balance = 0
var old_rival = {}
var quick := false

func begin():
	b = g.battle
	phase = "model"
	end_state = ""
	last = ""
	picked = ""
	receipt = {}
	level = ""
	busy = false
	g.show_mode("battle")
	_menu()

func _menu():
	options.clear()
	shortcuts.clear()
	actions.clear()
	g.input_delay=0.068
	queue_redraw()
	hover=""
	selection=""
	if phase=="result":
		selection = "return"
		return
	if phase=="withdraw":
		selection = "stay"
		return
	var choices = []
	match phase:
		"model":choices = b.profile.party
		"effort":choices = C.MODELS[picked].efforts
		"skill":choices = ["none"]+b.profile.skills
	for i in choices.size():
		var id = choices[i]
		var q
		if phase=="model":q=b.minimum_quote(id)
		elif phase=="effort":q=b.quote(picked,id)
		else:
			q=b.quote(picked,level,id)
			if not q.is_empty() and not options.is_empty():
				q.work_change=roundi(100.0*(q.gain/options[0].quote.gain-1.0))
		var enabled = not q.is_empty() and q.affordable
		var action = "pick/"+id if enabled else ""
		options.append({"id":id,"quote":q,"enabled":enabled})
		shortcuts.append(action)
		if enabled and (selection=="" or (id==last and phase=="model")):
			selection = action

func choose(id: String):
	if busy:return
	match id:
		"return":
			g.return_from_battle()
			return
		"quick":
			quick = not quick
			return
		"back":
			back()
			return
		"stay":
			phase = "model"
			_menu()
			return
		"leave":
			b.withdraw()
			_settle()
			return
	if not id.begins_with("pick/") or id not in shortcuts:return
	var choice = id.get_slice("/",1)
	match phase:
		"model":
			picked = choice
			phase = "effort"
			_menu()
		"effort":
			level = choice
			if b.profile.skills.is_empty():
				_call("none")
			else:
				phase = "skill"
				_menu()
		"skill":_call(choice)

func back():
	if busy:return
	match phase:
		"result":
			g.return_from_battle()
			return
		"effort":
			last = picked
			phase="model"
		"skill":phase="effort"
		"model":phase="withdraw"
		"withdraw":phase="model"
	_menu()

func _call(skill: String):
	task_num=b.player.index
	old_balance=b.profile.cash
	old_rival=b.rival.duplicate(true)
	event=b.play(picked,level,skill)
	if event.is_empty():return
	last=picked
	busy=true
	busy_ratio=0.0
	timer=0.0
	sounded=false
	selection=""
	duration = 0.77 if quick else 1.64
	if event.failed or event.complete:duration+=0.18 if quick else 0.36
	g.audio.fx(g.audio.DEPLOY[C.SPECIALTIES[event.kind][2]])
	g.arena.start(event)
	queue_redraw()

func tick(delta: float):
	if not busy:return
	timer += delta
	busy_ratio=clampf(timer/duration,0.0,1.0)
	g.arena.step(busy_ratio)
	queue_redraw()
	if busy_ratio>=0.49 and not sounded:
		sounded=true
		g.audio.fx("miss" if event.failed else ("complete" if event.complete else "hit"))
	if busy_ratio>=1.0:
		busy=false
		if b.status=="active":
			phase="model"
			_menu()
		else:_settle()

func _settle():
	end_state=b.status
	receipt=g.career.settle(b)
	g.audio.fx("win" if end_state=="won" else "loss")
	phase="result"
	_menu()

func _paint():
	if not b:return
	if phase=="result":
		_receipt()
		return
	_top()
	if phase=="withdraw":
		_withdraw()
	elif busy:
		_cast()
	else:_choices()

func _top():
	var index = task_num if busy else b.player.index
	var task = b.job.tasks[index]
	var progress = b.player.progress
	if busy:progress = lerpf(event.before,event.after,smoothstep(0.52,0.889,busy_ratio))
	var percent = floori(progress*100.0)
	var budget = old_balance if busy and busy_ratio<0.22 else b.profile.cash
	var challenge = not b.rival.is_empty()
	# Keep the task and its scope on screen even while the effects play.
	panel(rect(361,23,878,168),false,23)
	tag("TASK  %d / %d" % [index+1,b.job.tasks.size()],rect(387,42,151,32),GOLD)
	icon(SPECIAL[task.kind],Vector2(569,58),24,AQUA)
	label(C.need(task.kind),rect(594,39,309,37),21,AQUA,HEAVY)
	label("%s  •  Scope %d" % [C.scope_label(task.scope),task.scope],rect(908,40,300,37),21,FOG,BOLD,RIGHT)
	label(task.title,rect(386,83,824,51),34,PAPER,HEAVY,CENTER)
	meter(rect(395,149,700,17),progress,RED if busy and event.failed and busy_ratio>0.5 else AQUA)
	label("%d%%"%percent,rect(1104,134,104,42),27,PAPER,HEAVY,RIGHT)
	panel(rect(30,24,303,129),false,19)
	icon("wallet",Vector2(67,60),31,GOLD)
	label(C.money(budget),rect(101,32,209,54),32,AQUA if budget>=500 else RED,HEAVY)
	var remaining = b.job.limit-b.turn
	icon("clock",Vector2(67,112),28,RED if remaining<=2 else FOG)
	label("Turn %d / %d" % [mini(b.job.limit,b.turn+(0 if busy else 1)),b.job.limit],rect(100,90,207,41),24,RED if remaining<=2 else WHITE,HEAVY)
	var info = rect(1267,24,303,151 if challenge else 129)
	panel(info,false,19)
	label(b.job.name,rect(1291,33,256,43),27,WHITE,HEAVY)
	if challenge:
		var rival = old_rival if busy and busy_ratio<0.69 else b.rival
		var other_done = rival.index+rival.progress
		label("Rival    /    "+C.money(rival.cash),rect(1291,68,254,34),20,PINK,HEAVY)
		meter(rect(1293,109,252,10),other_done/b.job.tasks.size(),PINK)
		var line = "Task %d   ·   %d%%" % [mini(rival.index+1,b.job.tasks.size()),floori(rival.progress*100)]
		if rival.out:line="Out of funds"
		elif rival.index==b.job.tasks.size():line="Finished"
		label(line,rect(1291,125,253,37),21,PAPER,BOLD)
	else:
		label(b.job.role,rect(1291,74,256,34),21,FOG,BOLD)
		label("Temper %.1f / 10"%b.job.temper,rect(1291,108,256,34),19,GOLD,BOLD)
	if challenge and not b.result.is_empty():
		_race_cards()
	elif not busy and b.turn>0 and not b.result.is_empty():
		var after = b.result
		var desc = "Miss" if after.failed else ("Delivered" if after.complete else "Progress")
		var amount = "−"+C.money(after.price) if after.price else "Covered"
		box(rect(48,472,357,54),fade(INK,0.931),18)
		icon("ban" if after.failed else "check",Vector2(79,499),24,RED if after.failed else AQUA)
		label(desc+"   /   "+amount,rect(107,479,279,38),21,RED if after.failed else PAPER,HEAVY)

func _race_cards():
	# Total tokens decide a simultaneous finish. Show the two totals side by side
	# throughout planning so players can target an efficient last turn.
	var resolved = not busy or busy_ratio >= 0.69
	var theirs = b.result.opponent
	if theirs.is_empty():
		box(rect(1113,473,435,56),fade(INK,0.94),17,PINK,2)
		label("Rival is out of funds",rect(1132,480,397,42),22,PINK,HEAVY,CENTER)
	else:
		var badge = rect(1026,449,523,85)
		box(badge,fade(INK,0.949),18,PINK,2)
		brand(theirs.provider,Vector2(1068,492),49)
		var model = C.MODELS[theirs.id].name+"  /  "+C.EFFORTS[theirs.effort][0]
		label(model,rect(1111,455,412,35),22,PAPER,HEAVY)
		var move = {"none":"Solo","agents":"Agents","design":"Design","docs":"Docs","search":"Search","spec":"Spec"}[theirs.skill]
		var line = move+"   ·   Working…"
		if resolved:
			var outcome = "Miss" if theirs.failed else ("Delivered" if theirs.complete else "Progress")
			line = "%s   ·   %s   ·   %d tokens" % [move,outcome,b.rival.tokens]
		label(line,rect(1111,489,412,36),19,PINK,BOLD)
	if not busy:
		var after = b.result
		var desc = "Miss" if after.failed else ("Delivered" if after.complete else "Progress")
		var amount = "−"+C.money(after.price) if after.price else "Covered"
		box(rect(51,449,391,85),fade(INK,0.949),18,AQUA,2)
		brand(after.provider,Vector2(93,492),49)
		label(desc+"   /   "+amount,rect(136,455,283,35),22,RED if after.failed else PAPER,HEAVY)
		label("Kit   ·   %d tokens" % b.player.tokens,rect(136,489,283,36),19,AQUA,BOLD)

func _choices():
	var band = rect(23,552,1554,331)
	panel(band,false,26)
	var headline = {"model":"Choose a model","effort":"Set effort","skill":"Add a skill"}[phase]
	label(headline,rect(59,570,372,50),31,PAPER,HEAVY)
	if phase!="model":
		var name_text = C.MODELS[picked].name
		if phase=="skill":name_text+="   /   "+C.EFFORTS[level][0]
		var family = C.MODELS[picked].provider
		brand(family,Vector2(454,596),37)
		label(name_text,rect(493,572,508,48),23,AQUA,HEAVY)
	else:
		icon("star",Vector2(439,595),24,GOLD)
		label("Bonus   /   "+b.bonus_text(),rect(463,575,533,42),21,GOLD,BOLD)
	var quick_rect = rect(1142,572,137,46)
	var hot = target("quick",quick_rect,true,false)
	box(quick_rect,GOLD if hot else MID,13)
	var speed_key="X" if g.gamepad else "F"
	label(speed_key+"   FX  "+("×2" if quick else "×1"),quick_rect,19,INK if hot else AQUA,HEAVY,CENTER)
	button("back","Withdraw" if phase=="model" else "Back",rect(1294,572,246,46),false,true,"exit" if phase=="model" else "left")
	var cnt = options.size()
	var columns = 3 if cnt>4 else mini(2,cnt)
	if cnt==3:columns=3
	var w = (1482.0-14.0*(columns-1))/columns
	var rows = ceili(float(cnt)/columns)
	var h = 172.0 if rows==1 else 81.0
	var focus = {}
	for i in cnt:
		var opt=options[i]
		var bounds = rect(59+(i%columns)*(w+14.0),635+(i/columns)*(h+10),w,h)
		var active = target("pick/"+opt.id,bounds,opt.enabled)
		if active:focus=opt.quote
		_card(b.current(),opt,bounds,active,i)
	if focus.is_empty() and not options.is_empty():
		for opt in options:
			if opt.enabled:
				focus=opt.quote
				break
	_footer(focus)

func _card(task, opt, r: Rect2, active: bool, i: int):
	var q: Dictionary = opt.quote
	var tall = r.size.y>110
	var base = GOLD if active else (MID if opt.enabled else Color("1b2943"))
	var main = INK if active else (PAPER if opt.enabled else SOFT)
	var minor = DARK if active else (FOG if opt.enabled else SOFT)
	var focus = GOLD if active else (RED if q.get("over",false) else DARK)
	box(r,base,15,focus,2)
	var x = r.position.x
	var y = r.position.y
	var center = r.get_center().y
	var name_text = ""
	var subtitle = ""
	var sym = ""
	var left = x+73
	var price = ""
	if not q.is_empty():
		price = "Covered" if q.price==0 else C.money(q.price)
		var variable = phase=="model" and C.MODELS[opt.id].efforts.size()>1
		if q.over:price = ("API ≥" if variable else "API ")+price
		elif variable and q.price>0:price="From "+price
	if phase=="model":
		var model = C.MODELS[opt.id]
		name_text=model.name
		var stat = C.SPECIALTIES[task.kind][2]
		subtitle = "%s %.1f   ·   %d tok/s" % [C.STATS[stat],model.stats[stat],model.speed]
		if q.is_empty():
			subtitle="No "+C.need(task.kind).to_lower()
			sym="ban"
		elif not q.affordable:
			subtitle="Insufficient funds"
			sym="lock"
		else:brand(model.provider,Vector2(x+46,center),62 if tall else 46)
		left=x+91 if tall else x+82
	elif phase=="effort":
		name_text=C.EFFORTS[opt.id][0]
		subtitle="%d tokens   ·   Work ×%.2f" % [q.tokens,C.EFFORTS[opt.id][2]]
		sym="bolt" if opt.enabled else "lock"
	else:
		name_text=C.SKILLS[opt.id].name
		var text = "Unmodified"
		if opt.id=="spec":text="Consistency +"
		elif opt.id!="none":
			text = "+%d%% work"%q.work_change if q.work_change else "No work boost"
			if opt.id=="agents":text+="  ·  Risk +"
		subtitle="%s   ·   %d tokens"%[text,q.tokens]
		sym="spark" if opt.enabled else "lock"
	if sym!="":
		icon(sym,Vector2(x+35,center),37 if tall else 27,main if opt.enabled else RED)
	var content_width = r.end.x - left - (153 if not tall else 43)
	if tall:
		label(name_text,rect(left,y+28,content_width,48),32,main,HEAVY)
		label(subtitle,rect(left,y+78,content_width,36),23,minor,BOLD)
		if phase=="model" and not q.is_empty():
			var level_line = "Consistency %.1f" % C.MODELS[opt.id].stats[7]
			label(level_line,rect(left,y+119,r.size.x*0.455,33),21,minor,BOLD)
	else:
		label(name_text,rect(left,y+9,content_width,33),23,main,HEAVY)
		label(subtitle,rect(left,y+40,content_width+9,32),18,minor,BOLD)
	if not q.is_empty():
		var at_y = y+114 if tall else y+26
		var cost_color = INK if active else (RED if q.over or not q.affordable else AQUA)
		label(price,rect(r.end.x-(199 if tall else 152),at_y,179 if tall else 136,36),23 if tall else 20,cost_color,HEAVY,RIGHT)
	if opt.enabled and not g.gamepad:
		var p = Vector2(r.end.x-25,y+19) if tall else Vector2(x+13,y+12)
		draw_circle(p,12 if tall else 9,INK,true,-1,true)
		label(i+1,rect(p.x-9,p.y-10,18,20),15,GOLD if active else FOG,HEAVY,CENTER)

func _footer(q: Dictionary):
	if q.is_empty():return
	var family = q.provider
	var tier = b.allowance(family)
	var pay = C.PROVIDERS[family][0]
	if tier==0:
		pay += "   /   API "+C.money(C.MODELS[q.id].rate)+" per 1k"
	else:
		pay += "   /   %d of %d tokens left" % [b.remaining(family),tier]
	if q.over:
		pay += "    •    Overage "+C.money(q.price)
	var left = RED if q.over else AQUA
	label(pay,rect(62,824,736,36),20,left,BOLD)
	if phase=="model":
		label("Provider link active   /   +12% work" if q.linked else "Switch providers for +12% work",rect(867,824,664,36),20,GOLD if q.linked else FOG,BOLD,RIGHT)
	else:
		var detail = "%d%% miss risk"%roundi(q.risk*100.0)
		if q.linked:detail+="    •    +12% link"
		if phase=="skill" or b.profile.skills.is_empty():
			detail+="    /    Choose to deploy"
		else:detail+="    /    Next, choose a skill"
		label(detail,rect(798,824,733,36),20,GOLD,BOLD,RIGHT)


func _cast():
	var resolved = busy_ratio>=0.49
	var tint = AQUA
	var verb = "Working…"
	if event.failed and resolved:
		verb="Miss!   No progress"
		tint=RED
	elif resolved:
		verb = "Task delivered!" if event.complete else "Progress    +%d%%" % (floori(event.after*100.0) - floori(event.before*100.0))
		tint=GOLD if event.complete else AQUA
	var r = rect(286,596,1028,236)
	box(r,fade(INK,0.966),26,tint,3,13)
	brand(event.provider,Vector2(359,676),82)
	label(C.MODELS[event.id].name,rect(426,621,564,54),30,WHITE,HEAVY)
	label(verb,rect(426,676,530,51),31,tint,HEAVY)
	var price = ("Overage " if event.over else "API ")+C.money(event.price) if event.price else "Covered"
	label(price,rect(935,636,331,47),25,RED if event.over else PAPER,HEAVY,RIGHT)
	label("%d tokens" % event.tokens,rect(974,685,289,45),23,FOG,BOLD,RIGHT)
	var detail = C.EFFORTS[event.effort][0]+" effort"
	if event.skill!="none":detail+="  /  "+C.SKILLS[event.skill].name
	if event.linked:detail+="  /  Link +12%"
	if event.failed and resolved:
		detail="Tokens spent. Try a more consistent model or skill."
	label(detail,rect(336,742,940,39),22,FOG,BOLD,CENTER)
	meter(rect(336,795,930,8),busy_ratio,tint)

func _withdraw():
	box(SCREEN,VEIL)
	panel(rect(346,259,908,387))
	label("Leave the job?",rect(402,301,793,64),38,PAPER,HEAVY)
	prose("The "+C.money(b.player.spent)+" spent on API calls is gone. You keep your remaining balance. The client will let you try again.",rect(403,393,787,119),26,FOG)
	button("stay","Keep working",rect(401,541,391,62),true)
	button("leave","Withdraw",rect(807,541,388,62))

func _receipt():
	var win = end_state=="won"
	var broke = end_state=="broke"
	var title = "Contract delivered" if win else ("Out of funds" if broke else "Contract missed")
	if win and not b.rival.is_empty():title="Race won!"
	if end_state=="forfeited":title="Job closed"
	box(SCREEN,fade(EDGE,0.38))
	panel(rect(372,99,856,702))
	var tint = AQUA if win else RED
	icon("star" if win else "ban",Vector2(446,170),51,tint)
	label(title,rect(494,124,663,82),38,tint,HEAVY)
	label(b.reason,rect(424,209,748,56),26,PAPER,BOLD)
	rule(Vector2(425,281),Vector2(1175,281))
	var rows = [["Turns used",str(b.turn)+" / "+str(b.job.limit)],["Tokens",str(b.player.tokens)],
		["API fees","−"+C.money(b.player.spent)],["Job payment","+"+C.money(receipt.payment)],
		["Bonus","+"+C.money(receipt.bonus)],["Balance",C.money(b.profile.cash)]]
	if not b.rival.is_empty():
		rows[1]=["Tokens   /   Kit vs rival","%d   vs   %d" % [b.player.tokens,b.rival.tokens]]
	for i in rows.size():
		var row=rows[i]
		var y=302+i*49
		label(row[0],rect(433,y,344,43),24,FOG,BOLD)
		label(row[1],rect(802,y,358,43),25,RED if i==2 else (AQUA if i==5 else PAPER),HEAVY,RIGHT)
	var detail = "Talk to the client again when you’re ready."
	if broke:detail="Your last checkpoint will be restored, including your party and purchases."
	elif win:
		detail="Level up! Spend a point in Guide → Kit." if receipt.advanced else "Models gain mastery from successful contracts."
	elif end_state=="lost":
		if b.player.index==b.job.tasks.size():
			detail="A tie goes to the lower token count. Finish small gaps on low effort or train Token cache."
		elif not b.rival.is_empty() and "agents" not in b.profile.skills:
			detail="Look for Subagent Orchestration in Skills. Use it on large tasks for speed, then finish on low effort."
		elif b.player.misses>1:
			detail="Pip counted %d misses. Try a more consistent model or the Spec Driven Development skill."%b.player.misses
		elif not b.rival.is_empty():
			detail="Try Overclock or a faster model. Switching providers adds 12% work to the next call."
		else:
			detail="Try a higher effort or a faster model. Finishing each task a turn sooner leaves room for a miss."
	prose(detail,rect(432,615,730,78),23,GOLD,BOLD,CENTER)
	button("return","Restore last save" if broke else "Continue",rect(429,704,739,62),true,true,"right")
