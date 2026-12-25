extends "res://scripts/three/view.gd"
const Arena = preload("res://scripts/three/arena.gd")
const Character = preload("res://scripts/three/character.gd")
const Kit = preload("res://scripts/three/mesh_kit.gd")
var arena
var portrait
var time = 0.0

func stage(opponent: int, rival: bool):
	create_view(Vector2i(size))
	arena=Arena.new()
	viewport_3d.add_child(arena)
	arena.build(opponent,rival)
	camera.fov=34
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_lens()

func headshot(opponent: int):
	create_view(Vector2i(size)*2)
	var booth=Kit.new()
	viewport_3d.add_child(booth)
	booth.daylight(Color("#9bbaad"),Color("#e9d9b7"))
	portrait=Character.new()
	booth.add_child(portrait)
	portrait.build(opponent)
	portrait.rotation.y=.12
	camera.fov=33
	camera.position=Vector3(1.24,1.95,3.56)
	camera.look_at(Vector3(0,1.48,0))
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func set_lens():
	camera.position=Vector3(.46+sin(time*.32)*.28,2.40,6.92)
	camera.look_at(Vector3(0,1.65,-.49))

func _process(dt):
	time+=dt
	if is_instance_valid(arena):set_lens()
	if is_instance_valid(portrait):portrait.pose(dt)
