extends RefCounted
const C = preload("res://scripts/content.gd")
const SAVE = "user://checkpoint.json"
var models:Dictionary = preload("res://data/models.json").data
var jobs = C.contracts()
var cash:float = 8.50
var district:int = 0
var pos = Vector2(.48,.70)
var owned:Array = C.STARTERS.duplicate()
var party:Array = C.STARTERS.duplicate()
var cleared:Array = []
var skills:Array = []
var plans:Dictionary = {}
var last_save = "Graduation day"

func eligible(m:Dictionary, task:Dictionary) -> bool:
	return task.inputs.all(func(v):return v in m.inputs) and task.outputs.all(func(v):return v in m.outputs)

func requirements(id:String) -> String:
	for prev in jobs[id].requires:
		if prev not in cleared:
			return "Finish “%s” first." % jobs[prev].title
	for task in jobs[id].tasks:
		if not party.any(func(key):return eligible(models[key],task)):
			return "Equip a model with %s input and %s output for “%s”." % [", ".join(task.inputs), ", ".join(task.outputs),task.title]
	return ""

func allowance(provider:String) -> int:
	return C.PLANS[plans[provider]][1] if plans.has(provider) else 0

func quote(key:String,effort:String,skill:String,used:Dictionary) -> Dictionary:
	var m:Dictionary = models[key]
	var factor:float = C.SKILLS[skill][1] if skill in C.SKILLS else 1.0
	var tokens = roundi(1000.0*C.EFFORT[effort][0]*factor)
	var left = maxi(0,allowance(m.provider)-int(used.get(m.provider,0)))
	var billed = maxi(0,tokens-left)
	return {"tokens":tokens,"cost":snappedf(billed*m.rate/1000.0,.01),"spill":allowance(m.provider)>0 and billed>0,"covered":tokens-billed}

func work(key:String,effort:String,skill:String,task:Dictionary,rng:RandomNumberGenerator) -> float:
	var m:Dictionary = models[key]
	var consistency:float = m.stats.consistency
	var speed:float = m.tps
	var tool:float = 0.6 + m.stats.tool/10.0
	var total = 0.0
	var demands = 0.0
	for stat in task.weights:
		var ability:float = m.stats[stat]
		if {"Documentation":"coding","Design System":"design","Web Search":"knowledge"}.get(skill,"")==stat:
			ability *= 1.0+0.45*tool
		total += ability*task.weights[stat]
		demands += task.weights[stat]
	if skill == "Spec Driven Development": consistency *= 1.0+0.45*tool
	if skill == "Subagent orchestration":
		speed *= 1.0+0.72*tool
		consistency *= 0.76
	if rng.randf() < clampf(.24-.018*consistency+.009*task.temperament,.035,.32): return 0
	return clampf((total/demands)*speed*C.EFFORT[effort][1]*.42* rng.randf_range(.78,1.15)/(task.difficulty*(1+demands/task.weights.size()*.065)*(1+.018*task.temperament)),1,100)

func pack() -> Dictionary:
	return {"version":1,"cash":cash,"district":district,"pos":[pos.x,pos.y],"owned":owned,"party":party,"cleared":cleared,"skills":skills,"plans":plans,"last_save":last_save}

func save_at(place:Array) -> bool:
	if place not in C.PLACES[district] or place[0] not in ["home","cafe"]: return false
	var xy:Array=C.POINTS[district][place[2]]
	if ((pos-Vector2(xy[0],xy[1]))*Vector2(960,624)).length()>72: return false
	var data = pack()
	data.last_save = place[1]
	var f = FileAccess.open(SAVE+".tmp",FileAccess.WRITE)
	if not f: return false
	f.store_string(JSON.stringify(data))
	f.flush()
	var ok = f.get_error() == OK
	f.close()
	if not ok or DirAccess.rename_absolute(SAVE+".tmp",SAVE)!=OK: return false
	last_save = place[1]
	return true

func restore() -> bool:
	if not FileAccess.file_exists(SAVE): return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not d is Dictionary or d.get("version")!=1: return false
	for k in ["owned","party","cleared","skills","pos"]:
		if not d.get(k) is Array: return false
	if d.pos.size()!=2 or d.party.is_empty() or d.party.size()>3: return false
	if not d.owned.all(func(k):return k in models) or not d.party.all(func(k):return k in d.owned): return false
	if not d.skills.all(func(k):return k in C.SKILLS) or not d.cleared.all(func(k):return k in jobs): return false
	if not d.get("plans") is Dictionary or not d.plans.keys().all(func(k):return k in C.PROVIDERS and d.plans[k] in C.PLANS): return false
	if int(d.get("district",-1)) not in range(4) or float(d.get("cash",-1))<=0: return false
	cash = d.cash
	district = int(d.district)
	pos = Vector2(d.pos[0],d.pos[1]).clamp(Vector2.ZERO,Vector2.ONE)
	owned=d.owned
	party=d.party
	cleared=d.cleared
	skills=d.skills
	plans=d.plans
	last_save=d.get("last_save","Checkpoint")
	return true
