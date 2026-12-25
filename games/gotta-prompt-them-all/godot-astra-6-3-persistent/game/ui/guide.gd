extends "res://game/ui/ink.gd"
## The field guide and exchange. Owned models are distinct from the six active slots.
const TABS = {
	"career":["Kit","star"],"party":["Party","team"],"models":["Models","bag"],
	"skills":["Skills","bolt"],"plans":["Plans","ticket"],"map":["Map","map"],"journal":["Journal","book"]
}
const PER_PAGE = 6
const NOTES = preload("res://game/data/field_notes.gd").NOTES
var section := "career"
var page := 0
var index := 0
var tier := 1
var status := ""
var timer := 0.0
var current = []
var saved_map = []
var swapping := ""
var chip := ""
var acquired := false

func open(tab: String):
	section = tab
	chip = ""
	swapping = ""
	status = ""
	timer = 0
	page = 0
	index = 0
	tier = 1
	current = _items()
	if section=="models":
		for i in current.size():
			if current[i] not in g.career.s.owned:
				index = i
				break
	if section in ["party","models"] and g.guide_origin=="offer":
		for need in C.missing(g.job,g.career.s.party):
			var choice = C.recommended_model(need,g.career.s.owned,g.career.district())
			if choice in current:
				index=current.find(choice)
				break
	if section=="journal":
		var state=g.career.s
		var next=Story.next_stop(state)
		index=mini(7,next)
		if next>10:
			for i in [8,9]:
				if Story.id(state.area,i) not in state.done:
					index=i
					break
	if section=="skills" and g.guide_origin=="offer" and not g.job.rival.is_empty():
		index=current.find("agents")
	if section=="map":
		index = g.career.s.area
	if section=="plans":
		tier = mini(3,g.career.s.plans.get(current[0],0)+1)
	page = index/PER_PAGE
	g.show_mode("guide","item/"+str(index) if current.size() else "tab/"+tab)

func _items() -> Array:
	match section:
		"party":return g.career.s.owned.duplicate()
		"models":return C.MODELS.keys()
		"skills":return ["spec","docs","search","design","agents"]
		"plans":return C.PROVIDERS.keys()
		"journal":return range(13)
	return []

func next_tab(by: int):
	if swapping!="" or chip!="":return
	var tabs = TABS.keys()
	open(tabs[posmod(tabs.find(section)+by,tabs.size())])

func scroll(by: int):
	if current.is_empty() or swapping!="" or chip!="":return
	var p = clampi(page+by,0,(current.size()-1)/PER_PAGE)
	if p==page:return
	page = p
	index = page*PER_PAGE
	selection = "item/"+str(index)
	hover = ""
	if section=="plans":
		tier = mini(3,g.career.s.plans.get(current[index],0)+1)

func navigate(direction: Vector2):
	if chip!="":
		super(direction)
		return
	# Up and down browse a continuous collection, including page boundaries.
	if swapping=="" and selection.begins_with("item/") and direction.y!=0:
		var line=int(selection.get_slice("/",1))+int(direction.y)
		if line>=0 and line<current.size():
			page=line/PER_PAGE
			hover=""
			choose("item/"+str(line))
			return
	super(direction)
	if selection.begins_with("item/"):choose(selection)

func back():
	if chip!="":
		chip=""
		g.turntable.display(-1,false)
		_reset_list()
		return
	if swapping!="":
		swapping=""
		_reset_list()
		return
	g.show_mode(g.guide_origin)

func _reset_list():
	selection="item/"+str(index)
	hover=""
	actions.clear()
	g.input_delay=0.068
	queue_redraw()

func choose(id: String):
	var parts = id.split("/")
	var key = parts[1] if parts.size()>1 else ""
	var career = g.career
	var state = career.s
	if chip!="":
		var model=chip
		if id=="slot" and model not in state.party:
			back()
			if state.party.size()>=C.PARTY_SIZE:
				choose("swap/"+model)
			elif career.equip(model):
				_feedback("Equipped "+C.MODELS[model].name)
		elif id=="back":back()
		return
	match parts[0]:
		"back":back()
		"chip":
			if key in state.owned:inspect_model(key)
		"replace":
			if career.swap_model(key,swapping):
				_feedback("Equipped "+C.MODELS[swapping].name+" in place of "+C.MODELS[key].name)
				back()
		"swap":
			if key in state.owned and key not in state.party:
				swapping=key
				_reset_list()
				selection=""
		"tab":open(key)
		"prev":scroll(-1)
		"more":scroll(1)
		"item":
			index=int(key)
			selection = "item/"+key
			if section=="plans":
				tier = mini(3,state.plans.get(current[index],0)+1)
		"add":
			if career.train(key):_feedback(Career.PERKS[key][0]+" improved")
		"tier":
			tier=int(key)
			selection=id
		"equip":
			if career.equip(key):
				_feedback(("Equipped " if key in state.party else "Benched ")+C.MODELS[key].name)
			elif state.party.size()==1:
				_feedback("Keep one model in the party.")
			else:_feedback("Six slots filled. Choose a model to replace.")
		"buy":
			if career.buy_model(key):
				inspect_model(key,true)
				return
			elif career.buy_skill(key):
				_feedback("Learned "+C.SKILLS[key].name)
			elif career.buy_plan(key,tier):
				_feedback("Started "+C.PLANS[tier].name+"   /   "+C.PROVIDERS[key][0])
			_reset_list()
		"go":
			var entry = g.city.find("job",index)
			if not entry.is_empty():g.track(entry)
		"relay":
			g.track(g.city.find("switch"))
		"place":
			var mark = g.city.landmarks[int(key)]
			g.track(mark)
		"ride":
			var district = int(key)
			if g.courier:
				_feedback("Deliver the parcel first.")
				return
			if district <= career.district():
				g.travel(district)
		"manual":
			g.menu_origin = "guide"
			g.show_mode("help")
		"album":
			if not state.seals.is_empty():
				g.album_index=mini(state.area,state.seals.size()-1)
				g.show_mode("album","seal/"+str(g.album_index))

func _feedback(message: String):
	status = message
	timer = time+2.6
	g.audio.fx("save")

func _paint():
	box(SCREEN,VEIL)
	if chip!="":
		_chip()
		return
	if swapping!="":
		_swap()
		return
	panel(rect(37,28,1526,844))
	_header()
	match section:
		"career":_career()
		"map":_map()
		_:
			_list()
			match section:
				"models","party":_model()
				"plans":_plans()
				"skills":_skills()
				"journal":_journal()
	rule(Vector2(76,789),Vector2(1522,789))
	var controls = "LB / RB   Change tab      •      B   Back" if g.gamepad else "Q / Tab   Change tab      •      Esc   Back"
	label(controls,rect(83,807,502,42),20,FOG,BOLD)
	if timer>time:
		label(status,rect(591,806,706,42),22,AQUA,HEAVY,RIGHT)
	button("back","Back",rect(1356,804,165,50),false,true,"left")

func _header():
	var left = 74
	for tab in TABS:
		var w = 133 if tab in ["career","map"] else (179 if tab in ["journal","models"] else 149)
		var r = rect(left,64,w,56)
		button("tab/"+tab,TABS[tab][0],r,false,true,TABS[tab][1],section==tab)
		left+=w+8
	icon("wallet",Vector2(1298,92),31,GOLD)
	label(C.money(g.career.s.cash),rect(1320,60,197,60),29,AQUA,HEAVY,RIGHT)
	rule(Vector2(76,151),Vector2(1522,151))

func _career():
	var c = g.career
	var state = c.s
	var level = c.rank()
	var chapter = Story.CHAPTERS[state.area]
	draw_texture_rect(BOT,rect(87,189,78,78),false)
	label("Kit Vale",rect(185,177,463,57),37,PAPER,HEAVY)
	label("LV %02d     /     %s" % [level+1,Career.RANKS[level]],rect(188,235,449,34),23,GOLD,BOLD)
	var xp = state.rep - Career.REPUTATION[level]
	var next = 1 if level==15 else Career.REPUTATION[level+1]-Career.REPUTATION[level]
	meter(rect(89,297,544,14),float(xp)/next if level<15 else 1.0)
	label("Reputation   %d" % state.rep,rect(88,321,247,44),23,PAPER)
	label("Max level" if level==15 else "%d to next level" % (next-xp),rect(382,321,250,44),21,FOG,BOLD,RIGHT)
	var rows = [["Council seals",str(state.seals.size())+" / 12"],["Client files",str(state.done.size())+" / 120"],["Models",str(state.owned.size())+" / "+str(C.MODELS.size())],["Postcards",str(state.postcards.size())+" / 36"],["Shop discount","%.1f%%" % (2.5*c.community())],["Time in San Faro",c.playtime()]]
	for i in rows.size():
		var y = 381+47*i
		label(rows[i][0],rect(89,y,299,44),22,FOG,BOLD)
		label(rows[i][1],rect(398,y,238,44),24,PAPER,HEAVY,RIGHT)
	button("manual","Field manual",rect(87,695,259,62),false,true,"book")
	button("album","Seal album",rect(360,695,273,62),false,not state.seals.is_empty(),"star")
	rule(Vector2(688,185),Vector2(688,750))
	label("Specializations",rect(742,177,565,59),34,PAPER,HEAVY)
	tag("%d POINTS" % state.stars,rect(1334,188,177,39),GOLD)
	prose("Earn points as your reputation grows. Each upgrade benefits every model in your party.",rect(744,244,746,75),23,FOG)
	var perks=Career.PERKS.keys()
	for i in perks.size():
		var key=perks[i]
		var item = Career.PERKS[key]
		var y = 330+i*108
		label(item[0],rect(742,y,376,39),26,PAPER,HEAVY)
		for j in 5:
			box(rect(1083+j*36,y+14,29,12),AQUA if j<state.perks[key] else DARK,4)
		button("add/"+key,"+ 1 point",rect(1330,y+4,179,46),false,state.stars>0 and state.perks[key]<5)
		label(item[1],rect(742,y+51,748,34),21,FOG,BODY)
	box(rect(740,664,775,92),MID,15)
	icon("flag",Vector2(779,710),33,GOLD)
	label(chapter.name+"   /   "+chapter.hub,rect(822,669,659,37),20,AQUA,HEAVY)
	label(g.objective(),rect(821,706,660,42),24,PAPER,HEAVY)

func _list():
	var title = {"models":"Model exchange","party":"Collection","plans":"Subscriptions","skills":"Reusable skills","journal":Story.CHAPTERS[g.career.s.area].name}[section]
	label(title,rect(84,171,498,53),32,PAPER,HEAVY)
	var total = ceili(float(current.size())/PER_PAGE)
	if total>1:
		button("prev","‹",rect(567,177,46,42),false,page>0)
		label("%d / %d" % [page+1,total],rect(620,177,84,41),21,FOG,BOLD,CENTER)
		button("more","›",rect(710,177,46,42),false,page+1<total)
	var state = g.career.s
	for j in range(page*PER_PAGE,mini(page*PER_PAGE+PER_PAGE,current.size())):
		var id = current[j]
		var r = rect(81,243+(j%PER_PAGE)*87,682,77)
		var hot = target("item/"+str(j),r)
		var on = j==index
		box(r,MID if not hot else DARK,15,AQUA if on else fade(PAPER,0.108),3 if on else 1)
		var name_text = ""
		var subtitle = ""
		var symbol = ""
		var right = ""
		var is_locked = false
		var accent = FOG
		match section:
			"party","models":
				var model = C.MODELS[id]
				brand(model.provider,r.position+Vector2(43,38),49)
				name_text = model.name
				subtitle = C.PROVIDERS[model.provider][0]+"   ·   "+C.money(model.rate)+" / 1k"
				is_locked = model.district>g.career.district()
				if id in state.owned:
					right = "IN PARTY" if id in state.party else "OWNED"
					accent = AQUA
				else:
					right = C.money(g.career.model_price(id))
					accent = GOLD
			"plans":
				brand(id,r.position+Vector2(43,38),49)
				name_text = C.PROVIDERS[id][0]
				subtitle = "Shared by "+str(C.MODELS.keys().filter(func(k):return C.MODELS[k].provider==id).size())+" models"
				right = C.PLANS[state.plans.get(id,0)].name
				accent = AQUA
			"skills":
				var tool = C.SKILLS[id]
				symbol="bolt"
				name_text = tool.name
				subtitle = "Tokens ×%.2f" % tool.cost
				is_locked = tool.district>g.career.district()
				right = "LEARNED" if id in state.skills else C.money(tool.price)
				accent = AQUA if id in state.skills else GOLD
			"journal":
				if j>=10:
					var found = Story.id(state.area,j-10) in state.postcards
					name_text = "Postcard %d" % (j-9)
					symbol = "ticket"
					subtitle = "Found" if found else "Explore to collect"
					accent = AQUA if found else FOG
				else:
					var job = Story.contract(state.area,j)
					name_text = job.title
					subtitle = job.name + "   /   "+job.role
					symbol = "star" if j==7 else "speech"
					accent = GOLD if j<8 else SKY
					if job.id in state.done:
						right = "DONE"
						accent = AQUA
					else:is_locked = Story.gate(state,state.area,j)!=""
		if symbol!="":
			icon(symbol,r.position+Vector2(42,38),31,accent)
		label(name_text,r.grow_individual(-85,-4,-175,-35),24,PAPER,HEAVY)
		label(subtitle,r.grow_individual(-85,-39,-132,-6),19,FOG,BOLD)
		if is_locked:
			icon("lock",r.position+Vector2(631,38),24,SOFT)
		else:label(right,r.grow_individual(-502,-4,-25,-4),20,accent,HEAVY,RIGHT)
	rule(Vector2(787,185),Vector2(787,758))

func _shop_action(id: String, price: int, required: int, action: String = "Buy"):
	var locked = required>g.career.district()
	var enough = price<g.career.s.cash
	var text = action+"   /   "+C.money(price)
	if locked:
		text = "Earn %d council seal%s" % [required,"s" if required!=1 else ""]
	elif not enough:
		text = "Need "+C.money(price-g.career.s.cash+1)+" more to keep $0.01"
	button("buy/"+id,text,rect(835,700,669,61),true,not locked and enough,"lock" if locked else "bag")


func _model():
	var id = current[index]
	var model = C.MODELS[id]
	var state = g.career.s
	brand(model.provider,Vector2(880,232),79)
	label(model.name,rect(947,180,557,57),33,PAPER,HEAVY)
	label("%s   •   %d tok/s   •   %s per 1k" % [C.PROVIDERS[model.provider][0],model.speed,C.money(model.rate)],rect(948,233,568,40),21,AQUA,BOLD)
	for i in 8:
		var x = 833+(i%2)*350
		var y = 293+(i/2)*62
		var rating = model.stats[i]
		label(C.STATS[i],rect(x,y,219,36),21,FOG,BOLD)
		label("%.1f"%rating if rating>0 else "—",rect(x+225,y,81,36),23,PAPER,HEAVY,RIGHT)
		meter(rect(x,y+41,308,8),rating/10.0,GOLD if i==7 else AQUA)
	var levels = PackedStringArray()
	for effort in model.efforts:levels.append(C.EFFORTS[effort][0])
	var rows = [["Input",C.capabilities(id,true)],["Output",C.capabilities(id,false)],["Effort"," · ".join(levels)]]
	for j in 3:
		label(rows[j][0],rect(834,552+37*j,89,31),19,SOFT,HEAVY)
		label(rows[j][1],rect(937,552+37*j,569,31),21,PAPER,BOLD)
	if id not in state.owned:
		_shop_action(id,g.career.model_price(id),model.district)
		label("One-time license   •   API calls billed separately",rect(832,662,677,29),18,FOG)
	else:
		var practice = mini(5,state.practice.get(id,0)/10)
		label("Party %d / 6   •   Model mastery %d / 5   •   +%.1f%% work" % [state.party.size(),practice,practice*2.5],rect(832,662,675,29),19,AQUA)
		var can_add = state.party.size()<C.PARTY_SIZE
		var on = id in state.party
		var text = "Bench this model" if on else ("Equip model" if can_add else "Swap into party")
		if on and state.party.size()==1:text="Keep at least one model equipped"
		var action="swap/" if not on and not can_add else "equip/"
		button(action+id,text,rect(835,700,445,61),true,not on or state.party.size()>1,"team")
		button("chip/"+id,"Inspect",rect(1296,700,208,61),false,true,"spark")

func _skills():
	var id = current[index]
	var skill = C.SKILLS[id]
	var owned = id in g.career.s.skills
	icon("bolt",Vector2(873,232),58,GOLD)
	label(skill.name,rect(935,190,567,71),34,PAPER,HEAVY)
	prose(skill.info,rect(836,286,661,100),28,AQUA,BOLD)
	var details = ""
	if id == "spec":
		details = "Base consistency ×%.2f. Useful on tight deadlines." % skill.consistency
	elif id == "agents":
		details = "Base speed ×%.2f. Retain %d–%d%% consistency." % [skill.speed,
			roundi(skill.retention[0]*100), roundi(skill.retention[1]*100)]
	else:
		details = "Base %s ×%.2f. Check the task type for a match." % [C.STATS[skill.stat].to_lower(),skill.power]
	box(rect(832,393,679,254),MID,19)
	label("Token spend ×%.2f" % skill.cost,rect(862,406,609,61),27,GOLD,HEAVY)
	prose(details+" Better tool calling strengthens the benefit. Use one skill per turn, as often as you like.",rect(862,474,618,148),23,PAPER)
	if owned:
		button("","Unlocked   /   Unlimited uses",rect(834,700,673,61),false,false,"check")
	else:_shop_action(id,skill.price,skill.district,"Learn")

func _plans():
	var provider = current[index]
	var state = g.career.s
	var owned = state.plans.get(provider,0)
	brand(provider,Vector2(877,226),74)
	label(C.PROVIDERS[provider][0],rect(935,189,568,60),32,PAPER,HEAVY)
	prose("A shared token pool for all models from this provider. Refills each encounter. Pay once, with full upgrade credit. Extra tokens cost the API rate.",rect(835,285,672,133),24,FOG)
	for i in range(1,4):
		var plan = C.PLANS[i]
		var r = rect(835,437+(i-1)*72,669,61)
		var hot = target("tier/"+str(i),r)
		box(r,DARK if hot else MID,13,AQUA if tier==i else MID,2)
		label(plan.name,r.grow_individual(-19,0,-456,0),23,PAPER,HEAVY)
		label("%d tokens" % plan.tokens,r.grow_individual(-233,0,-191,0),22,AQUA,BOLD)
		var cost = C.money(g.career.plan_price(provider,i)) if i>owned else ("Current" if i==owned else "Included")
		label(cost,r.grow_individual(-482,0,-21,0),21,GOLD,HEAVY,RIGHT)
	if tier<=owned:
		button("","Already subscribed",rect(835,700,669,61),false,false,"check")
	else:_shop_action(provider,g.career.plan_price(provider,tier),C.PLANS[tier].district,"Subscribe")

func _journal():
	var state = g.career.s
	var chapter = Story.CHAPTERS[state.area]
	if index>=10:
		var found = Story.id(state.area,index-10) in state.postcards
		label("Postcard %d" % (index-9),rect(836,187,654,69),34,PAPER,HEAVY)
		box(rect(836,291,662,300),PAPER,14)
		prose(chapter.notes[index-10] if found else "Look for floating envelopes along the edges of the district.",rect(876,334,581,219),30,INK,BOLD)
		return
	var task = Story.contract(state.area,index)
	label(task.title,rect(837,181,667,62),34,PAPER,HEAVY)
	label(task.name+"   /   "+task.role,rect(838,245,657,44),24,AQUA,BOLD)
	var gate=Story.gate(state,state.area,index)
	if gate!="":
		var junction=index==7 and Story.next_stop(state)==10
		prose(gate,rect(838,315,654,159),28,GOLD,BOLD)
		if junction:
			prose("Rotate each piece until every wire is connected to the gold terminal. Ask Pip for a hint to set one tile.",rect(838,483,657,138),24,PAPER,BODY)
			button("relay","Walk to the junction",rect(835,700,669,61),true,true,"wired")
		else:
			prose("This brief will appear after you finish the earlier jobs. You can still talk to "+task.name+" on the street.",rect(838,483,657,138),24,FOG,BODY)
			button("go","Walk to "+task.name,rect(835,700,669,61),true,true,"marker")
		return
	var done = task.id in state.done
	var line=task.reply if done else task.speech
	prose(line.replace("|"," "),rect(838,304,654,177),24,PAPER,BODY)
	var hint = g.career.blocked(task)
	if done:
		hint = "Delivered in %d turns. You can replay for a reduced fee." % state.done[task.id]
	elif hint=="":
		hint = "%d tasks   /   %d turns   /   %s reward" % [task.tasks.size(),task.limit,C.money(task.pay)]
	prose(hint,rect(838,504,657,113),24,GOLD,BOLD)
	button("go","Walk to "+task.name,rect(835,700,669,61),true,true,"marker")

func _map():
	var state=g.career.s
	var open_area=g.career.district()
	label(Story.CHAPTERS[state.area].name,rect(81,170,498,63),32,PAPER,HEAVY)
	label("Select a stop to walk there",rect(525,180,390,42),20,FOG,BOLD,RIGHT)
	var canvas = rect(80,239,857,522)
	box(canvas,Color("66c5ce"),16)
	var frame = rect(116,250,787,498)
	var map_y = 501.0
	# The street plan is generated from the same collision rectangles as the city.
	var scale_map = Vector2(16.73,14.68)
	var origin = Vector2(509,map_y)
	box(frame,Color("ebdcb9"),13)
	var roads = [rect(99,map_y-33,821,66),rect(476+g.city.streets.north_road*scale_map.x,249,66,258),rect(476+g.city.streets.south_road*scale_map.x,map_y,66,252)]
	for road in roads:box(road,Color("9fa8ae"),4)
	rule(Vector2(113,map_y-9),Vector2(901,map_y-9),SOFT,2)
	rule(Vector2(113,map_y+9),Vector2(901,map_y+9),SOFT,2)
	for obstacle in g.city.streets.obstacles:
		if obstacle.size.x<1.8:continue
		var shape = Rect2(origin+obstacle.position*scale_map,obstacle.size*scale_map)
		if shape.size.y<5:continue
		box(shape,Color("c47e5f") if obstacle.position.y<-4.5 else Color("7aa86c"),6)
	var goal = g.destination()
	for i in g.city.landmarks.size():
		var entry = g.city.landmarks[i]
		if entry.kind=="card":continue
		var p = origin+entry.p*scale_map
		var name_text = entry.name
		var r = Rect2(p-Vector2(24,24),Vector2(48,48))
		var hot = target("place/"+str(i),r)
		var glyph = {"tram":"ticket","switch":"wired","home":"home","cafe":"cafe","west":"left","east":"right","job":"speech"}[entry.kind]
		var color = AQUA if entry.kind in ["cafe","home"] else PAPER
		if entry.kind=="job":
			if Story.id(state.area,entry.slot) in state.done:glyph="check"
			elif Story.gate(state,state.area,entry.slot)!="":glyph="lock"
			elif entry.slot>=8:color=SKY
		if entry==goal:
			color=GOLD
			glyph="star"
		draw_circle(p,23 if hot else 19,INK,true,-1,true)
		icon(glyph,p,27 if hot else 23,color)
		if hot:saved_map=[p,name_text]
	var you = origin+g.city.player*scale_map
	draw_circle(you,11.5,CORAL,true,-1,true)
	draw_circle(you,10,PAPER,false,3,true)
	if not saved_map.is_empty():
		var w = maxf(117,width_of(saved_map[1],20)+21)
		var at_x = clampf(saved_map[0].x-w*0.5,88,920-w)
		tag(saved_map[1],rect(at_x,saved_map[0].y-55,w,32),INK,PAPER,19)
		saved_map.clear()
	label("Cable car",rect(974,169,538,62),32,PAPER,HEAVY)
	for i in Story.CHAPTERS.size():
		var r = rect(972+(i/6)*275,245+(i%6)*76,260,63)
		var hot = target("ride/"+str(i),r,i<=open_area)
		var locked = i>open_area
		var current_place = i==state.area
		box(r,GOLD if hot else MID,12,AQUA if current_place else MID,2)
		if locked:icon("lock",r.position+Vector2(26,31),21,SOFT)
		else:label("%02d"%(i+1),r.grow_individual(-12,0,-215,0),19,INK if hot else AQUA,CODE,CENTER)
		label(Story.CHAPTERS[i].name,r.grow_individual(-53,0,-11,0),21,SOFT if locked else (INK if hot else PAPER),HEAVY)
	prose("Earn seals to open new routes. Travel is free. Save at the mint stops.",rect(977,708,529,68),20,FOG)


func _swap():
	var party = g.career.s.party
	var offer = g.guide_origin=="offer"
	panel(rect(203,113,1194,671))
	brand(C.MODELS[swapping].provider,Vector2(307,206),78)
	label("Equip "+C.MODELS[swapping].name,rect(380,152,902,63),34,PAPER,HEAVY)
	label("Choose a slot. The replaced model stays in your collection.",rect(381,213,922,45),23,FOG,BOLD)
	for i in party.size():
		var id = party[i]
		var model = C.MODELS[id]
		var bounds = rect(259+(i%2)*552,300+(i/2)*121,531,106)
		var hot = target("replace/"+id,bounds)
		box(bounds,GOLD if hot else MID,16)
		var p = bounds.position
		brand(model.provider,p+Vector2(49,53),57)
		label("%d   /   %s" % [i+1,model.name],rect(p.x+97,p.y+11,412,46),26,INK if hot else WHITE,HEAVY)
		var hint = C.PROVIDERS[model.provider][0]+"   ·   "+C.money(model.rate)+" per 1k"
		var tint = FOG
		if offer:
			var preview = party.duplicate()
			preview[i]=swapping
			var gaps = C.missing(g.job,preview)
			hint = "Covers every task" if gaps.is_empty() else "Still missing "+C.need(gaps[0]).to_lower()
			tint = AQUA if gaps.is_empty() else RED
		label(hint,rect(p.x+98,p.y+57,406,34),21,DARK if hot else tint,BOLD)
	button("back","Cancel",rect(1056,689,286,56),false,true,"left")

func inspect_model(id: String, fresh: bool=false):
	chip=id
	acquired=fresh
	timer=0
	_reset_list()
	selection="slot" if id not in g.career.s.party else "back"
	g.turntable.show_model(id,g.options.motion)
	if fresh:g.audio.fx("win")

func _chip():
	var state=g.career.s
	var data=C.MODELS[chip]
	var count=state.owned.size()
	var total=C.MODELS.size()
	var equipped=chip in state.party
	var number=C.MODELS.keys().find(chip)+1
	var center=Vector2(410,401)
	panel(rect(121,109,1358,682),false,34)
	draw_circle(center,219,MID,true,-1,true)
	for i in 2:
		draw_arc(center,234+i*12,0,TAU,104,fade(AQUA,0.23),2,true)
	for j in 12:
		var flash=sin(time*3.71+j*2.536) if g.options.motion else 0.0
		var p=center+Vector2.RIGHT.rotated(j*TAU/12+0.793)*(219+14*flash)
		icon("spark",p,18+6*flash,GOLD if j%3 else AQUA)
	draw_texture_rect(g.turntable.get_texture(),rect(181,172,458,458),false)
	label("COLLECTION   /   %02d OF %02d"%[count,total],rect(175,663,470,46),22,GOLD,CODE,CENTER)
	for i in total:
		var collected=C.MODELS.keys()[i] in state.owned
		box(rect(215+i*14,719,11,14),GOLD if i+1==number else (AQUA if collected else DARK),4)
	rule(Vector2(694,165),Vector2(694,733))
	var heading="MODEL ACQUIRED" if acquired else "MODEL %02d"%number
	if acquired and count==total:heading="ALL MODELS FOUND"
	tag(heading,rect(747,164,232,41),GOLD)
	label("In party" if equipped else "In collection",rect(991,159,426,50),23,AQUA,HEAVY,RIGHT)
	label(data.name,rect(744,224,676,76),47,PAPER,HEAD)
	var subtitle="%s   /   %d tok/s   /   %s per 1k"%[C.PROVIDERS[data.provider][0],data.speed,C.money(data.rate)]
	label(subtitle,rect(749,299,667,49),24,FOG,BOLD)
	for i in 2:
		var y=365+i*43
		label("Input" if i==0 else "Output",rect(749,y,122,39),22,FOG,BOLD)
		label(C.capabilities(chip,i==0),rect(876,y,544,39),24,AQUA,HEAVY)
	box(rect(747,474,673,162),MID,18)
	draw_texture_rect(BOT,rect(762,495,74,74),false)
	prose(NOTES[chip],rect(857,488,544,133),23,PAPER,BOLD)
	if equipped:
		button("back","Continue" if acquired else "Back",rect(747,671,673,65),true,true,"right")
	else:
		var full=state.party.size()>=C.PARTY_SIZE
		button("slot","Choose a slot" if full else "Equip model",rect(747,671,349,65),true,true,"team")
		button("back","Keep in collection" if acquired else "Back",rect(1115,671,305,65))
