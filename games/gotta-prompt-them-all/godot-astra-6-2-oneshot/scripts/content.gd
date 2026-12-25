extends RefCounted

const DISTRICTS = ["Mission District", "Golden Gate Park", "South of Market", "Ferry Plaza"]
const IMAGES = ["mission", "park", "soma", "ferry"]
const COORDINATES = ["37.760° N   122.419° W", "37.769° N   122.486° W", "37.779° N   122.405° W", "37.795° N   122.393° W"]
const LOCALS = ["Valencia Street", "Conservatory Walk", "Foundry Lane", "Embarcadero"]
const PROVIDERS = {"deepseek":"DeepSeek", "openai":"OpenAI", "google":"Google", "anthropic":"Anthropic"}
const STARTERS = ["deepseek/deepseek-chat-v3-0324", "openai/gpt-oss-20b"]
const SKILLS = {
	"Spec Driven Development": [15, 1.24, "Improve consistency with a written spec."],
	"Subagent orchestration": [24, 1.55, "Parallel work boosts speed at the cost of consistency."],
	"Web Search": [18, 1.20, "Look up references to improve knowledge."],
	"Design System": [20, 1.22, "Apply shared components to improve design."],
	"Documentation": [19, 1.18, "Use reference docs to improve coding."]
}
const PLANS = {"Studio":[20, 2200], "Pro":[48, 5600]}
const EFFORT = {
	"none":[0.72,0.75], "minimal":[0.78,0.82], "low":[0.85,0.93],
	"standard":[1.0,1.0], "medium":[1.12,1.18], "high":[1.70,1.46],
	"max":[2.25,1.69], "xhigh":[1.95,1.58]
}
# Normalized street waypoints. The first point is the district arrival position.
const POINTS = [
	[[.48,.70],[.05,.32],[.24,.38],[.43,.52],[.62,.56],[.80,.56],[.96,.43],[.34,.90],[.52,.87],[.69,.72],[.25,.32]],
	[[.43,.49],[.13,.59],[.26,.56],[.37,.49],[.58,.47],[.62,.35],[.78,.47],[.94,.42],[.42,.77],[.75,.91],[.26,.69]],
	[[.49,.62],[.24,.29],[.37,.43],[.58,.60],[.68,.65],[.89,.70],[.44,.74],[.23,.71],[.40,.91],[.65,.73]],
	[[.63,.63],[.18,.85],[.32,.79],[.49,.71],[.67,.63],[.74,.54],[.83,.51],[.93,.47],[.55,.47],[.41,.53],[.25,.65]]
]
const LINKS = [
	[[0,3],[3,2],[2,1],[2,10],[3,4],[4,5],[5,6],[0,4],[0,7],[0,8],[0,9],[9,5]],
	[[0,3],[3,2],[2,1],[0,4],[4,5],[4,6],[6,7],[2,10],[10,8],[8,9]],
	[[0,2],[2,1],[0,3],[3,4],[4,5],[0,6],[6,7],[6,8],[4,9],[6,9]],
	[[0,4],[4,3],[3,2],[2,1],[4,5],[5,6],[6,7],[5,8],[8,9],[9,10],[10,2]]
]
# kind, name, path node, character art
const PLACES = [
	[["job","alba",3,1],["cafe","Packet Café",4,-1],["home","Your apartment",10,-1],["job","inez",9,2],["travel","Streetcar stop",7,-1]],
	[["job","flora",3,1],["job","field",6,2],["travel","Park station",1,-1]],
	[["job","studio",4,2],["cafe","WiFi Coffee House",7,-1],["job","reel",2,3],["travel","Foundry stop",8,-1]],
	[["job","dev",5,3],["job","final",9,2],["travel","Ferry terminal",1,-1]]
]

static func brief(title:String, scope:String, difficulty:float, weights:Dictionary, inputs:Array, outputs:Array, temperament:float) -> Dictionary:
	return {"title":title,"scope":scope,"difficulty":difficulty,"weights":weights,"inputs":inputs,"outputs":outputs,"temperament":temperament}

static func contracts() -> Dictionary:
	return {
		"alba":{"name":"Alba Reyes","role":"Freelance client","title":"First commission","intro":"Just graduated? My café could use a hand. Build me a dashboard so I can see which pastries sell out first.","reward":25,"requires":[],"tasks":[brief("Build a café sales dashboard","Small",1.55,{"coding":6,"design":3},["text"],["text"],3.2)]},
		"inez":{"name":"Inez Park","role":"Product manager","title":"The bug backlog","intro":"My team has a demo on Friday. Can you triage the backlog and fix the checkout flow?","reward":36,"requires":["alba"],"tasks":[brief("Triage our backlog","Small",1.2,{"knowledge":5},["text"],["text"],4),brief("Patch the checkout flow","Medium",1.65,{"coding":7},["text"],["text"],5)]},
		"flora":{"name":"Flora Bell","role":"Park curator","title":"Botanical field notes","intro":"We have a season of flower photos. Identify the plants and turn them into a field guide.","reward":39,"requires":[],"tasks":[brief("Identify flowers from field photos","Medium",2.2,{"image":6,"knowledge":7},["image"],["text"],4.1)]},
		"field":{"name":"Noor Ellis","role":"Audio producer","title":"Voices of the park","intro":"Listen to the field recordings, then produce an accessible audio tour for the conservatory.","reward":52,"requires":["flora"],"tasks":[brief("Produce a narrated garden tour","Large",2.4,{"audio":7,"knowledge":4},["audio"],["audio"],5.5)]},
		"studio":{"name":"June Chen","role":"Studio director","title":"The launch campaign","intro":"We need a new key visual based on this product photograph. The studio review depends on it.","reward":53,"requires":["inez"],"tasks":[brief("Illustrate the launch poster","Large",2.5,{"image":8,"design":7},["image"],["image"],6)]},
		"reel":{"name":"Otto Grey","role":"Motion lead","title":"Motion studies","intro":"Our final studio brief is a short trailer. Review the rough cut, then render a new sequence.","reward":76,"requires":["studio"],"tasks":[brief("Review the rough cut","Medium",1.45,{"video":6,"knowledge":3},["video"],["text"],4),brief("Render the launch trailer","Large",2.55,{"video":8,"design":6},["text"],["video"],6)]},
		"dev":{"name":"Kit Morgan","role":"Rival developer","title":"The budget sprint","intro":"Same brief, same clock. I've brought Claude and a tiny inference budget. Beat my delivery time.","reward":65,"requires":["inez","flora"],"rival":"anthropic/claude-sonnet-4.6","budget":11.0,"tasks":[brief("Ship a live transit board","Large",3.2,{"coding":8,"design":7},["text"],["text"],5)]},
		"final":{"name":"Zara Holt","role":"Hackathon finalist","title":"Bay Area finals","intro":"Two pitches, one prize. I have a generous grant and a single fast model. Let's ship.","reward":120,"requires":["field","reel","dev"],"rival":"google/gemini-2.5-flash-lite","budget":55.0,"tasks":[brief("Analyze the pitch video","Large",2.15,{"video":6,"knowledge":7},["video"],["text"],6),brief("Build the working prototype","Expert",3.0,{"coding":9,"design":8},["text"],["text"],7)]}
	}
