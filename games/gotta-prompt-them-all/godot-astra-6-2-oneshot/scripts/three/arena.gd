extends "res://scripts/three/mesh_kit.gd"
const Character = preload("res://scripts/three/character.gd")
var cast: Array = []
var pulse: Node3D
var running = false
var elapsed = 0.0

func build(opponent: int, rival: bool):
	daylight(Color("#839aa5"),Color("#a4beb4"))
	block(Vector3(0,-.27,0),Vector3(26,.42,17),"405667")
	block(Vector3(0,2.9,-3.95),Vector3(26,6,.32),"344859")
	for i in range(-10,11):
		block(Vector3(i*.85,.004,.3),Vector3(.025,.018,8.2),"687f83")
	for i in range(-4,6):
		block(Vector3(0,.004,i*.85),Vector3(20,.018,.025),"687f83")
	for side: int in [-1,1]:
		var x=side*2.0
		tube(Vector3(x,.13,.1),Vector3(3.24,.26,2.75),"243741")
		tube(Vector3(x,.281,.1),Vector3(3.13,.045,2.64),"8adac0" if side<0 else "edb579")
		tube(Vector3(x,.314,.1),Vector3(2.94,.04,2.43),"506b79")
		var person=Character.new()
		add_child(person)
		person.build(0 if side<0 else opponent)
		person.position=Vector3(x,.33,-.10)
		person.rotation.y=side*-.67
		cast.append(person)
		var desk_x=x-side*.45
		block(Vector3(desk_x,.81,.67),Vector3(.19,.96,.19),"233a43")
		block(Vector3(desk_x,1.25,.67),Vector3(1.58,.13,.90),"c7c0a8")
		block(Vector3(desk_x,1.35,.74),Vector3(.78,.065,.52),"465963")
		block(Vector3(desk_x,1.59,.95),Vector3(.80,.49,.07),"3e5867",Vector3(-.18,0,0))
		block(Vector3(desk_x,1.58,1.003),Vector3(.16,.12,.026),"92d8c0")
		for k in 3:
			var rack_x=side*(3.68+k*.82)
			block(Vector3(rack_x,1.78,-3.46),Vector3(.75,3.51,.70),"263e4c")
			for row in 10:
				block(Vector3(rack_x,.34+row*.30,-3.085),Vector3(.61,.19,.07),"48606a")
				block(Vector3(rack_x-.19,.34+row*.30,-3.04),Vector3(.12,.06,.023),"8fd7bd" if row%3 else "f0b177")
	block(Vector3(0,2.58,-3.64),Vector3(6.35,2.74,.20),"223746")
	for y: float in [1.22,3.94]:block(Vector3(0,y,-3.50),Vector3(6.48,.087,.077),"80c3ac")
	lettering("DEV  /  DEV" if rival else "CLIENT  /  DEV",Vector3(0,3.12,-3.48),.69,"c4f0db")
	for i in 17:
		var h=.17+.30*absf(sin(i*.91))
		block(Vector3((i-8)*.27,1.77+h/2,-3.49),Vector3(.14,h,.06),"6caca3")
	pulse=Node3D.new()
	add_child(pulse)
	part(pulse,"octagon",Vector3.ZERO,Vector3(.52,.51,.52),"ffcf79")
	pulse.position=Vector3(0,1.7,.34)
	bake()

func _process(dt):
	elapsed+=dt
	for actor in cast:actor.pose(dt,false,running)
	if is_instance_valid(pulse):
		pulse.rotation=Vector3(.41,elapsed*1.5,.42)
		pulse.position.x=sin(elapsed*5)*1.25 if running else 0.0
		pulse.position.y=1.69+sin(elapsed*2.3)*.11
