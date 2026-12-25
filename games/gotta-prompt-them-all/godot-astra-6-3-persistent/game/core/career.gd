extends RefCounted
## Persistent run state. The battle keeps a reference to s for its immediate API debits.
const C = preload("res://game/core/catalog.gd")
const Story = preload("res://game/core/campaign.gd")
const START_CASH = 1400
const REPUTATION = [0, 4, 10, 18, 27, 37, 49, 63, 79, 97, 117, 139, 163, 189, 217, 247]
const RANKS = ["Graduate", "Freelancer", "Apprentice", "Builder", "Integrator", "Specialist",
	"Consultant", "Architect", "Principal", "Partner", "Fellow", "Steward", "Luminary",
	"Trailblazer", "Visionary", "City legend"]
const PERKS = {
	"focus":["Steady hands", "Lower the chance of a miss by 1 percentage point per rank."],
	"cache":["Token cache", "Save 3% of tokens per rank without reducing work."],
	"tempo":["Overclock", "Add 4% throughput per rank."],
}
var s: Dictionary

func _init():
	fresh()

func fresh():
	s = {"area":0, "cash":START_CASH, "site":"home", "owned":["oss", "llama"],
		"party":["oss", "llama"], "skills":[], "plans":{}, "practice":{}, "rep":0,
		"done":{}, "seals":[], "switches":[], "postcards":[], "visited":[], "lost":0,
		"jobs":0, "total_billed":0, "seconds":0.0, "couriers":0, "parcel":-1,
		"perks":{"focus":0, "cache":0, "tempo":0}, "stars":0}

func rank() -> int:
	var level = REPUTATION.size() - 1
	while s.rep < REPUTATION[level]:
		level -= 1
	return level

func district() -> int:
	return mini(s.seals.size(), Story.FINAL)

func community() -> int:
	return s.seals.count(0)

func model_price(id: String) -> int:
	return C.model_price(id, community())

func train(perk: String) -> bool:
	if s.stars <= 0 or not PERKS.has(perk) or s.perks[perk] >= 5:
		return false
	s.perks[perk] += 1
	s.stars -= 1
	return true

func equip(id: String) -> bool:
	if id not in s.owned:
		return false
	if id in s.party:
		if s.party.size() == 1:
			return false
		s.party.erase(id)
	elif s.party.size() < C.PARTY_SIZE:
		s.party.append(id)
	else:
		return false
	return true

func swap_model(outgoing: String, incoming: String) -> bool:
	if incoming not in s.owned or incoming in s.party or outgoing not in s.party:
		return false
	s.party[s.party.find(outgoing)] = incoming
	return true

func buy_model(id: String) -> bool:
	if id in s.owned or not C.MODELS.has(id) or C.MODELS[id].district > district():
		return false
	var price = model_price(id)
	if price >= s.cash:
		return false
	s.cash -= price
	s.owned.append(id)
	equip(id)
	return true

func buy_skill(id: String) -> bool:
	if not C.SKILLS.has(id) or id == "none" or id in s.skills:
		return false
	var tool = C.SKILLS[id]
	if tool.price >= s.cash or tool.district > district():
		return false
	s.cash -= tool.price
	s.skills.append(id)
	return true

func plan_price(provider: String, tier: int) -> int:
	return C.PLANS[tier].price - C.PLANS[s.plans.get(provider, 0)].price

func buy_plan(provider: String, tier: int) -> bool:
	if not C.PROVIDERS.has(provider) or tier <= s.plans.get(provider, 0) or tier >= C.PLANS.size():
		return false
	var price = plan_price(provider, tier)
	if price >= s.cash or district() < C.PLANS[tier].district:
		return false
	s.cash -= price
	s.plans[provider] = tier
	return true

func blocked(job: Dictionary) -> String:
	var gate = Story.gate(s, job.area, job.slot)
	if gate != "":
		return gate
	var gaps = C.missing(job, s.party)
	if gaps.is_empty():
		return ""
	var kind = gaps[0]
	return C.need(kind) + " required. " + C.suggestion(kind, s.owned, district(), community()) + "."

func settle(battle: RefCounted) -> Dictionary:
	if battle.status == "active" or battle.status == "paid":
		return {}
	var victory = battle.status == "won"
	var job = battle.job
	var repeated = s.done.has(job.id)
	var payment = 0
	var bonus = 0
	var last = rank()
	s.total_billed += battle.player.spent
	if victory:
		payment = roundi(job.pay * (0.52 if repeated else 1.0))
		if battle.bonus_earned():
			bonus = roundi(payment * 0.22)
		s.cash += payment + bonus
		s.jobs += 1
		if not repeated:
			s.rep += (5 if job.boss else (3 if job.extra else 2))
			s.stars += rank() - last
		s.done[job.id] = mini(battle.turn, s.done.get(job.id, 999))
		for id in battle.seen:
			s.practice[id] = s.practice.get(id, 0) + battle.seen[id]
	else:
		s.lost += 1
	battle.status = "paid"
	return {"payment":payment, "bonus":bonus, "again":repeated, "advanced":rank() > last}

func choose_seal(area: int, choice: int) -> bool:
	if s.seals.size() != area or not s.done.has(Story.id(area, 7)) or choice not in [0, 1]:
		return false
	s.seals.append(choice)
	if choice == 1:
		s.cash += grant(area)
	return true

static func grant(area: int) -> int:
	return (16 + area * 7) * 100

func collect(index: int) -> int:
	var key = Story.id(s.area, index)
	if index < 0 or index > 2 or key in s.postcards:
		return 0
	s.postcards.append(key)
	var tip = (2 + s.area) * 100
	s.cash += tip
	return tip

func courier_fee() -> int:
	return (7 + 2 * s.area) * 100

func playtime() -> String:
	var minutes = int(s.seconds / 60)
	return "%dh %02dm" % [minutes / 60, minutes % 60]

