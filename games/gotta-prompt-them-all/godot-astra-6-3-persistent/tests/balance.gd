extends SceneTree
## A reproducible balance probe, separate from pass/fail regression tests.
## Play every job under the same API and ability rules as a person at the controls.
const C = preload("res://game/core/catalog.gd")
const Story = preload("res://game/core/campaign.gd")
const Battle = preload("res://game/core/battle.gd")
const Career = preload("res://game/core/career.gd")

const Strategy = preload("res://tests/strategy.gd")
const ROSTERS = [
	["oss","llama","mini","flashimg"],
	["oss","llama","mini","flashimg","vox","coder"],
	["oss","coder","flashimg","flash","voice","seek"],
	["haiku","seek","banana","flash","voice","coder"],
	["gmini","haiku","banana","flash","voice","omni"],
	["ossxl","qvl","banana","flash","audio","omni"],
	["sonnet","qvl","banana","flash3","audio","omni"],
	["sonnet","seekpro","image2","flash3","audio","omni"],
	["sonnet","seekpro","image2","gpro","audio","omni2"],
	["gpt","seekpro","image2","gpro","audio","omni2"],
	["opus","gpt","image2","gpro","audio","omni2"],
	["opus","gpt","image2","gpro","audio","omni2"],
]

func _init():
	var count = 30
	var args = OS.get_cmdline_user_args()
	if args.size():count=int(args[0])
	var total = 0
	var story_turns = 0.0
	var fails = 0
	var best = true
	for area in Story.CHAPTERS.size():
		var district = Story.CHAPTERS[area]
		var turns = 0
		var bills = 0
		var payout = 0
		var wins = 0
		var results = PackedStringArray()
		var campaign_turns = 0
		for i in 10:
			var job = Story.contract(area,i)
			var clear = 0
			var crew = ROSTERS[area].duplicate()
			if "h" in job.tasks.map(func(t):return t.kind):
				crew[1]="lyria"
			if area==0:
				if i<3:crew=["llama","oss"]
				elif i<5:crew=["llama","oss","mini"]
			var missing = C.missing(job,crew)
			if not missing.is_empty():
				print("Missing model in sample roster ",missing," for ",job.title)
				best=false
				continue
			for j in count:
				var state = Career.new().s
				state.party = crew
				if "skilled" in args:
					for key in C.SKILLS:
						if key!="none" and C.SKILLS[key].district<area:
							state.skills.append(key)
				state.cash = 999900
				for id in state.party:state.practice[id]=mini(45,area*4)
				state.perks.cache = mini(5,area/2)
				state.perks.focus = mini(5,area/3)
				state.perks.tempo = mini(5,area/2)
				var tier = 0 if area<2 else (1 if area<5 else (2 if area<9 else 3))
				state.plans = {"openai":tier,"google":tier}
				var b = Battle.new(job,state,i*17777+j)
				while b.status=="active":
					var opt = Strategy.pick(b)
					if opt.is_empty():
						b.withdraw()
						break
					b.play(opt.id,opt.effort,opt.skill)
				turns += b.turn
				bills += b.player.spent
				if i<8:campaign_turns+=b.turn
				if b.status=="won":
					clear+=1
					wins+=1
					payout+=job.pay
					if b.bonus_earned():payout+=roundi(job.pay*0.22)
				else:fails+=1
				total+=1
			results.append("%d"%(roundi(100.0*clear/count)))
		story_turns += float(campaign_turns)/count
		print("%s   wins %d%% [%s], %.0f turns, net $%.0f" % [district.name,10*wins/count," ".join(results),float(turns)/count,float(payout-bills)/(count*100)])
	print("Simulated %d encounters. Losses %d (%.1f%%). Main route %.0f turns before retries." % [total,fails,100.0*fails/maxi(1,total),story_turns])
	quit(0 if best else 1)
