extends SceneTree
## Traverse the actual collision grid with keyboard-speed movement and click targets.
const World = preload("res://game/world/city.gd")
const Career = preload("res://game/core/career.gd")
const Story = preload("res://game/core/campaign.gd")
const Plan = preload("res://game/world/plan.gd")
var targets = 0
var errors = 0
var visited = 0

func _initialize():
	main.call_deferred()

func main():
	for district in Story.CHAPTERS.size():
		var profile = Career.new()
		profile.s.area = district
		var world = World.new()
		root.add_child(world)
		world.setup(profile.s,Plan.SPAWN,false,true)
		check_spacing(world)
		if district==0:check_crossing(world.streets)
		if district==2:check_pier(world)
		world.reached.connect(_on_reached)
		for point in world.landmarks:
			var before = targets
			var ok = world.walk_to(point.p, point)
			for frame in 1800:
				if not ok or targets!=before or world.intent.is_empty():
					break
				world.step(1.0/60,Vector2.ZERO,true)
			if targets==before:
				print("Unreachable ", district, " ", point, " from ", world.player)
				errors += 1
		world.free()
		visited += 1
	print("Navigation: %d targets reached across %d districts, %d errors" % [targets,visited,errors])
	quit(1 if errors else 0)

func _on_reached(_target: Dictionary):
	targets += 1

func check_crossing(streets):
	var heard=[]
	streets.street_sound.connect(func(id):heard.append(id))
	# A crossing car rings once, waits for Kit, then proceeds.
	streets.car_time=7.25+26.0/6.6
	for frame in 100:streets.traffic(1.0/60,Vector2.ZERO)
	var waiting=streets.trolley.position.x
	if heard!=["tram"] or waiting>=-3.42 or waiting<=-4.56:
		printerr("Cable car failed to ring once and yield")
		errors+=1
	for frame in 60:streets.traffic(1.0/60,Vector2(0,5))
	if streets.trolley.position.x<=0 or heard!=["tram"]:
		printerr("Cable car failed to move on")
		errors+=1

func check_pier(world):
	var heard=[]
	world.streets.street_sound.connect(func(id):heard.append(id))
	world.streets.traffic(0.05,Vector2(0,-14.4))
	world.streets.traffic(0.05,Vector2(0,-14.4))
	if heard!=["wings"] or world.streets.gulls[0].flight<=0:
		printerr("Expected one cue when the flock takes off")
		errors+=1
	var subject=world.people[3].position
	for side in [-1,1]:
		world.place(Vector2(subject.x+side*1.22,subject.z))
		if signf(world.pip.position.x-world.kit.position.x)!=side:
			printerr("Companion hides the client on the pier")
			errors+=1
	world.place(Plan.SPAWN)

func check_spacing(world):
	# A reachable person may still have their shoulder in a lamppost.
	var spots=world.landmarks.filter(func(e):return e.kind in ["job","card"])
	var scenery_count=world.streets.obstacles.size()-world.people.size()
	for entry in spots:
		for j in scenery_count:
			if world.streets.obstacles[j].grow(0.66).has_point(entry.p):
				printerr("Scene overlap ",world.s.area," ",entry)
				errors+=1
		for other in world.landmarks:
			if other!=entry and entry.p.distance_to(other.p)<3.1:
				printerr("Overlapping markers ",world.s.area," ",entry.name," and ",other.name)
				errors+=1

