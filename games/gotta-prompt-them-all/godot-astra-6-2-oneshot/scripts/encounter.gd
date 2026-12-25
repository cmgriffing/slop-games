extends "res://scripts/interface.gd"
const C=preload("res://scripts/content.gd")
const EncounterView=preload("res://scripts/three/encounter_view.gd")
var battle_ui: Control
var arena_view
signal finished(outcome:String)
var game
var job:Dictionary
var job_id:String
var task_index=0
var progress=0.0
var rival_index=0
var rival_progress=0.0
var rival_cash=0.0
var used={}
var turn=1
var step="model"
var selected=""
var effort=""
var report="Choose a model to start work."
var report_color=MUTED
var rng=RandomNumberGenerator.new()
var actor_id=1
var busy=false

func start(g,id:String):
	game=g
	job_id=id
	job=g.jobs[id]
	rng.randomize()
	rival_cash=float(job.get("budget",0))
	for place in C.PLACES[g.district]:
		if place[1]==id:actor_id=place[3]
	render()

func task() -> Dictionary:
	return job.tasks[task_index]

func render():
	if battle_ui==null:
		battle_ui=Control.new()
		put(battle_ui,self,Rect2(0,0,1440,900))
	clear(battle_ui)
	box(battle_ui,Rect2(0,0,1440,900),BG,Color.TRANSPARENT,0)
	box(battle_ui,Rect2(0,0,1440,86),PANEL,EDGE,0)
	pic(battle_ui,Rect2(32,22,43,43),"res://assets/icon.svg")
	label(battle_ui,Rect2(89,15,570,55),"Gotta Prompt Them All",30,WHITE,BOLD)
	label(battle_ui,Rect2(1031,21,181,45),"$%.2f"%game.cash,27,MINT,BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	button(battle_ui,Rect2(1234,22,174,44),"Leave encounter",retreat,false,busy)
	label(battle_ui,Rect2(33,100,680,28),"ENCOUNTER   /   "+C.DISTRICTS[game.district].to_upper(),14,MINT,MONO)
	label(battle_ui,Rect2(32,127,1040,63),job.title,50,WHITE,BOLD)
	badge(battle_ui,Rect2(1249,138,159,34),"TURN  %02d"%turn,GOLD)
	var p=box(battle_ui,Rect2(32,206,639,604),PANEL,EDGE)
	if arena_view==null:
		arena_view=EncounterView.new()
		put(arena_view,self,Rect2(33,207,637,287))
		arena_view.stage(actor_id,job.has("rival"))
	arena_view.arena.running=step=="working"
	label(p,Rect2(23,295,318,36),job.name,25,WHITE,BOLD)
	label(p,Rect2(345,297,270,34),job.role,16,GOLD,FACE,HORIZONTAL_ALIGNMENT_RIGHT)
	box(p,Rect2(23,340,592,1),EDGE)
	label(p,Rect2(23,347,590,26),"BRIEF %02d / %02d    ·    %s scope"%[task_index+1,job.tasks.size(),task().scope],15,GOLD,MONO)
	label(p,Rect2(22,373,595,55),task().title,29,WHITE,BOLD,HORIZONTAL_ALIGNMENT_LEFT,true)
	label(p,Rect2(23,432,595,27),", ".join(task().inputs)+" input  →  "+", ".join(task().outputs)+" output",17,MUTED)
	progress_row(p,459,"Your delivery",progress,MINT)
	if job.has("rival"):
		progress_row(p,522,"Rival · brief %d  /  $%.2f left"%[mini(rival_index+1,job.tasks.size()),rival_cash],rival_progress,GOLD)
	else:
		label(p,Rect2(23,536,573,41),"Contract payout   ·   $%.2f"%job.reward,20,GOLD)
	var pane=box(battle_ui,Rect2(692,206,716,604),PANEL,EDGE)
	label(pane,Rect2(24,19,660,31),"DEPLOY CONSOLE",15,MINT,MONO)
	var title={"model":"Select a model","effort":"Choose effort","skill":"Apply a skill","leave":"Leave this encounter?","working":"Running inference…","result":"Turn resolved"}
	label(pane,Rect2(24,57,664,55),title[step],36,WHITE,BOLD)
	match step:
		"model":
			for i in game.party.size():
				var key=game.party[i]
				var m:Dictionary=game.models[key]
				var valid=game.eligible(m,task())
				var b=button(pane,Rect2(24,131+i*110,667,96),"",func():selected=key;step="effort";render(),false,not valid)
				box(b,Rect2(14,18,58,58),INNER if not valid else Color("#344552"))
				pic(b,Rect2(25,29,36,36),"res://assets/logos/"+m.provider+".svg")
				label(b,Rect2(89,7,427,45),m.name,26,WHITE if valid else MUTED,BOLD)
				var alloc=game.allowance(m.provider)
				var left=maxi(0,alloc-int(used.get(m.provider,0)))
				var billing="$%.2f / 1k tokens"%m.rate
				if alloc>0:billing="%d included left · $%.2f / 1k overage"%[left,m.rate]
				label(b,Rect2(89,50,550,33),billing if valid else "Unsupported input or output",17,(GOLD if alloc>0 and left==0 else MUTED) if valid else CORAL)
				icon(b,Rect2(624,29,25,25),"arrow" if valid else "lock",MINT if valid else MUTED)
		"effort","skill":
			var options:Array=game.models[selected].efforts if step=="effort" else ["No skill"]+game.skills
			for i in options.size():
				var item:String=options[i]
				var level=item if step=="effort" else effort
				var skill=item if step=="skill" and item!="No skill" else ""
				var q:Dictionary=game.quote(selected,level,skill,used)
				var b=button(pane,Rect2(24,119+i*63,667,54),"",func():
					if step=="effort":
						effort=item
						if game.skills.is_empty():deploy("")
						else:step="skill";render()
					else:deploy(skill))
				if step=="effort":b.tooltip_text="%.2f× base work · %.2f× base tokens"%[C.EFFORT[item][1],C.EFFORT[item][0]]
				elif skill!="":b.tooltip_text=C.SKILLS[skill][2]
				label(b,Rect2(14,0,283,54),item.capitalize() if step=="effort" else item,20,WHITE,BOLD)
				var note="%d tok  ·  $%.2f"%[q.tokens,q.cost]
				if q.spill:note="API overage · "+note
				elif q.cost==0:note="%d tok · included"%q.tokens
				label(b,Rect2(284,0,365,54),note,16,CORAL if q.spill or q.cost>=game.cash else MINT,MONO,HORIZONTAL_ALIGNMENT_RIGHT)
			button(pane,Rect2(24,528,191,45),"←  Back",go_back)
		"working","result":
			var good=report_color!=CORAL
			var fx=box(pane,Rect2(25,143,664,286),Color("#20362f") if good else Color("#472e30"),MINT if good else CORAL)
			icon(fx,Rect2(274,44,115,106),"chip" if step=="working" else ("check" if good else "alert"),MINT if good else CORAL)
			label(fx,Rect2(25,182,612,58),game.models[selected].name if step=="working" else report,22,WHITE,BOLD,HORIZONTAL_ALIGNMENT_CENTER,true)
			var tween=create_tween()
			if good:tween.tween_property(fx,"modulate:a",.62,.21);tween.tween_property(fx,"modulate:a",1,.26)
			else:
				for offset in [7,-6,4,-2,0]:tween.tween_property(fx,"position:x",25+offset,.055)
		"leave":
			label(pane,Rect2(25,134,660,91),"You keep your party. Tokens already used remain billed, and this brief’s progress is lost.",22,MUTED,FACE,HORIZONTAL_ALIGNMENT_LEFT,true)
			button(pane,Rect2(25,246,320,54),"Keep working",go_back,true)
			button(pane,Rect2(363,246,327,54),"Return to street",func():finished.emit("retreat"))
	box(battle_ui,Rect2(32,830,1376,1),EDGE)
	label(battle_ui,Rect2(32,845,1376,42),report,18,report_color,FACE,HORIZONTAL_ALIGNMENT_LEFT,true)

func progress_row(p:Control,y:int,caption:String,value:float,tint:Color):
	label(p,Rect2(23,y,512,34),caption,19,WHITE)
	label(p,Rect2(538,y,75,34),"%d%%"%floori(value),18,tint,MONO,HORIZONTAL_ALIGNMENT_RIGHT)
	box(p,Rect2(23,y+39,590,12),INNER,EDGE)
	if value>0:box(p,Rect2(23,y+39,5.9*minf(value,100),12),tint)

func retreat():
	if busy:return
	step="leave"
	render()

func go_back():
	if busy:return
	step="effort" if step=="skill" else "model"
	render()

func _unhandled_key_input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		if step=="model":retreat()
		else:go_back()
		get_viewport().set_input_as_handled()

func rival_turn():
	if not job.has("rival") or rival_index>=job.tasks.size():return
	var key:String=job.rival
	var efforts:Array=game.models[key].efforts
	var level:String=efforts[floori(efforts.size()*0.5)]
	var q:Dictionary=game.quote(key,level,"",{})
	# Rivals run on API access, independently of the player's provider plan.
	var cost:float=snappedf(q.tokens*game.models[key].rate/1000.0,.01)
	if cost>rival_cash:return
	rival_cash=snappedf(rival_cash-cost,.01)
	rival_progress+=game.work(key,level,"",job.tasks[rival_index],rng)
	if rival_progress>=100:
		rival_index+=1
		rival_progress=100 if rival_index==job.tasks.size() else 0

func deploy(skill:String):
	if busy:return
	busy=true
	step="working"
	var q:Dictionary=game.quote(selected,effort,skill,used)
	var provider:String=game.models[selected].provider
	report="Deploying %s · %d tokens · $%.2f"%[game.models[selected].name,q.tokens,q.cost]
	report_color=MINT
	render()
	await get_tree().create_timer(.48).timeout
	game.cash=snappedf(maxf(0,game.cash-q.cost),.01)
	used[provider]=int(used.get(provider,0))+q.tokens
	if game.cash<=0:
		finished.emit("broke")
		return
	var gain=game.work(selected,effort,skill,task(),rng)
	var old=progress
	progress=minf(100,progress+gain)
	rival_turn()
	report=("No progress · failed generation" if gain==0 else "+%d%% progress"%roundi(progress-old))+"   ·   $%.2f billed"%q.cost
	if q.spill:report+="   ·   API overage"
	report_color=CORAL if gain==0 else MINT
	step="result"
	render()
	await get_tree().create_timer(.78).timeout
	if progress>=100:
		task_index+=1
		if task_index>=job.tasks.size():
			finished.emit("win")
			return
		progress=0.0
		report="Brief delivered. Your client has issued the next task."
	if job.has("rival") and rival_index>=job.tasks.size():
		finished.emit("race")
		return
	turn+=1
	step="model"
	busy=false
	render()
