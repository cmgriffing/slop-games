extends Node3D
## A live 3D encounter on the Marigold overlook. The stage shares its city's weather.
const Person = preload("res://game/actors/person.gd")
const Drone = preload("res://game/actors/pip.gd")
const Sculpt = preload("res://game/world/sculpt.gd")
const Garden = preload("res://game/world/garden.gd")
const Bay = preload("res://game/world/bay.gd")
const Light = preload("res://game/world/atmosphere.gd")
const Props = preload("res://game/world/props.gd")
const Arch = preload("res://game/world/architecture.gd")
const Harbor = preload("res://game/world/landmarks/harbor.gd")
const Civic = preload("res://game/world/landmarks/civic.gd")
const Market = preload("res://game/world/landmarks/market.gd")
const Gardens = preload("res://game/world/landmarks/gardens.gd")
const Nightlife = preload("res://game/world/landmarks/nightlife.gd")
const C = preload("res://game/core/catalog.gd")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const AQUA = Color("37fae1")
const ORANGE = Color("ff8251")
const STEEL = Color("203657")
const GOLD = Color("ffd146")

var kit
var client
var pip
var other
var camera: Camera3D
var model_screen: Sprite3D
var nodes = []
var rings = []
const FX_COLORS = {
	"openai":AQUA, "meta-llama":Color("519dff"), "deepseek":Color("838bff"),
	"anthropic":Color("ff9362"), "mistralai":Color("ff6046"), "qwen":Color("c588ff"),
	"google":Color("64ccff")
}
const MISS = Color("ff3759")
const NUM_CHIPS = 48
var chips: MultiMesh
var stamp_win: MeshInstance3D
var stamp_miss: MeshInstance3D
var accent: Color
var effects: Node3D
var brief_fx
var core: Node3D
var light: OmniLight3D
var time := 0.0
var casting := false
var shake := 0.0
var impact := 0.0
var motion := true
var duel := false
var failed := false
var event = {}
var progress := 0.0

func setup(job: Dictionary, high: bool = true, moving: bool = true):
	motion = moving
	duel = not job.rival.is_empty()
	var area:int = job.area
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.fov = 37.7
	camera.near = 0.15
	camera.far = 185.0
	Light.light(self,camera,area,true,high)
	_backdrop(area)
	kit = Person.new().build("Kit")
	client = Person.new().build(job.name,job.role)
	for i in 2:
		var person = [kit,client][i]
		add_child(person)
		var side = -1 if i==0 else 1
		person.position = Vector3(3.128*side,0.136,0.24*side)
		person.rotation.y = -side*0.89
		person.head_turn = side*0.19
		Light.shadow(person,Vector2(1.45,1.12))
		_pad(person.position,side)
	pip = Drone.new()
	add_child(pip)
	pip.position = Vector3(-1.98,1.913,-0.355)
	pip.rotation.y=0.26
	pip.scale*=0.77
	if job.name=="Paz":
		preload("res://game/actors/nori.gd").new().build(self,Vector3(4.056,0.139,0.312),-0.734)
	if duel:
		other = Drone.new()
		other.rival=true
		add_child(other)
		other.position=Vector3(1.9,1.91,-0.39)
		other.rotation.y=-0.31
		other.scale*=0.769
		client.act("wave")
	_desk(-1,AQUA)
	if duel:_desk(1,ORANGE)
	_build_fx()
	if Light.is_night(area):
		Light.glow(self,Vector3(0,3.75,3.0),Color("ffe6c5"),9.637,2.13)
		Light.glow(self,Vector3(-3.7,2.72,-0.18),Color("58f5ff"),4.0,1.15)
		Light.glow(self,Vector3(3.7,2.72,-0.18),Color("ff8874"),4.0,1.15)
	_camera()

func _backdrop(area: int):
	var bay = Bay.new()
	add_child(bay)
	bay.build(area,true)
	var m = Sculpt.new()
	var dark = Light.is_night(area)
	if area in [4,9]:Props.bicycle(m,Vector3(-4.31,0,-3.113),ORANGE)
	var ground = Color("d49957") if area in [2,8,11] else Color("b9b0a5")
	if area in [1,4]:ground=Color("ce8d69")
	if area in [3,7]:ground=Color("baa276")
	if area in [5,6,10]:ground=Color("879db9")
	_neighborhood(m,area)
	m.box(Vector3(0,-0.44,1.21),Vector3(24.0,0.827,11.4),STEEL)
	for i in 27:
		var p = Vector3(0,-0.066,0.552*i-4.27)
		m.box(p,Vector3(24.0,0.129,0.539),ground.darkened(0.026*(i%4)),0.009)
		for j in 3:
			m.box(p+Vector3((j-1)*7.325+(i%3)*1.829,0.065,0),Vector3(0.028,0.002,0.527),ground.darkened(0.24))
	Props.fence(m,Vector3(-12,0,-4.293),Vector3(12,0,-4.293),1.041,STEEL)
	for side in [-1,1]:
		var led = Sculpt.new()
		var distance = 6.85 if area in [3,7] else 7.76
		Garden.tree(self,area,Vector3(distance*side,0,-2.854),1.14,side+2)
		Garden.planter(m,Vector3(side*5.911,0,-3.516),3.75,area)
		if area in [3,7]:
			Garden.tree(self,area,Vector3(4.907*side,-1.1,-4.198),0.841,side+5)
		elif area in [1,5,8]:
			m.rod(Vector3(side*5.262,0,-2.971),Vector3(side*5.262,5.61,-2.971),0.064,STEEL)
			for j in 3:
				Arch.lantern(m,led,Vector3(side*(5.264-0.736*j),3.028+j*0.524,-2.967))
			Props.pennants(m,Vector3(5.27*side,5.112,-2.99),Vector3(0,5.241,-3.15),0.896)
		elif area in [6,9,10]:
			m.box(Vector3(side*6.241,1.906,-3.561),Vector3(0.834,4.275,0.83),STEEL,0.042)
			for j in 3:
				led.box(Vector3(side*6.238,1.842+j*0.32,-3.129),Vector3(0.7,0.131,0.086),AQUA if side<0 else ORANGE)
		else:
			Props.lamp(self,m,led,Vector3(side*5.631,0,-2.965),dark)
		if not led.vertices.is_empty():led.put(self,"light")
	m.put(self)

func _prop(source, id: String, pos: Vector3, size: float, yaw: float = 0.0):
	var item = source.new().build(id)
	add_child(item)
	item.position=pos
	item.scale=Vector3.ONE*size
	item.rotation.y=yaw

func _neighborhood(m,area: int):
	if area not in [0,2,11]:
		var land = Color("6d9c43") if area in [3,7] else Color("736679")
		m.box(Vector3(0,-1.17,-12.741),Vector3(36.7,2.236,17.7),land)
	match area:
		1:
			_prop(Market,"gateway",Vector3(-1.042,0,-11.36),1.04)
			for d in [-1,1]:_prop(Market,"dim_sum",Vector3(6.37*d,0,-8.377),1.116,d*-0.52)
		2:
			_prop(Harbor,"ferry",Vector3(1.136,-1.33,-11.62),1.093,0.217)
			_prop(Harbor,"jetty",Vector3(-5.171,0,-4.76),1)
		3:
			_prop(Gardens,"conservatory",Vector3(-2.729,-0.134,-9.59),1.03,0.285)
			_prop(Gardens,"fountain",Vector3(4.773,0,-7.42),1.43)
		4:
			_prop(Market,"mural",Vector3(-0.44,-0.063,-8.161),1.249,0.057)
		5:
			for d in [-1,1]:_prop(Nightlife,"arcade",Vector3(d*4.431,-0.069,-7.629),1.296,-d*0.417)
		6:
			_prop(Gardens,"orrery",Vector3(0,-0.08,-8.11),1.055)
			for i in 5:
				var h = 9.641+cos(i*5.61)*2.95
				var p = Vector3((i-2)*6.19,0,-17.214)
				m.box(p+Y*h*0.5,Vector3(5.69,h,4.464),Color("376386"))
				for j in int(h):
					m.box(p+Vector3(0,0.894+j,2.219),Vector3(5.72,0.201,0.385),Color("b1cdde"))
		7:
			_prop(Civic,"radio",Vector3(5.131,-0.14,-17.92),0.824)
			for i in 8:Garden.tree(self,area,Vector3(-11+i*3.655,-0.054,-11.373-(i%3)),1.17,i)
		8:
			_prop(Nightlife,"stage",Vector3(0,0,-7.785),1.129)
		9:
			_prop(Harbor,"crane",Vector3(-7.279,-1.3,-19.682),0.894)
			_prop(Harbor,"containers",Vector3(5.395,-0.07,-9.75),0.978,-0.14)
		10:
			_prop(Civic,"city_hall",Vector3(0,-0.147,-12.519),1.15)
		11:
			m.ball(Vector3(6.992,-2.18,-19.644),Vector3(7,2.781,4.722),Color("3e695e"))
			_prop(Harbor,"lighthouse",Vector3(6.817,0.21,-18.396),0.763)

func _pad(where: Vector3, side: int):
	var m = Sculpt.new()
	var g = Sculpt.new()
	var radius = 1.576
	var color = AQUA if side==-1 else ORANGE
	m.rod(where-Y*0.132,where-Y*0.042,radius,STEEL,56)
	m.rod(where-Y*0.058,where-Y*0.006,radius-0.094,Color("4b6373"),56)
	g.loop(where-Y*0.064,radius-0.006,0.029,color,Basis(X,PI/2),60)
	g.loop(where,radius-0.169,0.027,color,Basis(X,PI/2),60)
	for i in 28:
		var a = TAU*i/28
		var d = Vector3(sin(a),0,cos(a))
		g.box(where + d*1.242,Vector3(0.046,0.01,0.123 if i%7==0 else 0.054),color,0,Basis(Y,a))
	m.put(self)
	g.put(self,"flat","Stage")
	var halo = Sculpt.new()
	for j in 3:
		for i in 8:
			var a = j*TAU/3+i*0.073
			var d = Vector3(cos(a),0,sin(a))
			var e = Vector3(cos(a+0.072),0,sin(a+0.072))
			halo.rod(d*1.613,e*1.613,0.023,color,5)
	var spin = halo.put(self,"light")
	spin.position = where
	nodes.append(spin)

func _desk(side: int, color: Color):
	var terminal = Node3D.new()
	add_child(terminal)
	terminal.position = Vector3(side*2.207,0.883,0.366)
	terminal.rotation.y = -side*1.183
	var m = Sculpt.new()
	var g = Sculpt.new()
	m.rod(-Y*0.766,-Y*0.213,0.062,STEEL)
	m.box(Vector3(0,-0.182,0),Vector3(0.872,0.096,0.612),STEEL,0.043)
	g.box(Vector3(0,-0.182,0),Vector3(0.882,0.027,0.622),color,0.01)
	m.box(Vector3(0,-0.105,0),Vector3(0.815,0.055,0.548),Color("a1aec2"),0.021)
	for j in 3:
		for i in 8:
			m.box(Vector3((i-3.5)*0.087,-0.074,j*0.069-0.076),Vector3(0.076,0.011,0.054),STEEL)
	var hinge = Basis(X,0.249)
	m.box(Vector3(0,0.164,0.318),Vector3(0.823,0.546,0.04),STEEL,0.02,hinge)
	g.box(Vector3(0,0.163,0.301),Vector3(0.741,0.46,0.023),color,0.01,hinge)
	g.box(Vector3(0,0.182,0.351),Vector3(0.124,0.124,0.027),color,0.01,hinge * Basis(Z,PI/4))
	m.put(terminal)
	g.put(terminal,"light")

func _build_fx():
	effects = Node3D.new()
	add_child(effects)
	brief_fx=preload("res://game/world/call_effects.gd").new().build(motion)
	effects.add_child(brief_fx)
	core = Node3D.new()
	effects.add_child(core)
	var disc = Sculpt.new()
	disc.rod(-Z*0.048,Z*0.072,0.512,Color("fffeef"),48)
	disc.loop(Z*0.01,0.531,0.047,STEEL,Basis.IDENTITY,48)
	disc.put(core,"flat")
	model_screen = Sprite3D.new()
	core.add_child(model_screen)
	model_screen.position.z = 0.088
	model_screen.pixel_size = 0.0036
	model_screen.shaded = false
	for k in 3:
		var r = Sculpt.new()
		var radius = 0.66+k*0.119
		for j in 29:
			if j%9==0:continue
			var ang = j*TAU/29
			var a = Vector3(cos(ang),sin(ang),0)*radius
			var b = Vector3(cos(ang+0.206),sin(ang+0.206),0)*radius
			r.rod(a,b,0.022 if k==0 else 0.013,[AQUA,GOLD,Color.WHITE][k],6)
			if j%7==1:
				r.box(a,Vector3.ONE*0.111,GOLD,0.016)
		rings.append(r.put(core,"light"))
	var spark = Sculpt.new()
	spark.box(Vector3.ZERO,Vector3.ONE*0.079,Color.WHITE)
	var stream = MultiMeshInstance3D.new()
	chips = MultiMesh.new()
	chips.transform_format = MultiMesh.TRANSFORM_3D
	chips.use_colors = true
	chips.mesh = spark.mesh("flat")
	chips.instance_count = NUM_CHIPS
	stream.multimesh = chips
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effects.add_child(stream)
	stamp_win = _stamp(true)
	stamp_miss = _stamp(false)
	light = Light.glow(effects,Vector3(0,1.75,0.462),AQUA,4.961,0.0)
	effects.hide()

func _stamp(success: bool) -> MeshInstance3D:
	var stamp = Sculpt.new()
	stamp.rod(-Z*0.01,Z*0.083,0.511,GOLD if success else MISS,48)
	var ink = STEEL if success else Color.WHITE
	if success:
		var joint = Vector3(-0.091,-0.14,0.11)
		stamp.rod(joint-Z*0.025,joint+Z*0.024,0.059,ink,12)
		stamp.beam(Vector3(-0.292,0.061,0.11),joint,0.113,ink,0.049)
		stamp.beam(joint,Vector3(0.298,0.219,0.11),0.113,ink,0.049)
	else:
		for side in [-1,1]:
			stamp.beam(Vector3(-0.213,side*0.213,0.11),Vector3(0.213,-side*0.213,0.11),0.103,ink,0.039)
	var instance = stamp.put(core,"flat")
	instance.visible = false
	return instance

func start(call_data: Dictionary):
	event = call_data
	brief_fx.set_brief(event.kind)
	accent = FX_COLORS[event.provider]
	stamp_win.hide()
	stamp_miss.hide()
	model_screen.show()
	casting = true
	progress = 0
	failed = false
	effects.show()
	model_screen.texture = C.logo(event.provider)
	kit.act("cast")
	pip.flash(event.provider)
	if duel and not event.opponent.is_empty():
		client.act("cast")
		other.flash(event.opponent.provider)
	step(0.0)

func step(fraction: float):
	progress = clampf(fraction,0.0,1.0)
	if not casting:return
	if progress>=0.49 and impact==0:
		impact=1.0
		failed = event.failed
		if failed:
			kit.act("fail")
			shake=1.0 if motion else 0.0
		elif event.complete:
			kit.act("win")
			if not duel:client.act("wave")
		if duel and not event.opponent.is_empty():
			if event.opponent.failed:client.act("fail")
			elif event.opponent.complete:client.act("win")
		stamp_miss.visible=failed
		stamp_win.visible=event.complete
		model_screen.visible=not (failed or event.complete)
	if progress>=1.0:
		casting=false
		effects.hide()
		impact=0.0
		shake=0.0

func _camera():
	var slide = 0.075*sin(time*0.774) if motion else 0.0
	var jolt = Vector3(sin(time*107.4),cos(time*122.7),0)*shake*0.062
	var boost = sin(progress*PI)*0.179 if motion and casting else 0.0
	camera.position = Vector3(slide,1.37,8.98-boost)+jolt
	camera.look_at(Vector3(0,0.705,0))

func _process(delta):
	if not camera:return
	time+=delta
	shake=move_toward(shake,0.0,delta*3.21)
	_camera()
	if motion:
		for i in 2:nodes[i].rotation.y=time*(1.0 if i==0 else -1.0)
	if not casting:return
	var p = progress
	brief_fx.advance(p,failed)
	var charge = smoothstep(0.0,0.267,p)
	var discharge = smoothstep(0.725,0.928,p)
	var burst = clampf((p-0.49)/0.51,0.0,1.0)
	var pop = sin(sqrt(burst)*PI) * (1.0-burst)
	var marked = event.complete or failed
	core.scale = Vector3.ONE*maxf(0.01,charge*(1.0-discharge)*(1+0.105*pop))
	core.rotation.z = (-0.24 if failed else 0.109)*pop if motion else 0.0
	core.position = Vector3(0,1.484,0.157)
	if motion:core.position.y+=0.074*sin(time*6.317)
	light.light_color = MISS if failed else (GOLD if event.complete and burst>0 else accent)
	light.light_energy = sin(p*PI)*2.36
	for i in rings.size():
		rings[i].rotation = Vector3(0.288*i*sin(p*9.0),i*0.231*cos(p*9.0),p*(i*3+2.0))
	for i in NUM_CHIPS:
		var at:Vector3
		var tint = accent if i%3!=0 else Color("fffbe4")
		var ratio = fposmod(p*2.4+i*0.3167,1.0)
		var angle = time*4.477 + i*2.39996
		var orbit = Vector3(cos(angle),sin(angle),sin(angle*0.76))*sin(ratio*PI)
		var size = Vector3.ONE*(sin(ratio*PI)*sin(p*PI)*1.15+0.021)
		if p<0.49:
			at = Vector3(-1.986,1.14,-0.47).lerp(core.position,ratio)+orbit*0.273
			at.y-=sin(PI*ratio)*0.419
		elif marked:
			# A fan of confetti on delivery or fragments falling out of the signal.
			var azimuth = i*2.39996
			var drift = 1.62+0.334*(i%5)
			var speed = Vector3(cos(azimuth)*drift,sin(azimuth)*drift*0.734,cos(azimuth*3.2)*0.78)
			var t = burst if failed else sqrt(burst)
			at = core.position + speed*(t+0.157) - Y*t*t*(3.528 if failed else 0.49)
			tint = [MISS,ORANGE,Color("c32e6a")][i%3] if failed else [GOLD,Color.WHITE,accent][i%3]
			size = Vector3(0.951,2.184,0.43)*minf(1.0,burst*14.0)*(1.012-burst)
		else:
			at = core.position.lerp(Vector3(2.136,1.056,0.086),ratio)+orbit*0.622
		var spin = Basis.from_euler(Vector3(angle,angle*1.233,angle*0.824))
		chips.set_instance_transform(i,Transform3D(spin.scaled_local(size),at))
		chips.set_instance_color(i,tint)
