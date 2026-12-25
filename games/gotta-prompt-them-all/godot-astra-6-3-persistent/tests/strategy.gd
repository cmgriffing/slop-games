extends RefCounted
## A test player that spends only earned cash, with no access to upcoming RNG.
const C = preload("res://game/core/catalog.gd")

# Shopping order and reserve. Stay solvent by leaving money for the next contract.
const GOALS = [
	["flashimg", "spec"],
	["vox", "coder", "google:1", "docs"],
	["flash", "voice", "openai:1", "search"],
	["banana", "agents", "design"],
	["omni", "google:2", "lyria"],
	["audio", "ossxl"],
	["sonnet", "flash3", "openai:2"],
	["image2", "anthropic:1"],
	["omni2", "gpro", "google:3"],
	["gpt", "openai:3"],
	["opus", "anthropic:2"],
	["anthropic:3"]
]
const RESERVES = [1000,1650,2450,3150,4700,5500,8300,9200,13800,16000,18900,23400]

static func stock(career):
	var s = career.s
	for perk in ["tempo","focus","cache"]:
		while career.train(perk):pass
	for area in range(s.area+1):
		for goal in GOALS[area]:
			var reserve = RESERVES[s.area]
			if goal in C.MODELS:
				if goal not in s.owned and s.cash >= reserve + career.model_price(goal):
					assert(career.buy_model(goal))
			elif goal in C.SKILLS:
				if goal not in s.skills and s.cash >= reserve + C.SKILLS[goal].price:
					assert(career.buy_skill(goal))
			else:
				var provider = goal.get_slice(":",0)
				var tier = int(goal.get_slice(":",1))
				if tier > s.plans.get(provider,0) and s.cash >= reserve + career.plan_price(provider,tier):
					assert(career.buy_plan(provider,tier))

static func party(career,job):
	var s = career.s
	var desired = []
	var slots = [
		["opus","gpt","sonnet","ossxl","coder","oss"],
		["gpro","flash3","flash","vox","llama"],
		["image2","banana","flashimg"],
		["audio","voice"],
		["omni2","omni"],
		["lyria"] if job.tasks.any(func(t):return t.kind=="h") else ["gpt","sonnet","ossxl","coder","oss","llama"]
	]
	for row in slots:
		for model in row:
			if model in s.owned and model not in desired:
				desired.append(model)
				break
	for model in s.party.duplicate():
		if model not in desired:career.equip(model)
	for model in desired:
		if model not in s.party:career.equip(model)
	return C.missing(job,s.party)

static func pick(b) -> Dictionary:
	var best = {}
	var score = -1.0
	var time_value = 99.0 + b.job.area*48.0
	var remaining = b.job.tasks.size()-b.player.index
	var rush = not b.rival.is_empty() or float(b.job.limit-b.turn)/remaining<2.24
	if rush:time_value*=19.0
	for id in b.profile.party:
		if not C.supports(id,b.current().kind):continue
		for effort in C.MODELS[id].efforts:
			for skill in ["none"]+b.profile.skills:
				var option=b.quote(id,effort,skill)
				if not option.affordable:continue
				var gain = minf(option.gain,(1-b.player.progress)*1.104)
				var quality = gain*(1-option.risk)/(time_value+option.price)
				if quality>score:
					score=quality
					best=option
	return best
