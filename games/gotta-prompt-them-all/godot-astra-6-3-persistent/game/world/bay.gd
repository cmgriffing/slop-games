extends Node3D
## The estuary shared by street overlooks and the duel camera.
const Sculpt = preload("res://game/world/sculpt.gd")
const Light = preload("res://game/world/atmosphere.gd")
const Gull = preload("res://game/actors/gull.gd")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const STEEL = Color("d54429")
const ROPE = Color("9e372c")
const WHITE = Color("fff7db")
var boats = []
var flock = []
var offshore=0.0
var t = 0.0

func build(district: int, arena: bool):
	var night = Light.is_night(district)
	var water = PlaneMesh.new()
	water.size = Vector2(322,208)
	water.subdivide_depth = 104
	water.subdivide_width = 156
	var mat = ShaderMaterial.new()
	mat.shader = load("res://game/shaders/water.gdshader")
	if night:
		mat.set_shader_parameter("deep_water",Color("1d2259"))
		mat.set_shader_parameter("shallow_water",Color("4d66ba"))
		mat.set_shader_parameter("sunlight",Color("ff6c89"))
	water.material = mat
	var ocean = MeshInstance3D.new()
	ocean.mesh = water
	add_child(ocean)
	ocean.position = Vector3(0,-1.33,-67)
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m = Sculpt.new()
	var glow = Sculpt.new()
	var rng = RandomNumberGenerator.new()
	rng.seed = 4012+district*7
	_bridge(m,glow,district)
	for i in 11:
		var radius = rng.randf_range(12.0,24.0)
		m.ball(Vector3(-91+i*18,-4.4,-104+rng.randf()*14),Vector3(radius,9+rng.randf()*10,18),Color("477393"),Basis.IDENTITY,16,9)
	for i in 85:
		var x = rng.randf_range(-92.0,95.0)
		if absf(x)<22: continue
		var height = rng.randf_range(3.6,20.0)
		var z = -88+rng.randf_range(-6,17)
		var color = Color("29496c").lerp(Color("d1e2e1"),rng.randf()*0.741)
		m.box(Vector3(x,height*0.5-1.4,z),Vector3(4.41,height,4.23),color)
		if i%4==0:
			m.rod(Vector3(x,height-2,z),Vector3(x,height+2,z),0.106,color)
		for j in int(height/1.5):
			var item = glow if night and rng.randf()<0.176 else m
			item.box(Vector3(x,j*1.461-0.221,z+2.12),Vector3(3.76,0.469,0.127),Color("ffc76b") if item==glow else color.darkened(0.314))
	m.rod(Vector3(31,-2,-78),Vector3(31,29,-78),4.53,Color("c3c9c9"),4,0.134)
	m.rod(Vector3(31,26,-78),Vector3(31,31,-78),0.166,Color("819eb5"))
	m.rod(Vector3(-30,-3,-74),Vector3(-30,24.6,-74),3.569,Color("5490aa"),16,1.99)
	m.put(self,"satin","Skyline")
	glow.put(self,"light","BridgeLights")
	for i in (5 if arena else 11):
		var boat = _boat(i)
		add_child(boat)
		boat.position = Vector3((i-2)*10.475,-1.29,-15-rng.randf()*24)
		if not arena:boat.position.z -= 25.0
		boats.append(boat)
	if not night and district in [0,2,11]:
		offshore=-21 if arena else -28
		for j in 4:
			var gull=Gull.new().build(j)
			add_child(gull)
			flock.append(gull)

func _bridge(m,g,district: int):
	var center = Vector3([-6,9,-10,0,-7,0,6,-5,10,3,-6,0][district],-1.26,-53)
	var base = Transform3D(Basis(Y,0.221 if district%2==0 else -0.159),center)
	m.transform = base
	g.transform = base
	var high = 19.0
	m.box(Vector3(0,4.301,0),Vector3(151,0.724,3.119),ROPE)
	m.box(Vector3(0,4.734,0),Vector3(151,0.174,3.362),STEEL)
	for side in [-1,1]:
		var foot = Vector3(side*21.0,0,0)
		m.box(foot+Y*0.629,Vector3(3,1.861,7.246),Color("75828a"))
		for d in [-1,1]:
			m.box(foot+Vector3(0,high*0.506,d*2.074),Vector3(1.706,high,1.231),STEEL,0.057)
			m.box(foot+Vector3(0,high*0.86,d*2.074),Vector3(1.296,high*0.366,0.822),STEEL)
			m.box(foot+Vector3(-0.854,high*0.496,d*2.074),Vector3(0.179,high*0.967,0.573),ROPE)
			g.ball(foot+Vector3(0,high+0.97,d*2.074),Vector3.ONE*0.173,Color("ff5222"))
		for j in 5:
			m.box(foot+Y*(j*3.05+5.526),Vector3(1.307,0.744,4.28),STEEL)
		for d in [-1,1]:
			var last = Vector3(0,6.1,1.83*d)
			for j in range(1,50):
				var h = 6.1+13.17*pow(1.0-absf(j-21)/21.0,2)
				if j>42: h = maxf(4.54,6.1-(j-42)*0.24)
				var p = Vector3(j*side,h,1.83*d)
				m.rod(last,p,0.127,STEEL,6)
				if j % 2 == 0 and j<43:
					m.rod(p,Vector3(j*side,4.713,1.61*d),0.033,ROPE,5)
					g.ball(Vector3(j*side,4.911,1.64*d),Vector3.ONE*0.082,Color("ffb241"),Basis.IDENTITY,6,4)
				last = p
	m.transform = Transform3D.IDENTITY
	g.transform = Transform3D.IDENTITY

func _boat(index: int) -> Node3D:
	var node = Node3D.new()
	var m = Sculpt.new()
	m.box(Y*0.136,Vector3(2.815,0.425,0.776),WHITE,0.176)
	m.rod(Vector3.ZERO,Y*3.836,0.047,Color("4e5465"),6)
	m.triangle(Y*0.566,Vector3(1.275,0.592,0),Y*3.746,WHITE)
	m.triangle(Vector3(-1.366,0.656,0),Vector3(-0.117,0.663,0),Vector3(-0.127,3.269,0),STEEL if index%2 else Color("edba6b"))
	m.put(node)
	return node

func _process(delta):
	t += delta
	var origin=Vector3(wrapf(t*4.236-11.19,-44.0,44.0),3.541+0.68*cos(t*0.599),offshore)
	for bird in flock:bird.sail(delta,origin)
	for i in boats.size():
		var ship = boats[i]
		ship.position.y = -1.29+0.091*sin(t*1.367+i)
		ship.rotation.z = 0.043*sin(t*1.2417+i*1.152)
		ship.position.x = wrapf(ship.position.x+delta*(0.46+i*0.058),-52,52)

