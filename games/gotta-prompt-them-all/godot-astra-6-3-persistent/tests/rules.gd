extends SceneTree
## Exercise money, media, persistence and progression independently of rendering.
const C = preload("res://game/core/catalog.gd")
const Story = preload("res://game/core/campaign.gd")
const Career = preload("res://game/core/career.gd")
const Battle = preload("res://game/core/battle.gd")
const Store = preload("res://game/core/checkpoint.gd")
const Plan = preload("res://game/world/plan.gd")
const Board = preload("res://game/core/switchboard.gd")
var checks := 0
var failures := 0

func _init():
	catalog()
	scripted_jobs()
	money_and_unlocks()
	billing()
	progress()
	race()
	saves()
	print("Rules: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func expect(value, what):
	checks += 1
	if not value:
		printerr("FAILED ",what)
		failures += 1

func catalog():
	expect(C.MODELS.size()>=28,"full roster")
	var ids = {}
	for id in C.MODELS:
		var row = C.MODELS[id]
		expect(row.slug.get_slice("/",0)==row.provider and not ids.has(row.slug),id+" unique provider ID")
		ids[row.slug]=true
		expect(C.logo(row.provider).get_width()>0,id+" logo")
		expect(row.rate>0 and row.speed>0 and row.price>=0,id+" pricing")
		expect(not row.efforts.is_empty() and row.efforts.all(func(e):return e in C.EFFORTS),id+" legal effort levels")
		expect(row.stats.size()==C.STATS.size(),id+" stat count")
		for i in row.stats.size():
			var n = float(row.stats[i])
			var media = C.STATS[i].to_lower()
			var can_read = media in row.inputs or media in row.outputs
			var must_have = i not in [4,5,6] or can_read
			expect(n>=0 and n<=10 and is_equal_approx(n,snappedf(n,0.1)) and ((n>0)==must_have),id+" "+media)
	for key in C.SPECIALTIES:
		expect(C.MODELS.keys().any(func(id):return C.supports(id,key)),"cover "+key)
		var pair = preload("res://game/world/call_effects.gd").media(key)
		var spec = C.SPECIALTIES[key]
		expect(pair.size()==2,"both effects for "+key)
		for i in 2:
			expect(spec[i]=="text" or spec[i]==pair[i],"media direction for "+key)
	expect(C.supports("mini","p") and not C.supports("mini","i"),"reading differs from drawing")
	expect(C.supports("vox","a") and not C.supports("vox","r"),"reading differs from editing audio")
	expect(C.supports("flash","v") and not C.supports("flash","f"),"reading differs from generating video")
	expect(C.supports("omni","e") and C.supports("lyria","h"),"mixed features")

func scripted_jobs():
	var titles = {}
	var kinds = {}
	var total = 0
	var main_count = 0
	var rivals = 0
	for area in Story.CHAPTERS.size():
		var chapter = Story.CHAPTERS[area]
		expect(chapter.jobs.size()==Story.PER_DISTRICT,chapter.name+" jobs")
		expect(chapter.notes.size()==3 and chapter.replies.size()==2 and chapter.options.size()==2,chapter.name+" story")
		var roster=C.MODELS.keys().filter(func(id):return C.MODELS[id].district<=area)
		for slot in chapter.jobs.size():
			var job=Story.contract(area,slot)
			expect(not job.title in titles,"unique contract "+job.title)
			titles[job.title]=true
			expect(job.tasks.size()>0 and job.limit>=job.tasks.size() and job.pay>0,job.id+" terms")
			expect(C.missing(job,roster).is_empty(),job.id+" obtainable media")
			if not job.rival.is_empty():
				rivals+=1
				expect(job.rival.budget>0 and job.rival.party.size()<=C.PARTY_SIZE,job.id+" real competitor")
				expect(C.missing(job,job.rival.party).is_empty(),job.id+" capable competitor")
			for t in job.tasks:
				total+=1
				if not job.extra:main_count+=1
				kinds[t.kind]=true
				expect(not t.title.is_empty() and t.general>0 and t.scope in range(1,11),job.id+" task scope")
				expect(t.temper>=0.11 and t.temper<=10 and is_equal_approx(t.temper,snappedf(t.temper,0.1)),job.id+" temperament")
				expect(t.difficulty.all(func(n):return n>=0 and n<=10 and is_equal_approx(n,snappedf(n,0.1))),job.id+" difficulty")
		var board = Board.new(area)
		expect(not board.solved(),"unsolved "+chapter.name)
		for i in board.tiles.size():
			if board.solved():break
			board.hint()
		expect(board.solved(),"solvable "+chapter.name)
	expect(kinds.size()==C.SPECIALTIES.size(),"the campaign uses all modality pairs")
	print("Content: %d chapters, %d jobs (%d races), %d tasks (%d required), %d kinds." % [
		Story.CHAPTERS.size(),titles.size(),rivals,total,main_count,kinds.size()])

func money_and_unlocks():
	var career = Career.new()
	var s = career.s
	expect(s.cash==1400 and s.plans.is_empty() and s.skills.is_empty(),"starter balance")
	expect(not career.buy_model("mini") and s.cash==1400,"do not spend last cent")
	expect(not career.equip("flash") and not career.train("cache"),"no free items")
	expect(career.equip("oss") and not career.equip("llama") and career.equip("oss"),"keep at least one")
	expect(Story.gate(s,1,0)!="" and Story.gate(s,0,6)!="" and Story.gate(s,0,0)=="","story gates")
	expect(not career.choose_seal(0,0),"cannot skip the chair")
	s.cash = 500000
	expect(not career.buy_plan("openai",1) and not career.buy_skill("agents") and not career.buy_model("opus"),"sealed unlocks")
	s.done["0.1"]=4
	s.done["0.2"]=7
	var job = Story.contract(0,3)
	expect(career.blocked(job).contains("Image input"),"explain media gate")
	expect(career.buy_model("mini") and career.blocked(job)=="","equip required model")
	expect(not career.buy_model("mini"),"no duplicate purchase")
	s.done["0.6"]=12
	expect(Story.gate(s,0,7).contains("junction"),"need switch")
	s.done["0.7"]=16
	expect(career.choose_seal(0,0) and not career.choose_seal(0,1),"one choice per seal")
	expect(career.model_price("vox")==3413,"discount rounds to cents")
	expect(C.suggestion("a",s.owned,1,career.community()).contains(C.money(career.model_price("vox"))),"discount in help")
	expect(career.buy_plan("openai",1) and not career.buy_plan("openai",1),"one plan per family")
	expect(career.plan_price("openai",2)==C.PLANS[2].price-C.PLANS[1].price,"plan upgrade credit")
	expect(career.buy_skill("docs") and not career.buy_skill("docs"),"learn once")
	for id in ["scout","flashimg","vox","coder"]:expect(career.buy_model(id),id+" available")
	expect(s.party.size()==6 and s.owned.size()==7,"overflow model goes to bench")
	var previous = s.party.duplicate()
	expect(not career.swap_model("oss","opus") and not career.swap_model("oss","vox"),"reject locked or already equipped replacements")
	expect(s.party==previous and career.swap_model("mini","coder"),"full party swap")
	expect(s.party.find("coder")==previous.find("mini") and career.swap_model("coder","mini") and s.party==previous,"swap preserves slot and can be undone")
	expect(C.recommended_model("a",s.owned,1)=="vox","favor compatible owned model")
	expect(career.equip("scout") and career.equip("coder"),"swap model")
	expect(career.collect(0)>0 and career.collect(0)==0,"postcard can be collected once")
	s.stars=6
	for i in 5:expect(career.train("tempo"),"spend stat point")
	expect(not career.train("tempo") and s.stars==1,"perk cap")

func long_job():
	var job = Story.contract(0,0)
	job.tasks=[C.task_from_text("c10 Write the billing report",9.7,11)]
	job.limit=20
	return job

func billing():
	var s=Career.new().s
	s.party.append("mini")
	s.plans.openai=1
	var b = Battle.new(long_job(),s,101)
	expect(b.lowest_price()==0 and s.cash==1400,"preview starts covered and debits nothing")
	expect(b.quote("mini","high").is_empty() and b.quote("mini","standard","spec").is_empty(),"only owned skills and real effort")
	expect(b.play("opus","max").is_empty() and b.turn==0 and s.cash==1400,"invalid party action free")
	expect(b.play("oss","medium").price==0 and b.remaining("openai")==1200,"covered API call")
	expect(b.play("llama","standard").price==87 and b.remaining("openai")==1200,"other provider billed independently")
	expect(b.play("mini","standard").price==0 and b.remaining("openai")==200,"family pool shared")
	var q=b.quote("oss","medium")
	expect(b.lowest_price()==80,"compare partial overage and uncovered provider")
	expect(q.price==123 and q.covered==200 and q.over and q.tokens==1000,"partial overage")
	expect(s.cash==1313 and b.turn==3,"quotes do not spend")
	var event=b.play("oss","medium")
	expect(q.price==event.price and s.cash==1190 and b.remaining("openai")==0,"debit only uncovered tokens")
	expect(b.quote("oss","medium").price==153 and b.quote("mini","standard").over,"full overage")
	var fresh=Battle.new(long_job(),s,1231)
	expect(fresh.remaining("openai")==2200 and fresh.profile.cash==1190,"allowance refresh")
	s=Career.new().s
	s.cash=100
	b=Battle.new(long_job(),s,1231)
	expect(b.play("oss","high").is_empty() and s.cash==100,"disabled expensive call")
	b.play("llama","standard")
	expect(b.status=="broke" and s.cash==13,"unable to pay for any valid option")
	s=Career.new().s
	var job = Story.contract(0,0)
	job.tasks=[C.task_from_text("v2 Inspect the clip",1.0,0)]
	s.party.append("flash")
	b=Battle.new(job,s,1231)
	expect(b.minimum_quote("oss").is_empty() and b.play("oss","low").is_empty() and s.cash==1400,"unsupported turn rejected")

func progress():
	var saw_miss = false
	for n in 100:
		var s = Career.new().s
		var b = Battle.new(long_job(),s,n)
		var event = b.play("oss","medium")
		if event.failed:
			saw_miss=true
			expect(event.before==event.after and b.player.progress==0.0 and b.player.index==0 and s.cash==1247,"miss debits without advancing")
			break
	expect(saw_miss,"some turns fail")
	var career=Career.new()
	var s = career.s
	s.skills=["spec","docs","search","design","agents"]
	var b = Battle.new(long_job(),s,191)
	var base=b.quote("oss","medium")
	var spec=b.quote("oss","medium","spec")
	var agent=b.quote("oss","medium","agents")
	expect(spec.tokens>base.tokens and spec.risk<base.risk,"spec trades cost for consistency")
	expect(agent.tokens>spec.tokens and agent.risk>base.risk and agent.gain>base.gain,"agents trade reliability for speed")
	for i in 3:
		var job = long_job()
		job.tasks=[C.task_from_text(["c5 Code","k5 Read","d5 Draw"][i],4.1,4)]
		var test=Battle.new(job,s,994)
		var improved=test.quote("oss","high",["docs","search","design"][i])
		expect(improved.gain>test.quote("oss","high").gain,"stat-specific skill")
	var event = b.play("oss","medium","docs")
	expect(not event.complete and b.current().title==long_job().tasks[0].title,"unfinished brief persists")
	expect(b.quote("llama","standard").linked and not b.quote("oss","medium").linked,"link across providers")
	expect(not b.quote("oss","medium","docs").is_empty(),"skills are reusable")
	b.withdraw()
	var cash = s.cash
	var receipt = career.settle(b)
	expect(receipt.payment==0 and s.cash==cash and career.settle(b).is_empty(),"withdrawal and single settlement")
	var expired=long_job()
	expired.limit=1
	b=Battle.new(expired,s,90)
	b.play("oss","low")
	expect(b.status=="lost" and s.cash==cash-111,"deadline loss with money left")
	for round_number in 2:
		s.cash=20000
		var job=Story.contract(0,0)
		b=Battle.new(job,s,191)
		while b.status=="active":b.play("oss","high")
		expect(b.status=="won","starter win")
		var before=s.cash
		var payout=career.settle(b)
		expect(s.cash==before+payout.payment+payout.bonus and s.rep==2,"replay does not duplicate reputation")
		expect(payout.payment==(job.pay if round_number==0 else roundi(job.pay*0.52)),"replay discount")

func race():
	var s = Career.new().s
	s.cash=200000
	s.party=["opus","gpro","image2","audio","omni2","lyria"]
	var job=Story.contract(11,7)
	var b=Battle.new(job,s,991)
	var budget=b.rival.cash
	var event=b.play("audio","standard")
	expect(not event.opponent.is_empty() and event.opponent.price>0,"rival makes a real call")
	expect(b.rival.cash==budget-event.opponent.price and b.rival.cash!=s.cash,"independent rival wallet")
	var foe=b.rival
	foe.cash=0
	expect(b._rival_plan().is_empty(),"rival respects their cap")
	for tie in [false,true]:
		b=Battle.new(job,s,991)
		b.player.index=job.tasks.size()
		b.rival.index=job.tasks.size()
		b.player.tokens=5000
		b.rival.tokens=5000 if tie else 4000
		b._check_result()
		expect(b.status==("won" if tie else "lost"),"fewest tokens break tie")

func saves():
	var path = OS.get_temp_dir()+"/marigold-rules-%d.sav" % OS.get_process_id()
	var store = Store.new(path)
	var s = Career.new().s
	expect(store.restore().is_empty(),"empty slot")
	expect(not store.save(s,Plan.TRAM) and not store.save(s,Vector2.ZERO),"no save anywhere")
	expect(store.save(s,Plan.HOME),"save at home")
	s.cash=1603
	s.seals=[0]
	s.area=1
	expect(not store.save(s,Plan.HOME),"same coordinates in other district denied")
	expect(store.save(s,Plan.CAFE) and s.site=="cafe","café save")
	expect(store.restore()==s,"type preserving roundtrip")
	s.cash+=127
	expect(store.save(s,Plan.CAFE),"second generation rotates")
	var bad=FileAccess.open(path,FileAccess.WRITE)
	bad.store_string("MARIGOLD1\nbroken")
	bad.close()
	expect(store.restore().get("cash",0)==1603 and store.recovered,"corrupt checkpoint falls back")
	expect(store.save(s,Plan.CAFE) and store.restore()==s,"replace corrupted generation")
	for pair in [
		["postcards",[true]],["postcards",["0.0","0.0"]],["postcards",["0.3"]],["postcards",["8.2"]],
		["done",{"0.10":2}],["done",{"0.-1":1}],["done",{"0.1.1":1}],["done",{"1.a":3}],
		["done",{"a.1":4}],["done",{"01.1":4}],["done",{"1.1":0}],["done",{"2.1":4}],
		["visited",[0,0]],["switches",[2]],["parcel",10],["plans",{"google":10}],
	]:
		var malformed=s.duplicate(true)
		malformed[pair[0]]=pair[1]
		expect(not store.save(malformed,Plan.CAFE) and store.restore()==s,"reject invalid %s without touching the last save"%pair[0])
	s.postcards=["0.0","1.2"]
	s.done={"0.1":4,"1.0":7}
	s.switches=[0,1]
	s.visited=[0,1]
	s.parcel=3
	expect(store.save(s,Plan.CAFE) and store.restore()==s,"restore district history and active parcel")
	s.party=["nonexistent"]
	expect(not store.save(s,Plan.CAFE) and store.restore().cash==1730,"invalid party cannot overwrite")
	for suffix in ["",".bak",".new"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)
