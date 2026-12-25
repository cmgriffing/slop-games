extends RefCounted
## Immutable battle data. Money is always an integer number of cents.

const MODELS = preload("res://game/data/models.gd").MODELS
const PROVIDERS = {
	"openai": ["OpenAI", preload("res://assets/brand/openai.svg")],
	"meta-llama": ["Meta", preload("res://assets/brand/meta-color.svg")],
	"google": ["Google", preload("res://assets/brand/google-color.svg")],
	"qwen": ["Qwen", preload("res://assets/brand/qwen-color.svg")],
	"mistralai": ["Mistral", preload("res://assets/brand/mistral-color.svg")],
	"deepseek": ["DeepSeek", preload("res://assets/brand/deepseek-color.svg")],
	"anthropic": ["Anthropic", preload("res://assets/brand/anthropic.svg")],
}
const PARTY_SIZE = 6
const STATS = ["Coding", "Knowledge", "Tools", "Design", "Image", "Audio", "Video", "Consistency"]
const EFFORTS = {
	# Display name, token multiplier, effective work multiplier, consistency offset.
	"none": ["Off", 0.46, 0.36, -1.0],
	"minimal": ["Minimal", 0.55, 0.49, -0.7],
	"low": ["Low", 0.72, 0.76, -0.3],
	"standard": ["Standard", 1.0, 1.0, 0.0],
	"medium": ["Medium", 1.0, 1.09, 0.0],
	"high": ["High", 1.65, 1.49, 0.65],
	"xhigh": ["Extra high", 2.3, 1.88, 0.9],
	"max": ["Max", 3.05, 2.25, 1.1],
}
const SKILLS = {
	"none": {"name":"No skill", "price":0, "district":0, "cost":1.0, "info":"Use the model as is."},
	"spec": {"name":"Spec Driven Development", "price":3200, "district":0, "cost":1.16,
		"info":"Raise consistency. Ideal for volatile clients.", "consistency":1.34},
	"docs": {"name":"Documentation", "price":5500, "district":1, "cost":1.17,
		"info":"Improve coding ability by consulting a local reference.", "stat":0, "power":1.38},
	"search": {"name":"Web Search", "price":6400, "district":1, "cost":1.18,
		"info":"Check facts to boost knowledge.", "stat":1, "power":1.42},
	"design": {"name":"Design System", "price":7600, "district":2, "cost":1.18,
		"info":"Reuse components to improve design work.", "stat":3, "power":1.4},
	"agents": {"name":"Subagent Orchestration", "price":12000, "district":3, "cost":1.54,
		"info":"Parallelize work for more speed at lower consistency.", "speed":1.74, "retention":[0.58,0.80]},
}
const PLANS = [
	{"name":"API", "tokens":0, "price":0, "district":0},
	{"name":"Solo", "tokens":2200, "price":6200, "district":1},
	{"name":"Studio", "tokens":5400, "price":27000, "district":4},
	{"name":"Collective", "tokens":9900, "price":74500, "district":8},
]
# Input, output, primary stat, supporting stat. An edit needs both directions on one model.
const SPECIALTIES = {
	"c": ["text", "text", 0, 1],
	"k": ["text", "text", 1, 0],
	"d": ["text", "text", 3, 0],
	"p": ["image", "text", 4, 1],
	"i": ["text", "image", 4, 3],
	"x": ["image", "image", 4, 3],
	"a": ["audio", "text", 5, 1],
	"s": ["text", "audio", 5, 3],
	"r": ["audio", "audio", 5, 3],
	"v": ["video", "text", 6, 1],
	"f": ["text", "video", 6, 3],
	"e": ["video", "video", 6, 3],
	"m": ["image", "video", 6, 4],
	"h": ["image", "audio", 5, 4],
}

static func money(cents: int) -> String:
	return "%s$%d.%02d" % ["−" if cents < 0 else "", absi(cents) / 100, absi(cents) % 100]

static func logo(provider: String) -> Texture2D:
	return PROVIDERS[provider][1]

static func capabilities(id: String, input: bool) -> String:
	var list: Array = MODELS[id].inputs if input else MODELS[id].outputs
	var result = PackedStringArray()
	for kind in ["text", "image", "audio", "video"]:
		if kind in list:
			result.append(kind.capitalize())
	return " · ".join(result)

static func supports(id: String, kind: String) -> bool:
	var type: Array = SPECIALTIES[kind]
	var model: Dictionary = MODELS[id]
	return type[0] in model.inputs and type[1] in model.outputs

static func need(kind: String) -> String:
	var type: Array = SPECIALTIES[kind]
	if type[0] == "text" and type[1] == "text":
		return STATS[type[2]]
	if type[0] == "text":
		return type[1].capitalize() + " output"
	if type[1] == "text":
		return type[0].capitalize() + " input"
	return type[0].capitalize() + " → " + type[1]

static func missing(job: Dictionary, party: Array) -> Array:
	var gaps = []
	for task in job.tasks:
		if task.kind in gaps:
			continue
		if not party.any(func(id): return supports(id, task.kind)):
			gaps.append(task.kind)
	return gaps

static func model_price(id: String, community: int) -> int:
	return roundi(MODELS[id].price * (1.0 - 0.025 * community))

static func recommended_model(kind: String, owned: Array, district: int) -> String:
	var cheapest = ""
	for id in MODELS:
		if not supports(id, kind):
			continue
		if id in owned:
			return id
		if MODELS[id].district <= district and (cheapest == "" or MODELS[id].price < MODELS[cheapest].price):
			cheapest = id
	return cheapest

static func suggestion(kind: String, owned: Array, district: int, community: int) -> String:
	var cheapest = recommended_model(kind,owned,district)
	if cheapest in owned:
		return "Equip " + MODELS[cheapest].name
	if cheapest == "":
		return "Unlock another district"
	return "Get " + MODELS[cheapest].name + " for " + money(model_price(cheapest, community))

static func scope_label(scope: int) -> String:
	return ["Quick", "Small", "Light", "Moderate", "Involved", "Complex", "Heavy", "Expert", "Epic", "Extreme"][clampi(scope - 1, 0, 9)]

static func task_from_text(line: String, temperament: float, district: int) -> Dictionary:
	# A compact script cue such as "i4 Paint a ferry" drives both the UI and the rules.
	var kind = line[0]
	var scope = int(line.get_slice(" ", 0).substr(1))
	assert(SPECIALTIES.has(kind) and scope >= 1 and scope <= 10, "Bad cue " + line)
	var spec: Array = SPECIALTIES[kind]
	var ratings = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	ratings[spec[2]] = snappedf(minf(10.0, 1.0 + scope * 0.9), 0.1)
	ratings[spec[3]] = snappedf(0.4 + scope * 0.24, 0.1)
	# Each district raises the size of a brief as well as the ability needed.
	var general = 4.5 + scope * 2.4 + district * 1.38
	if district>=4:
		general *= 1.13 + 0.036 * (district-4)
	return {"kind":kind, "scope":scope, "title":line.substr(line.find(" ") + 1),
		"general":general, "difficulty":ratings, "temper":temperament}

