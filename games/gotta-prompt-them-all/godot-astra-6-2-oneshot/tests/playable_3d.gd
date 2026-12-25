extends SceneTree
## Exercise the city geometry, camera, navigation and battle without writing a checkpoint.
const World = preload("res://scenes/World.tscn")
const Career = preload("res://scripts/career.gd")
const Content = preload("res://scripts/content.gd")
var world
var failures: Array[String] = []

func _initialize():
	call_deferred("run")

func expect(condition: bool, message: String):
	if not condition:
		failures.append(message)
		push_error(message)

func run():
	Engine.time_scale = 3
	world = World.instantiate()
	root.add_child(world)
	world.game = Career.new()
	for district in Content.DISTRICTS.size():
		var spawn: Array = Content.POINTS[district][0]
		world.game.district = district
		world.game.pos = Vector2(spawn[0],spawn[1])
		world.world()
		await physics_frame
		for place in Content.PLACES[district]:
			world.street.walk_to(place)
			for frame in 600:
				await physics_frame
				if world.modal_type != "": break
			expect(world.modal_type != "" and world.street.foot_distance(place) < 2.25,
				"Unreachable location in %s: %s" % [Content.DISTRICTS[district],place[1]])
			world.close_modal()

	world.game.district = 0
	# A legacy 2D save can lie behind the new café facade.
	world.game.pos = Vector2(.62,.44)
	world.world()
	var spawn_cell = Vector2i((world.street.ground_pos()/world.street.GRID_STEP).round())
	expect(not world.street.graph.is_point_solid(spawn_cell),"Legacy position spawned inside a building")
	world.game.pos = Vector2(.48,.70)
	world.world()
	var street = world.street
	var old_camera: Vector3 = street.camera.position
	street.yaw += PI/2
	await physics_frame
	await physics_frame
	expect(street.camera.position.distance_to(old_camera)>3, "Camera failed to orbit")
	var origin: Vector3 = street.player.position
	var forward: Vector3 = -street.camera.basis.z
	var key = InputEventKey.new()
	key.keycode = KEY_W
	key.pressed = true
	Input.parse_input_event(key)
	for frame in 8: await physics_frame
	key.pressed = false
	Input.parse_input_event(key)
	var motion: Vector3 = street.player.position-origin
	expect(motion.dot(forward)>.25, "Forward input failed after rotating the camera")

	world.current_job = "alba"
	world.begin_battle()
	expect(world.battle.arena_view.arena.cast.size()==2,"Missing 3D encounter participants")
	world.battle.selected = Content.STARTERS[0]
	world.battle.effort = "standard"
	await world.battle.deploy("")
	expect(is_equal_approx(world.game.cash,7.15),"First turn charged an unexpected amount")
	world.queue_free()
	await process_frame
	await process_frame
	print("3D gameplay checks: %d failures" % failures.size())
	quit(0 if failures.is_empty() else 1)
