extends RefCounted
## One encounter. Quotes are deterministic and side-effect free. Only play() spends.
const C = preload("res://game/core/catalog.gd")

var job: Dictionary
var profile: Dictionary
var rng = RandomNumberGenerator.new()
var turn := 0
var status := "active" # won, lost, broke, forfeited
var reason := ""
var player: Dictionary
var rival: Dictionary = {}
var result: Dictionary = {}
var seen := {}

func _init(contract: Dictionary, state: Dictionary, random_seed: int = -1):
	job = contract
	profile = state
	assert(C.missing(job, profile.party).is_empty())
	if random_seed == -1:
		rng.randomize()
	else:
		rng.seed = random_seed
	player = _side(state.cash)
	if not job.rival.is_empty():
		rival = _side(job.rival.budget)
		assert(C.missing(job, job.rival.party).is_empty())

static func _side(cash: int) -> Dictionary:
	return {"index":0, "progress":0.0, "cash":cash, "tokens":0, "usage":{}, "spent":0,
		"misses":0, "dry":0, "last":"", "out":false}

func current(side: Dictionary = player) -> Dictionary:
	return job.tasks[mini(side.index, job.tasks.size() - 1)]

func allowance(provider: String) -> int:
	return C.PLANS[profile.plans.get(provider, 0)].tokens

func remaining(provider: String) -> int:
	return maxi(0, allowance(provider) - player.usage.get(provider, 0))

func quote(id: String, effort: String, skill: String = "none", opponent: bool = false) -> Dictionary:
	var side = rival if opponent else player
	if status != "active" or side.is_empty() or side.index >= job.tasks.size():
		return {}
	var task = current(side)
	var roster: Array = job.rival.party if opponent else profile.party
	if id not in roster or not C.supports(id, task.kind):
		return {}
	var model: Dictionary = C.MODELS[id]
	var learned: Array = job.rival.skills if opponent else profile.skills
	if effort not in model.efforts or (skill != "none" and skill not in learned):
		return {}
	var level: Array = C.EFFORTS[effort]
	var tool: Dictionary = C.SKILLS[skill]
	var family: String = model.provider
	var tier = 0 if opponent else allowance(family)
	var available = 0 if opponent else remaining(family)
	var base = 1000.0 * level[1]
	var perks: Dictionary = {"tempo":job.rival.level, "focus":job.rival.level} if opponent else profile.perks
	var tokens = roundi(base * tool.cost * (1.0 - 0.03 * perks.get("cache", 0)))
	var covered = mini(available, tokens)
	var billable = tokens - covered
	var price = ceili(billable * model.rate / 1000.0)
	var stats: Array = model.stats
	var handling = 0.4 + stats[2] * 0.085
	var linked = side.last != "" and C.MODELS[side.last].provider != family
	# A practiced model has a slight advantage. Link different providers for burst work.
	var practice = job.rival.level if opponent else mini(5, profile.practice.get(id, 0) / 10)
	var speed = model.speed * (1 + 0.04 * perks.get("tempo", 0)) * lerpf(1.0, tool.get("speed", 1.0), handling)
	var consistency = stats[7] + level[3] + practice * 0.18
	if skill == "agents":
		consistency *= lerpf(tool.retention[0], tool.retention[1], stats[2] / 10.0)
	else:
		consistency *= lerpf(1.0, tool.get("consistency", 1.0), handling)
	var risk = clampf(0.244 + task.temper * 0.018 - consistency * 0.028 - 0.01 * perks.get("focus", 0), 0.015, 0.43)
	if side.dry >= 2:
		risk = 0.0
	var weight := 0.0
	var ability := 0.0
	for i in range(task.difficulty.size()):
		var difficulty: float = task.difficulty[i]
		if difficulty <= 0.0:
			continue
		weight += difficulty
		var rating = stats[i]
		if tool.get("stat", -1) == i:
			rating *= lerpf(1.0, tool.power, handling)
		ability += rating * difficulty
	ability /= weight
	var resistance = task.general * (0.70 + weight / 22.0) * (1.0 + task.temper * 0.021)
	var work = ability * (0.56 + speed / 110.0) * level[2] * (1.0 + practice * 0.025)
	if linked:
		work *= 1.12
	return {"id":id, "effort":effort, "skill":skill, "provider":family, "tokens":tokens,
		"covered":covered, "over":tier > 0 and billable > 0, "price":price, "linked":linked,
		"risk":risk, "spread":clampf(0.27 - consistency * 0.017 + task.temper * 0.012, 0.055, 0.34),
		"gain":work / resistance, "affordable":side.cash >= price}

func minimum_quote(id: String) -> Dictionary:
	if not C.supports(id, current().kind):
		return {}
	return quote(id, C.MODELS[id].efforts[0])

func lowest_price() -> int:
	var price = -1
	for id in profile.party:
		var cheapest = minimum_quote(id)
		if not cheapest.is_empty() and (price==-1 or cheapest.price<price):
			price=cheapest.price
	return price

func can_play() -> bool:
	var price=lowest_price()
	return price>=0 and price<=player.cash

func _rival_plan() -> Dictionary:
	# The challenger sees their own brief and balance only. They conserve across tasks.
	if rival.out:
		return {}
	var best = {}
	var score = -INF
	var left = job.tasks.size() - rival.index
	var limit = float(rival.cash) / left
	var careful = job.rival.style == "thrifty"
	for id in job.rival.party:
		if not C.supports(id, current(rival).kind):
			continue
		for effort in C.MODELS[id].efforts:
			for skill in ["none"] + job.rival.skills:
				var option = quote(id, effort, skill, true)
				if not option.affordable:
					continue
				var gain = minf(option.gain, (1.0 - rival.progress) * 1.07)
				var value = gain * (1.0 - option.risk)
				value /= 1.0 + (option.price / limit) * (1.1 if careful else 0.26)
				if value > score:
					score = value
					best = option
	return best

func _resolve(side: Dictionary, option: Dictionary) -> Dictionary:
	var event = option.duplicate()
	event.kind = current(side).kind
	var family = option.provider
	side.cash -= option.price
	side.spent += option.price
	side.tokens += option.tokens
	side.usage[family] = side.usage.get(family, 0) + option.tokens
	side.last = option.id
	event.failed = rng.randf() < option.risk
	event.before = side.progress
	event.task = side.index
	if event.failed:
		side.misses += 1
		side.dry += 1
	else:
		side.dry = 0
		side.progress += option.gain * rng.randf_range(1 - option.spread, 1 + option.spread)
	event.after = minf(side.progress, 1.0)
	event.complete = side.progress >= 1.0
	if event.complete:
		side.progress = 0.0
		side.index += 1
	return event

func play(id: String, effort: String, skill: String = "none") -> Dictionary:
	var option = quote(id, effort, skill)
	if option.is_empty() or not option.affordable:
		return {}
	var response = _rival_plan() if not rival.is_empty() else {}
	turn += 1
	seen[id] = seen.get(id, 0) + 1
	var event = _resolve(player, option)
	profile.cash = player.cash
	event.opponent = {}
	if not response.is_empty():
		event.opponent = _resolve(rival, response)
	elif not rival.is_empty():
		rival.out = true
	_check_result()
	result = event
	return event

func _check_result():
	var finished = player.index == job.tasks.size()
	var beaten = not rival.is_empty() and rival.index == job.tasks.size()
	if finished and (not beaten or player.tokens <= rival.tokens):
		status = "won"
		reason = "Photo finish! You used fewer tokens." if beaten else "Every task delivered."
		if beaten and player.tokens == rival.tokens:
			reason = "Exact tie! Kit wins the tiebreak."
	elif beaten:
		status = "lost"
		reason = "They used fewer tokens." if finished else job.name + " delivered first."
	elif turn >= job.limit:
		status = "lost"
		reason = "The deadline passed."
	elif not can_play():
		status = "broke"
		reason = "You can’t fund another compatible turn."
	if status == "lost" and profile.cash <= 0:
		status = "broke"

func withdraw():
	if status != "active":
		return
	status = "forfeited" if profile.cash > 0 else "broke"
	reason = "You kept the unspent balance."

func bonus_earned() -> bool:
	match job.bonus:
		"relay": return seen.size() >= 3
		"clean": return player.misses == 0
		"rush": return turn <= floori(job.limit * 0.70)
	return false

func bonus_text() -> String:
	match job.bonus:
		"relay": return "Use 3 different models"
		"clean": return "Finish without a miss"
	return "Deliver in %d turns" % floori(job.limit * 0.70)

