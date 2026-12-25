extends "res://scripts/three/view.gd"
const C = preload("res://scripts/content.gd")
const District = preload("res://scenes/District.tscn")
const Character = preload("res://scripts/three/character.gd")
const Hud = preload("res://scripts/interface.gd")
const MAP_SCALE = Vector2(42,30)
const MAP_CENTER = Vector2(.5,.6)
const GRID_STEP = .50
const BOUNDS = Rect2(-20,-10.5,40,23)
const WALK_SPEED = 5.2
signal arrived(place: Array)
signal proximity(place: Array)
var game
var active = true
var district
var player: CharacterBody3D
var hero
var people: Array = []
var points = PackedVector3Array()
var graph = AStarGrid2D.new()
var route = PackedVector2Array()
var destination: Array = []
var nearest: Array = []
var yaw = -.32
var pitch = .29
var distance = 14.5
var camera_center: Vector3
var orbiting = false
var symbols = {}

func start(g):
	game = g
	create_view(Vector2i(size))
	camera.fov = 50
	district = District.instantiate()
	viewport_3d.add_child(district)
	district.build(g.district)
	for xy in C.POINTS[g.district]:
		points.append(to_world(Vector2(xy[0],xy[1])))
	build_grid()
	player = CharacterBody3D.new()
	player.name = "Graduate"
	viewport_3d.add_child(player)
	var capsule = CapsuleShape3D.new()
	capsule.radius = .34
	capsule.height = 2.15
	var collision = CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = 1.075
	player.add_child(collision)
	var saved = to_world(game.pos)
	var ground = Vector2(saved.x,saved.z).clamp(BOUNDS.position,BOUNDS.end)
	var saved_cell = Vector2i((ground/GRID_STEP).round())
	if graph.is_point_solid(saved_cell):
		ground = Vector2(cell_near(ground))*GRID_STEP
	player.position = Vector3(ground.x,.04,ground.y)
	hero = Character.new()
	player.add_child(hero)
	hero.build(0)
	hero.rotation.y = .62
	for place in C.PLACES[g.district]:
		if place[3] < 0: continue
		var person = Character.new()
		viewport_3d.add_child(person)
		person.position = points[place[2]]
		person.rotation.y = -.34 if place[3]%2 else .55
		person.build(place[3])
		people.append(person)
	for key in ["cafe","home","travel","lock","check"]:
		symbols[key]=load("res://assets/ui/"+key+".svg")
	camera_center = player.position
	update_camera(0,true)

func to_world(pos: Vector2) -> Vector3:
	var ground = (pos-MAP_CENTER)*MAP_SCALE
	return Vector3(ground.x,0,ground.y)

func ground_pos() -> Vector2:
	return Vector2(player.position.x,player.position.z)

func build_grid():
	graph.region = Rect2i(-40,-21,81,47)
	graph.cell_size = Vector2.ONE*GRID_STEP
	graph.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	graph.update()
	for rect: Rect2 in district.solid:
		var padded = rect.grow(.47)
		var first = Vector2i((padded.position/GRID_STEP).ceil())
		var last = Vector2i((padded.end/GRID_STEP).floor())
		var area = Rect2i(first,last-first+Vector2i.ONE).intersection(graph.region)
		if area.has_area(): graph.fill_solid_region(area,true)

func cell_near(point: Vector2) -> Vector2i:
	var cell = Vector2i((point/GRID_STEP).round()).clamp(graph.region.position,graph.region.end-Vector2i.ONE)
	if not graph.is_point_solid(cell): return cell
	var best = cell
	var shortest = INF
	for dx in range(-9,10):
		for dy in range(-9,10):
			var next = cell + Vector2i(dx,dy)
			if not graph.region.has_point(next) or graph.is_point_solid(next): continue
			var gap = (Vector2(next)*GRID_STEP).distance_squared_to(point)
			if gap < shortest:
				shortest = gap
				best = next
	return best

func follow_path(target: Vector2):
	var start_cell = cell_near(ground_pos())
	var end_cell = cell_near(target)
	route = graph.get_point_path(start_cell,end_cell)
	if route.size()>1: route.remove_at(0)
	if route.is_empty(): destination=[]

func walk_to(place: Array):
	destination = place
	if foot_distance(place)<1.40:
		arrive()
		return
	var target = points[place[2]]
	follow_path(Vector2(target.x,target.z))

func foot_distance(place: Array) -> float:
	var target = points[place[2]]
	return ground_pos().distance_to(Vector2(target.x,target.z))

func arrive():
	var reached = destination
	destination = []
	route.clear()
	if not reached.is_empty(): arrived.emit(reached)

func marker_at(place: Array) -> Vector2:
	var world_pos = points[place[2]] + Vector3.UP*(2.93 if place[3]>=0 else 1.10)
	if camera.is_position_behind(world_pos): return Vector2(-10000,-10000)
	return camera.unproject_position(world_pos)*size/Vector2(viewport_3d.size)

func _gui_input(event):
	if not active or player == null: return
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_RIGHT:
				orbiting=event.pressed
				accept_event()
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					distance=clampf(distance+(-1.2 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.2),6.5,21)
					accept_event()
			MOUSE_BUTTON_LEFT:
				if event.pressed: pick(event.position)
	elif event is InputEventMouseMotion and orbiting and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		yaw -= event.relative.x*.006
		pitch = clampf(pitch+event.relative.y*.004,.15,.96)
		accept_event()

func pick(screen_point: Vector2):
	for place in C.PLACES[game.district]:
		var marker = marker_at(place)
		var target = points[place[2]]
		if camera.is_position_behind(target): continue
		var feet = camera.unproject_position(target)*size/Vector2(viewport_3d.size)
		var radius = clampf(330.0/camera.position.distance_to(target),12,39)
		if screen_point.distance_to(marker)<22 or Geometry2D.get_closest_point_to_segment(screen_point,marker,feet).distance_to(screen_point)<radius:
			walk_to(place)
			accept_event()
			return
	var pixel = screen_point*Vector2(viewport_3d.size)/size
	var origin = camera.project_ray_origin(pixel)
	var ray = camera.project_ray_normal(pixel)
	var query = PhysicsRayQueryParameters3D.create(origin,origin+ray*125)
	query.exclude = [player.get_rid()]
	var hit = player.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.normal.y>.85 and hit.position.y<.2:
		var target = Vector2(hit.position.x,hit.position.z)
		if BOUNDS.has_point(target):
			destination=[]
			follow_path(target)
			accept_event()

func _physics_process(dt):
	if not active or player == null or not is_visible_in_tree(): return
	var axis = Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))).normalized()
	yaw += (float(Input.is_key_pressed(KEY_R))-float(Input.is_key_pressed(KEY_Q)))*dt*1.6
	var movement=Vector2.ZERO
	var speed = WALK_SPEED
	if not axis.is_zero_approx():
		route.clear()
		destination=[]
		movement=axis.rotated(-yaw)
	elif not route.is_empty():
		var remaining = route[0]-ground_pos()
		if remaining.length()<.12:
			route.remove_at(0)
		else:
			movement=remaining.normalized()
			speed=minf(WALK_SPEED,remaining.length()/maxf(dt,.001))
	player.velocity=Vector3(movement.x*speed,-1.7,movement.y*speed)
	player.move_and_slide()
	var clamped=ground_pos().clamp(BOUNDS.position,BOUNDS.end)
	player.position.x=clamped.x
	player.position.z=clamped.y
	game.pos=clamped/MAP_SCALE+MAP_CENTER
	var moving = movement.length_squared()>.01
	if moving:
		hero.rotation.y=lerp_angle(hero.rotation.y,atan2(movement.x,movement.y),1-exp(-dt*13))
	hero.pose(dt,moving)
	for person in people: person.pose(dt)
	update_camera(dt)
	if not destination.is_empty() and foot_distance(destination)<1.32:
		arrive()
		if not is_inside_tree() or not active:return
	elif route.is_empty():destination=[]
	var close: Array=[]
	var best=2.25
	for place in C.PLACES[game.district]:
		var gap=foot_distance(place)
		if gap<best:
			close=place
			best=gap
	if close!=nearest:
		nearest=close
		proximity.emit(close)
	queue_redraw()

func update_camera(dt: float, snap := false):
	var back=Vector3(sin(yaw),0,cos(yaw))
	camera_center=player.position if snap else camera_center.lerp(player.position,1-exp(-dt*8))
	var focus=camera_center+Vector3.UP*1.45-back*1.9
	if not snap:
		var anchor=camera_center+Vector3.UP*1.45
		var focus_query=PhysicsRayQueryParameters3D.create(anchor,focus)
		focus_query.exclude=[player.get_rid()]
		var focus_hit=player.get_world_3d().direct_space_state.intersect_ray(focus_query)
		if not focus_hit.is_empty():focus=focus_hit.position+back*.16
	var end=focus+(back*cos(pitch)+Vector3.UP*sin(pitch))*distance
	if not snap:
		var query=PhysicsRayQueryParameters3D.create(focus,end)
		query.exclude=[player.get_rid()]
		var hit=player.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():end=hit.position+(focus-hit.position).normalized()*.25
	if end.distance_to(focus)<.12:end=focus+back*.2
	camera.position=end
	camera.look_at(focus)

func _draw():
	if camera==null or game==null:return
	for place in C.PLACES[game.district]:
		var p=marker_at(place)
		if not Rect2(Vector2.ZERO,size).grow(18).has_point(p):continue
		var tint=Hud.GOLD if place[3]>=0 else (Color("#adcced") if place[0]=="travel" else Hud.MINT)
		var symbol=place[0]
		if place[3]>=0:
			symbol="check" if place[1] in game.cleared else ("!" if game.requirements(place[1])=="" else "lock")
		draw_colored_polygon(PackedVector2Array([p+Vector2(-6,11),p+Vector2(6,11),p+Vector2(0,21)]),Hud.BG)
		draw_circle(p,16,Hud.BG,true,-1,true)
		draw_circle(p,13,tint,true,-1,true)
		if symbol=="!":draw_string(Hud.BOLD,p+Vector2(-12,8),"!",HORIZONTAL_ALIGNMENT_CENTER,24,24,Hud.BG)
		else:draw_texture_rect(symbols[symbol],Rect2(p-Vector2(9,9),Vector2(18,18)),false,Hud.BG)
