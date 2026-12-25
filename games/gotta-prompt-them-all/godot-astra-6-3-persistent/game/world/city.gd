extends Node3D

const Story = preload("res://game/core/campaign.gd")
const Person = preload("res://game/actors/person.gd")
const Pip = preload("res://game/actors/pip.gd")
const Streets = preload("res://game/world/streets.gd")
const Plan = preload("res://game/world/plan.gd")
const Light = preload("res://game/world/atmosphere.gd")
const Sculpt = preload("res://game/world/sculpt.gd")
const Air = preload("res://game/world/air.gd")
const Council = preload("res://game/world/council.gd")
const WALK = 4.53
const RUN = 7.24
const GRID_SCALE = 2.0
const Y = Vector3.UP
# Each chapter opens on a different local landmark, then settles on Kit.
# Look-at point and camera offset in city space.
const VISIT = [
	[Vector3(-10.36,0.943,-3.775),Vector3(2.884,3.21,9.862)],
	[Vector3(-7.32,3.45,-6.23),Vector3(4.45,3.52,12.6)],
	[Vector3(4.87,0.954,-20.254),Vector3(-2.3,5.36,10.025)],
	[Vector3(15.652,2.7,-6.71),Vector3(-5.865,3.943,11.955)],
	[Vector3(-16.45,2.28,-5.71),Vector3(5.22,2.67,10.86)],
	[Vector3(-12.78,1.74,-5.33),Vector3(-4.27,2.859,8.796)],
	[Vector3(10.762,1.433,7.13),Vector3(3.477,3.86,9.58)],
	[Vector3(-14.42,7.481,-7.45),Vector3(7.784,5.015,24.58)],
	[Vector3(15.822,2.08,-6.73),Vector3(-3.61,3.087,11.19)],
	[Vector3(-12.972,6.143,-11.34),Vector3(-4.78,5.99,19.668)],
	[Vector3(-4.28,6.39,-7.791),Vector3(-8.299,3.647,19.876)],
	[Vector3(-13.823,4.891,-7.71),Vector3(7.62,4.111,15.792)],
]

signal reached(target: Dictionary)
signal footstep

var s: Dictionary
var camera: Camera3D
var lens: ShaderMaterial
var streets
var air
var council
var kit
var pip
var shoulder := 1.0
var people = []
var landmarks = []
var pickups = []
var nav = AStarGrid2D.new()
var player := Vector2.ZERO
var target_point := Vector2.ZERO
var route := PackedVector2Array()
var intent := {}
var talking := {}
var path_ring: MeshInstance3D
var anchor: Vector3
var zoom := 0.0
var bearing := 0.0
var stride := 0.0
var velocity := Vector2.ZERO
var seconds := 0.0
var reduced = false
var paused = false
var tour := false
var arrival := 0.0
var panorama := Transform3D.IDENTITY

func setup(profile: Dictionary, at: Vector2, high: bool = true, reduce_motion: bool = false):
	s = profile
	reduced = reduce_motion
	camera = Camera3D.new()
	add_child(camera)
	camera.fov = 32.7
	camera.near = 0.17
	camera.far = 170
	camera.current = true
	Light.light(self,camera,s.area,false,high)
	if high and Light.compatibility:lens = Light.compatibility_lens(camera,24.31)
	streets = Streets.new()
	add_child(streets)
	streets.build(s.area,s.area in s.switches)
	air=Air.new()
	add_child(air)
	air.setup(s.area,high)
	kit = Person.new().build("Kit")
	add_child(kit)
	Light.shadow(kit,Vector2(1.29,1.017))
	pip = Pip.new()
	add_child(pip)
	if s.area==0:
		_register("home",Plan.HOME,"Home",0,2.13)
	_register("cafe",Plan.CAFE,"Internet café",0,2.128)
	_register("tram",Plan.TRAM,"Cable car",0,3.068)
	_register("switch",Plan.SWITCH,"Junction box",0,2.469)
	_register("west",Plan.WEST,"West street",0,1.3)
	_register("east",Plan.EAST,"East street",0,1.3)
	if s.area==0:
		var perch = Plan.job_pos(0,8)-Vector2(1.04,0.0)
		preload("res://game/actors/nori.gd").new().build(self,Streets.pos(perch,streets.floor_y(perch)),0.395,kit)
		streets.block(perch,Vector2(0.563,0.666))
	for i in Story.PER_DISTRICT:
		var row = Story.CHAPTERS[s.area].jobs[i]
		var actor = Person.new().build(row[0],row[1])
		add_child(actor)
		var spot = Plan.job_pos(s.area,i)
		actor.position = Streets.pos(spot,streets.floor_y(spot))
		actor.rotation.y = cos(i*3.6)*0.384
		Light.shadow(actor,Vector2(1.33,1.078))
		people.append(actor)
		_register("job",spot,row[0],i,actor.scale.y*2.92)
		streets.block(spot,Vector2(0.606,0.606))
	council=Council.new()
	add_child(council)
	council.position=people[7].position
	council.build(s)
	people[7].position.y+=0.031
	for i in 3:
		if Story.id(s.area,i) not in s.postcards:
			_postcard(i)
	var m = Sculpt.new()
	m.loop(Vector3.ZERO,0.384,0.036,Color("fff091"),Basis(Vector3.RIGHT,PI/2),28)
	path_ring = m.put(self,"light")
	path_ring.visible = false
	_setup_paths()
	place(at)
	return self

func _postcard(index: int):
	var p = Plan.card_pos(s.area,index)
	var m = Sculpt.new()
	m.box(Vector3.ZERO,Vector3(0.602,0.395,0.069),Color("ffe590"),0.023)
	m.box(Vector3(0.193,0.083,0.042),Vector3(0.131,0.144,0.023),Color("ff6c37"))
	m.box(Vector3(0,0,-0.042),Vector3(0.478,0.296,0.022),Color("24b5b2"),0.022)
	for j in 3:
		m.box(Vector3(-0.123,0.067-j*0.069,0.046),Vector3(0.205,0.021,0.017),Color("354370"))
	m.loop(Vector3.ZERO,0.485,0.015,Color("ffd871"))
	var card = m.put(self,"light","Postcard")
	card.position = Streets.pos(p,0.82)
	pickups.append([card,index])
	_register("card",p,"Postcard",index,1.243)

func _register(kind: String, p: Vector2, label: String, slot: int, height: float):
	landmarks.append({"kind":kind,"p":p,"name":label,"slot":slot,"height":height})

func place(p: Vector2):
	player = p
	velocity = Vector2.ZERO
	kit.position = Streets.pos(p,streets.floor_y(p))
	anchor = kit.position
	shoulder = _open_shoulder()
	pip.position = kit.position + _orbit()
	_view(0.0,true)
	halt()

func halt():
	intent = {}
	route.clear()
	velocity = Vector2.ZERO
	kit.moving = 0
	if path_ring:
		path_ring.visible = false

func _valid(p: Vector2, radius: float = 0.31) -> bool:
	if absf(p.x)>Plan.LIMIT.x or absf(p.y)>Plan.LIMIT.y:
		return false
	for box in streets.obstacles:
		if box.grow(radius).has_point(p):
			return false
	return true

func _setup_paths():
	nav.region = Rect2i(-44,-31,89,63)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.update()
	for x in range(-44,45):
		for z in range(-31,32):
			if not _valid(Vector2(x,z)/GRID_SCALE,0.386):
				nav.set_point_solid(Vector2i(x,z))

func _near_grid(p: Vector2) -> Vector2i:
	var cell = Vector2i((p*GRID_SCALE).round())
	var result = cell
	var distance = INF
	for dx in range(-4,5):
		for dz in range(-4,5):
			var test = cell + Vector2i(dx,dz)
			if nav.is_in_boundsv(test) and not nav.is_point_solid(test):
				var d = p.distance_squared_to(Vector2(test)/GRID_SCALE)
				if d<distance:
					result = test
					distance = d
	return result

func walk_to(p: Vector2, target: Dictionary = {}) -> bool:
	halt()
	var start = _near_grid(player)
	var finish = _near_grid(p)
	if not nav.is_in_boundsv(finish) or nav.is_point_solid(finish):
		return false
	for cell in nav.get_id_path(start,finish):
		route.append(Vector2(cell)/GRID_SCALE)
	if route.is_empty():
		return false
	intent = target
	target_point = route[-1]
	path_ring.visible = intent.is_empty()
	path_ring.position = Streets.pos(target_point,streets.floor_y(target_point)+0.06)
	return true

func click(pixel: Vector2):
	var best = INF
	var chosen = {}
	for entry in landmarks:
		var point = Streets.pos(entry.p,1.034)
		if camera.is_position_behind(point):
			continue
		var d = camera.unproject_position(point).distance_to(pixel)
		if d < best and d<70.0:
			best = d
			chosen = entry
	if not chosen.is_empty():
		if chosen.p.distance_to(player) <= Plan.INTERACT:
			reached.emit(chosen)
		else:
			walk_to(chosen.p,chosen)
		return
	var hit = Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(pixel),camera.project_ray_normal(pixel))
	if hit != null:
		walk_to(Vector2(hit.x,hit.z))

func nearest() -> Dictionary:
	var best := Plan.INTERACT
	var focus = {}
	for entry in landmarks:
		var d = entry.p.distance_to(player)
		if d < best:
			focus = entry
			best = d
	return focus

func find(kind: String, slot: int = 0) -> Dictionary:
	for entry in landmarks:
		if entry.kind==kind and entry.slot==slot:
			return entry
	return {}

func destination() -> Dictionary:
	var target = Story.next_stop(s)
	if target < Story.REQUIRED:
		return find("job",target)
	if target == 10:
		return find("switch")
	if target == 11:
		return find("east") if s.area+1 == s.seals.size() else find("tram")
	return {}

func focus(entry: Dictionary):
	halt()
	talking = entry
	if entry.has("kind") and entry.kind=="job":
		var actor = people[entry.slot]
		actor.act("wave")
		kit.rotation.y = atan2(actor.position.x-kit.position.x,actor.position.z-kit.position.z)
		actor.rotation.y = kit.rotation.y + PI

func unfreeze():
	council.refresh(s)
	kit.head_turn = 0.0
	if not talking.is_empty():people[talking.slot].head_turn=0.0
	talking = {}
	paused = false

func begin_chapter():
	tour=true
	arrival=1.0
	_view(0.0,true)

func begin_dialogue():
	tour=false
	if reduced:arrival=0.0

func refresh():
	for item in pickups:
		if is_instance_valid(item[0]) and Story.id(s.area,item[1]) in s.postcards:
			item[0].visible = false
			landmarks.erase(find("card",item[1]))

func step(delta: float, input: Vector2, run: bool):
	if not input.is_zero_approx():
		if not route.is_empty():
			halt()
		var direction = input.limit_length().rotated(-0.078)
		velocity = velocity.move_toward(direction*(RUN if run else WALK),delta*48.0)
	elif not route.is_empty():
		var target = route[0]
		var diff = target-player
		var speed = RUN if run or player.distance_to(target_point)>3.3 else WALK
		velocity = diff.normalized()*minf(speed,diff.length()/delta)
		if diff.length() < speed*delta+0.006:
			route.remove_at(0)
	else:
		velocity = velocity.move_toward(Vector2.ZERO,delta*53.0)
	var start = player
	var diff = delta * velocity
	if _valid(player + Vector2(diff.x,0)):
		player.x += diff.x
	if _valid(player + Vector2(0,diff.y)):
		player.y += diff.y
	var moved = player.distance_to(start)
	if moved < 0.0001 and velocity.length()>0.2 and not route.is_empty():
		halt()
	if moved > 0.0002:
		var angle = atan2(velocity.x,velocity.y)
		kit.rotation.y = lerp_angle(kit.rotation.y,angle,1.0-exp(-delta*19.0))
		kit.moving = clampf(moved/delta/RUN,0.0,1.0)
		kit.position = Streets.pos(player,streets.floor_y(player))
		stride += moved
		if stride>1.186:
			footstep.emit()
			stride = 0.0
	else:
		kit.moving = 0
	if route.is_empty() and path_ring.visible:
		path_ring.visible = false
		velocity = Vector2.ZERO
	if not intent.is_empty() and player.distance_to(intent.p)<1.64:
		var hit = intent
		halt()
		reached.emit(hit)
	elif route.is_empty():
		intent = {}

func _view(delta: float, snap: bool = false):
	var target = kit.position
	var close = talking.get("kind","")=="job"
	if close:
		target = target.lerp(people[talking.slot].position,0.53)
	var z = 1.0 if close else 0.0
	if snap or reduced:
		zoom = z
		anchor = target
	else:
		zoom = lerpf(zoom,z,1.0-exp(-delta*6.7))
		anchor = anchor.lerp(target,1.0-exp(-delta*(5.0 if close else 10.6)))
	var offset = Vector3(1.21,13.3,14.75)
	var look = Vector3(0,0.921,-0.537)
	if close or zoom>0.001:
		if close:
			var dx = talking.p.x-player.x
			var dz = talking.p.y-player.y
			bearing = wrapf(atan2(-dz,dx),-PI/2,PI/2)
		offset = offset.lerp(Vector3(0,3.391,6.964).rotated(Y,bearing),zoom)
		look = look.lerp(Vector3(0,0.547,0),zoom)
	camera.position = anchor+offset
	camera.look_at(anchor+look)
	if tour:
		var at: Vector3 = VISIT[s.area][0]
		var shot: Vector3 = VISIT[s.area][1]
		var pan = sin(seconds*0.259)*0.098 if not reduced else 0.0
		camera.position = at + shot.rotated(Y,pan)
		camera.look_at(at)
		panorama=camera.transform
	elif arrival>0.0:
		arrival=move_toward(arrival,0.0,delta*0.902)
		camera.transform=camera.transform.interpolate_with(panorama,smoothstep(0.0,1.0,arrival))
	camera.fov=lerpf(32.7,41.4,smoothstep(0.0,1.0,arrival))
	var other = people[talking.slot].position if close else kit.position
	air.step(delta,target,camera.transform,not reduced)
	var origin = camera.position if arrival>0.51 else kit.position
	streets.reveal(camera.position,origin,origin if not close else other,1.0 if snap or reduced else delta)
	var blur_near = zoom<0.25 and arrival<0.05
	var focus_distance = lerpf(24.31,8.482,zoom)
	if lens:
		lens.set_shader_parameter("near_focus",12.3 if blur_near else 0.0)
		lens.set_shader_parameter("far_focus",focus_distance)
	elif camera.attributes:
		camera.attributes.dof_blur_near_enabled = blur_near
		camera.attributes.dof_blur_far_distance = focus_distance

func _open_shoulder() -> float:
	# Keep the nearby client's face clear. Only switch sides if the other is safer.
	var left = 2.0
	var right = 2.0
	for actor in people:
		var d = actor.position - kit.position
		if d.length_squared()>8.0:continue
		var relative = Vector2(d.x,d.z-0.18)
		left = minf(left,relative.distance_to(Vector2(-1.1,0)))
		right = minf(right,relative.distance_to(Vector2(1.1,0)))
	if right<1.24 and left>right+0.32:return -1.0
	if left<1.24 and right>left+0.32:return 1.0
	return -1.0 if shoulder<0 else 1.0

func _orbit() -> Vector3:
	# Fly behind and above Kit's head when crossing between shoulders.
	var arc = 1.0-shoulder*shoulder
	return Vector3(shoulder*1.1,1.537+0.51*arc,0.18-1.43*arc)

func _process(delta):
	if not visible or not kit or paused:
		return
	seconds += delta
	_view(delta)
	streets.traffic(delta,player)
	if not reduced:council.tick(delta)
	shoulder = move_toward(shoulder,_open_shoulder(),delta*4.4)
	var drift = _orbit()
	if not talking.is_empty():
		var away = (kit.position-people[talking.slot].position).normalized()
		drift = away*1.094 + Y*1.546 + camera.transform.basis.z*0.268
		var angle = atan2(-away.x,-away.z)
		kit.head_turn = angle_difference(angle,bearing)*0.265*zoom
	pip.position = pip.position.lerp(kit.position+drift,1.0-exp(-delta*10.6))
	pip.rotation.y = lerp_angle(pip.rotation.y,kit.rotation.y*0.56,1.0-exp(-delta*4.67))
	for i in people.size():
		var actor = people[i]
		var d = actor.position.distance_to(kit.position)
		if d<4.79:
			var to_kit = kit.position - actor.position
			actor.rotation.y = lerp_angle(actor.rotation.y,atan2(to_kit.x,to_kit.z),1.0-exp(-delta*4.14))
			if talking.get("slot",-1)==i:
				actor.head_turn=angle_difference(actor.rotation.y,bearing)*0.265*zoom
		else:
			actor.rotation.y = lerp_angle(actor.rotation.y,cos(i*3.6)*0.41,1.0-exp(-delta*2.612))
	for item in pickups:
		item[0].rotation = Vector3(0.0,seconds*1.766,0.222)
		item[0].position.y = 0.844+0.122*sin(seconds*3.19)
