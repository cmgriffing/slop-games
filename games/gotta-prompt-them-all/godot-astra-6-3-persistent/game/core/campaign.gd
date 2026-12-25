extends RefCounted

const C = preload("res://game/core/catalog.gd")
const CHAPTERS = [
	preload("res://game/data/chapters/juniper.gd").DATA,
	preload("res://game/data/chapters/lantern.gd").DATA,
	preload("res://game/data/chapters/ferry.gd").DATA,
	preload("res://game/data/chapters/cypress.gd").DATA,
	preload("res://game/data/chapters/mission.gd").DATA,
	preload("res://game/data/chapters/arcade.gd").DATA,
	preload("res://game/data/chapters/glass.gd").DATA,
	preload("res://game/data/chapters/sutro.gd").DATA,
	preload("res://game/data/chapters/afterlight.gd").DATA,
	preload("res://game/data/chapters/foundry.gd").DATA,
	preload("res://game/data/chapters/meridian.gd").DATA,
	preload("res://game/data/chapters/beacon.gd").DATA,
]
const FINAL = 11
const REQUIRED = 8
const PER_DISTRICT = 10
const NEEDS = [[], [0], [0], [1, 2], [1, 2], [1, 2], [3, 4, 5], [6], [], [8]]
const FEES = [595, 665, 710, 790, 825, 880, 980, 975, 945, 990, 930, 970]

static func id(area: int, slot: int) -> String:
	return "%d.%d" % [area, slot]

static func contract(area: int, slot: int) -> Dictionary:
	var data: Array = CHAPTERS[area].jobs[slot]
	var boss = slot == 7
	var extra = slot >= REQUIRED
	var temperament = snappedf(clampf(1.4 + (slot * 7 + area * 3) % 5 * 0.85 + area * 0.36 + (1.4 if boss else 0.0), 0.5, 10.0), 0.1)
	var tasks = []
	var weight := 0.0
	var volume := 0.0
	for line in data[5].split("|"):
		var t = C.task_from_text(line, temperament, area)
		tasks.append(t)
		weight += 0.73 + t.scope * 0.14 + (0.15 if t.kind not in ["k", "d", "c"] else 0.0)
		volume += t.scope
	var payout = FEES[area] * weight * (1.28 if boss else 1.0)
	var limit = ceili(tasks.size() * (1.7 + area * 0.034) + volume * 0.26) + (1 if boss else 2)
	var rival = _rival(area, slot, tasks.size())
	if area>0:
		limit -= (1 if area<=2 else 2)
	if area>=4 and rival.is_empty():
		limit -= (2 if area<=8 else 1)
	if area == 0 and slot == 0:
		payout = 1225
		limit = 7
	if not rival.is_empty():
		limit += 3
		payout *= 1.18
	return {"id":id(area, slot), "area":area, "slot":slot, "name":data[0], "role":data[1], "title":data[2],
		"speech":data[3], "reply":data[4], "tasks":tasks, "temper":temperament, "rival":rival,
		"boss":boss, "extra":extra, "pay":roundi(payout / 25.0) * 25, "limit":limit,
		"bonus":["clean", "rush", "relay"][(area + slot) % 3]}

static func _rival(area: int, slot: int, count: int) -> Dictionary:
	# Each developer has real models and an independent API balance.
	if area < 6 or not (slot in [6, 7, 9] or (area >= 8 and slot == 3) or (area >= 9 and slot == 5)):
		return {}
	var thrifty = (area + slot) % 2 == 1 and slot!=7
	var party = ["sonnet", "flash3", "banana", "audio", "omni", "lyria"]
	if area >= 7 or slot==7:
		party = ["gpt", "flash3", "image2", "audio", "omni2", "lyria"]
	if area >= 9:
		party = ["gpt", "gpro", "image2", "audio", "omni2", "lyria"]
	if area >= 10:
		party[0] = "opus"
	if thrifty:
		party[0] = "seekpro" if area >= 7 else "sonnet"
		party[1] = "flash3"
	var skills = ["docs", "search"] if thrifty else ["spec", "design"]
	if (area >= 8 or slot == 7) and not thrifty:
		skills.append("agents")
	if area >= 10 and not thrifty:
		skills.append("docs")
	var funds = (1830 + (area - 6) * 446) * count
	return {"level":clampi(area-5+int(slot==7),1,4), "style":"thrifty" if thrifty else "fast", "party":party,
		"skills":skills,
		"budget":roundi(funds * (1.31 if thrifty else (1.14 if slot==7 else 0.96)))}

static func count_done(s: Dictionary, area: int, include_extra: bool = false) -> int:
	var result = 0
	for slot in range(PER_DISTRICT if include_extra else REQUIRED):
		if id(area, slot) in s.done:
			result += 1
	return result

static func gate(s: Dictionary, area: int, slot: int) -> String:
	if area > s.seals.size():
		return "Collect the seal in " + CHAPTERS[s.seals.size()].name + " first."
	var missing = PackedStringArray()
	for prerequisite in NEEDS[slot]:
		if id(area, prerequisite) not in s.done:
			missing.append(CHAPTERS[area].jobs[prerequisite][0])
	if not missing.is_empty():
		return "First help " + " and ".join(missing) + "."
	if slot == 7 and area not in s.switches:
		return "Reconnect the gold junction box in " + CHAPTERS[area].name + "."
	return ""

static func next_stop(s: Dictionary) -> int:
	# 10 = switch, 11 = next street, 12 = free roam
	var area: int = s.area
	for slot in range(REQUIRED):
		if id(area, slot) not in s.done:
			if slot == 7 and area not in s.switches:
				return 10
			return slot
	return 11 if s.seals.size() <= FINAL else 12

static func objective(s: Dictionary) -> String:
	var index = next_stop(s)
	match index:
		10: return "Connect the gold junction box"
		11: return "Travel to " + CHAPTERS[s.seals.size()].name
		12: return "Explore San Faro"
	var row = CHAPTERS[s.area].jobs[index]
	return "Meet " + row[0] + "  ·  " + row[2]

