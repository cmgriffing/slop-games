extends Node3D
## Jointed miniature figures. The same rig appears on the street and in the arena.
const Sculpt = preload("res://game/world/sculpt.gd")
const Wardrobe = preload("res://game/actors/wardrobe.gd")
const NAVY = Color("20203c")
const WHITE = Color("fff7e3")
const GOLD = Color("ffc326")
const ORANGE = Color("ff611a")
const RED = Color("e33c28")
const SKINS = ["ed9a68", "ffbe8b", "8b4d3d", "c87d4e", "ffe0bc", "a86146", "e2a071"]
const HAIR = ["231c31", "502738", "523025", "142642", "ae482d", "edab51", "34283d", "796780", "234249"]
const COATS = ["096972", "b44148", "5665bb", "f98056", "7845a7", "277eba", "386c4e", "eedbb7", "f17087", "254386"]
const ACCENTS = ["a2efd0", "ffcd85", "ebbbff", "a34628", "ffd571", "75e0f0", "e6eb93", "51475b", "ffe9ab", "d6eeff"]
const HAIRSTYLES = ["bob", "crop", "puff", "bun", "long", "sweep", "curly"]
const ROUND = Vector3.ONE
const RX = Vector3.RIGHT
const RY = Vector3.UP
const RZ = Vector3.BACK
static var cache = {}

var hero = false
var nick := ""
var profession := ""
var skin: Color
var hair: Color
var jacket: Color
var accent: Color
var style: String
var hat := ""
var apron := false
var glasses := false
var outfit := 0
var lift: Node3D
var head: Node3D
var eyes: Node3D
var arms := []
var legs := []
var phase := 0.0
var step_time := 0.0
var gait := 0.0
var moving := 0.0
var mood := "idle"
var emote := 0.0
var face_angle := 0.0
var head_turn := 0.0

func build(who: String, role: String = ""):
	nick = who
	profession = role
	name = who
	hero = who == "Kit"
	var key = who.hash()
	var look = key % COATS.size()
	phase = 0.01 * (key % 360)
	skin = Color("ef9f6b") if hero else Color(SKINS[(key / 11) % SKINS.size()])
	hair = Color("21203c") if hero else Color(HAIR[(key / 19) % HAIR.size()])
	jacket = GOLD if hero else Color(COATS[look])
	accent = NAVY if hero else Color(ACCENTS[look])
	style = "bob" if hero else HAIRSTYLES[(key / 39) % HAIRSTYLES.size()]
	glasses = hero or (key / 7) % 4 == 0
	hat = "" if hero else ["", "", "", "cap", "beanie", ""][key % 6]
	apron = role in ["Baker", "Diner owner", "Barista", "Chef", "Fishmonger", "Florist"]
	outfit = (key / 17) % 4
	if style in ["curly","puff","bun"]:
		hat = ""
	if who == "June":
		jacket = Color("f3687c")
		accent = Color("fff3ce")
		skin = Color("c77a50")
		hair = Color("692e2a")
		style = "bun"
		hat = "chef"
		glasses = false
	if who == "Teo":
		hat = "cap"
		style = "crop"
		jacket = Color("64c9a6")
		accent = Color("25407a")
		outfit = 3
	if who == "Ivo":
		style = "crop"
		hat = ""
		skin = Color("b56b46")
		hair = Color("282442")
		jacket = Color("3441a2")
		accent = Color("80f4ed")
		glasses = true
	if who == "Ina":
		hair = Color("dedcee")
		hat = ""
		style = "bun"
		glasses = true
	if not hero:Wardrobe.dress(self,role)
	lift = _joint(self, "Body", Vector3.ZERO)
	head = _joint(lift, "Head", Vector3(0, 1.57, 0.02))
	eyes = _joint(head, "Gaze", Vector3(0, -0.053, 0.0))
	for side in [-1, 1]:
		arms.append(_joint(lift, "Shoulder", Vector3(side * 0.254, 1.00, 0)))
		legs.append(_joint(lift, "Hip", Vector3(side * 0.134, 0.58, 0)))
	var parts = [lift, head, eyes, arms[0], arms[1], legs[0], legs[1]]
	var cache_key = who + "/" + role
	if not cache.has(cache_key):
		var shapes = [_torso(), _head(), _eyes(), _arm(-1), _arm(1), _leg(-1), _leg(1)]
		var surfaces = []
		for shape in shapes:
			surfaces.append(shape.mesh())
		cache[cache_key] = surfaces
	for i in parts.size():
		var item = MeshInstance3D.new()
		item.mesh = cache[cache_key][i]
		parts[i].add_child(item)
	if not hero:
		scale *= 0.90 + (key % 9) * 0.014
	animate(0.0)
	return self

func _joint(parent: Node3D, title: String, pos: Vector3) -> Node3D:
	var node = Node3D.new()
	parent.add_child(node)
	node.name = title
	node.position = pos
	return node

func _leg(side: int):
	var m = Sculpt.new()
	var pants = Color("293353") if hero else Color("26314a").lerp(jacket, 0.18)
	m.rod(Vector3.ZERO, Vector3(0,-0.43,0), 0.107, pants, 12, 0.083)
	if hero or outfit == 1:
		m.rod(Vector3(0,-0.21,0), Vector3(0,-0.42,0), 0.085, skin, 12, 0.078)
		m.rod(Vector3(0,-0.28,0), Vector3(0,-0.43,0), 0.088, WHITE, 12)
		m.rod(Vector3(0,-0.316,0), Vector3(0,-0.34,0), 0.089, RED if hero else jacket, 12)
	m.rod(Vector3(0,-0.02,0), Vector3(0,-0.207,0), 0.129, pants, 14, 0.115)
	m.rod(Vector3(0,-0.17,0), Vector3(0,-0.215,0), 0.123, pants.lightened(0.08), 14)
	# High tops, projecting toe cap, contrasting midsole, laces and a heel tab.
	var shoe = RED if hero else jacket.darkened(0.30)
	m.box(Vector3(0,-0.527,0.047),Vector3(0.246,0.09,0.38),WHITE,0.045)
	m.box(Vector3(0,-0.466,0.023),Vector3(0.24,0.13,0.306),shoe,0.07)
	m.box(Vector3(0,-0.414,-0.016),Vector3(0.215,0.126,0.238),shoe,0.05)
	m.ball(Vector3(0,-0.475,0.151),Vector3(0.121,0.072,0.087),WHITE)
	m.box(Vector3(0,-0.377,-0.133),Vector3(0.043,0.082,0.028),accent,0.01)
	for i in 2:
		m.box(Vector3(0,-0.416 + i * 0.026,0.14 - i * 0.031), Vector3(0.116,0.018,0.028),WHITE,0.006, Basis(RX,0.46))
	m.rod(Vector3(side*0.1,-0.425,0),Vector3(side*0.115,-0.425,0),0.042,WHITE,12)
	return m

func _arm(side: int):
	var m = Sculpt.new()
	var wrist = Vector3(0,-0.408,0.025)
	m.ball(Vector3(0,-0.021,0),Vector3(0.119,0.126,0.137),jacket)
	m.rod(Vector3.ZERO,Vector3(0,-0.32,0.013),0.121,jacket,16,0.11)
	m.ball(Vector3(0,-0.254,0.006),Vector3(0.119,0.114,0.118),jacket)
	m.rod(Vector3(0,-0.321,0.009),wrist,0.107,accent if hero else jacket.darkened(0.18),14,0.092)
	m.rod(Vector3(0,-0.37,0.017),Vector3(0,-0.39,0.021),0.098,ORANGE if hero else accent,14)
	m.ball(wrist + Vector3(0,-0.049,0.013),Vector3(0.088,0.10,0.083),skin)
	m.ball(wrist + Vector3(-side * 0.049,-0.028,0.076), Vector3(0.04,0.055,0.034),skin)
	if hero:
		m.box(Vector3(side*0.119,-0.102,0), Vector3(0.018,0.099,0.108),NAVY,0.009)
		m.box(Vector3(side*0.13,-0.098,0), Vector3(0.01,0.024,0.072),WHITE,0,Basis(RX,-side * 0.52))
	return m

func _torso():
	var m = Sculpt.new()
	m.lathe(Vector3.ZERO, [
		Vector3(0.01,0.47,0.01), Vector3(0.249,0.485,0.182), Vector3(0.3,0.51,0.204),
		Vector3(0.313,0.55,0.222), Vector3(0.277,0.79,0.199), Vector3(0.294,0.961,0.193),
		Vector3(0.259,1.05,0.169), Vector3(0.13,1.105,0.13), Vector3(0.01,1.11,0.01),
	],jacket,20)
	m.rod(Vector3(0,1.04,0),Vector3(0,1.26,0),0.135,skin)
	if hero:
		# Lined hood, front zipper, welt pockets and rucksack straps.
		m.ball(Vector3(0,1.03,-0.121),Vector3(0.36,0.16,0.253),Color("ff9614"))
		m.ball(Vector3(0,1.06,-0.07),Vector3(0.327,0.134,0.277),GOLD)
		m.beam(Vector3(0,0.503,0.219),Vector3(0,1.081,0.19),0.024,Color("a3511b"))
		m.box(Vector3(0,0.927,0.223), Vector3(0.036,0.071,0.025), WHITE,0.01)
		for s in [-1,1]:
			m.box(Vector3(s*0.166,0.636,0.176),Vector3(0.143,0.029,0.03),Color("db7415"),0.012,Basis(RY,s*0.45)*Basis(RZ,s*0.37))
			m.line([Vector3(s*0.189,0.66,0.147), Vector3(s*0.228,0.885,0.14),
				Vector3(s*0.219,1.086,0.087),Vector3(s*0.211,1.096,-0.221)],0.043,Color("a32e22"),10)
			m.box(Vector3(s*0.225,0.866,0.179),Vector3(0.093,0.061,0.033),NAVY,0.012)
			m.line([Vector3(s*0.083,1.063,0.169),Vector3(s*0.103,0.858,0.2)],0.011,WHITE)
			m.rod(Vector3(s*0.103,0.869,0.2),Vector3(s*0.103,0.828,0.2),0.017,NAVY)
		_pack(m)
	elif apron:
		m.box(Vector3(0,0.788,0.195),Vector3(0.368,0.48,0.055),WHITE,0.026)
		m.box(Vector3(0,0.634,0.231),Vector3(0.243,0.114,0.022),accent.darkened(0.1),0.01)
		for s in [-1,1]:
			m.beam(Vector3(s*0.199,1.076,0.04),Vector3(s*0.132,0.937,0.21),0.047,WHITE)
		m.ball(Vector3(0,0.838,0.219),Vector3(0.084,0.091,0.016),jacket)
		m.box(Vector3(0,0.843,0.24),Vector3(0.095,0.026,0.02),WHITE,0.006)
	elif outfit in [0,1]:
		m.triangle(Vector3(0,0.794,0.229),Vector3(0.17,1.075,0.166),Vector3(-0.17,1.075,0.166),WHITE)
		m.beam(Vector3(0,1.065,0.211),Vector3(0,0.76,0.235),0.058,accent,0.02)
		for i in 3:
			m.ball(Vector3(0,0.595+i*0.072,0.216),ROUND*0.018,accent)
	else:
		m.ball(Vector3(0,1.053,0),Vector3(0.291,0.118,0.234),accent)
		m.box(Vector3(0.09,0.92,0.211),Vector3(0.109,0.266,0.048),accent,0.024,Basis(RZ,0.18))
		m.box(Vector3(0,0.581,0.206),Vector3(0.321,0.081,0.034),jacket.darkened(0.23),0.012)
	if not hero:Wardrobe.torso(m,self,profession)
	return m

func _pack(m):
	m.box(Vector3(0,0.791,-0.302),Vector3(0.557,0.617,0.354),Color("ad281f"),0.104)
	m.box(Vector3(0,0.813,-0.338),Vector3(0.529,0.591,0.337),RED,0.105)
	m.box(Vector3(0,0.664,-0.482),Vector3(0.419,0.244,0.145),Color("c32926"),0.056)
	m.box(Vector3(0,0.715,-0.538),Vector3(0.391,0.021,0.041),NAVY,0.008)
	m.box(Vector3(-0.114,0.694,-0.564),Vector3(0.031,0.071,0.015),GOLD,0.006)
	for s in [-1,1]:
		m.box(Vector3(s*0.26,0.694,-0.288),Vector3(0.102,0.208,0.192),RED,0.036)
	# Souvenir enamel pins.
	for n in [[0.106,0.934,WHITE],[-0.048,0.882,Color("6de3d4")],[-0.149,0.966,GOLD]]:
		m.rod(Vector3(n[0],n[1],-0.484),Vector3(n[0],n[1],-0.52),0.055,NAVY,16)
		m.rod(Vector3(n[0],n[1],-0.519),Vector3(n[0],n[1],-0.525),0.046,n[2],16)
	for s in [-1,1]:
		m.ball(Vector3(0.106+s*0.019,0.937,-0.526),Vector3(0.006,0.009,0.005),NAVY)
	m.box(Vector3(0,0.583,-0.554),Vector3(0.104,0.023,0.011),WHITE,0.005)


func _head():
	var m = Sculpt.new()
	m.ball(Vector3(0,0.012,-0.002),Vector3(0.474,0.48,0.421),skin,Basis.IDENTITY,32,24)
	# Rounded cheeks soften the jaw line.
	m.ball(Vector3(0,-0.138,0.043),Vector3(0.435,0.318,0.363),skin,Basis.IDENTITY,32,18)
	m.ball(Vector3(0,-0.137,0.404), Vector3(0.033,0.026,0.03),skin.darkened(0.06))
	for s in [-1,1]:
		m.ball(Vector3(s*0.451,-0.098,0.002),Vector3(0.095,0.128,0.077),skin)
		m.ball(Vector3(s*0.47,-0.097,0.069),Vector3(0.053,0.074,0.024),skin.darkened(0.18))
		var blush = skin.lerp(Color("fd625c"),0.44)
		m.ball(Vector3(s*0.274,-0.164,0.324),Vector3(0.076,0.034,0.01),blush,Basis(RY,s*0.612)*Basis(RX,0.084))
		if hero:
			for p in [[0.236,-0.15,0.356],[0.278,-0.176,0.335],[0.304,-0.148,0.312]]:
				m.ball(Vector3(s*p[0],p[1],p[2]),ROUND*0.008,skin.darkened(0.365),Basis.IDENTITY,6,4)
		m.line([Vector3(s*0.11,0.093,0.415),Vector3(s*0.195,0.119,0.383),Vector3(s*0.258,0.099,0.348)],
			0.016 if hero else 0.022,hair)
	var mouth = Color("752f30") if skin.r > 0.75 else Color("411b27")
	m.line([Vector3(-0.072,-0.216,0.391),Vector3(-0.037,-0.235,0.388),
		Vector3(0.012,-0.24,0.388), Vector3(0.053,-0.23,0.39),Vector3(0.086,-0.203,0.393)],0.011,mouth,8)
	if glasses:
		_frames(m)
	var hair_start=m.vertices.size()
	_hair(m)
	if hero:
		_headphones(m)
	else:
		if not hat.is_empty():Wardrobe.tuck(m,hair_start)
		if hat in ["chef","beanie","cap"]:_hat(m)
		Wardrobe.head(m,self)
	return m

func _eyes():
	var m = Sculpt.new()
	for s in [-1,1]:
		var tilt = Basis(RY,s*0.345)
		var base = Vector3(s*0.183,0.0,0.39)
		var cocoa = Color("874328") if hero else hair.lerp(Color("693132"),0.5)
		m.ball(base,Vector3(0.079,0.104,0.029), Color("fff6df"),tilt,20,15)
		m.ball(base+tilt.z*0.018,Vector3(0.065,0.103,0.028),Color("2d1922"),tilt,20,15)
		m.ball(base+tilt.z*0.027- RY*0.018,Vector3(0.057,0.074,0.023),cocoa,tilt,20,12)
		m.ball(base+tilt.z*0.042+RY*0.005,Vector3(0.045,0.074,0.014),Color("251823"),tilt)
		m.ball(base+tilt.z*0.057+Vector3(-0.022,0.045,0),ROUND*0.022,Color.WHITE)
		m.ball(base+tilt.z*0.054+Vector3(0.021,-0.042,0),ROUND*0.012,Color("ffdc95"))
		m.line([base+Vector3(s*0.081,0.035,-0.01),base+Vector3(s*0.061,0.083,0),
			base+Vector3(s*0.004,0.101,0.011),base+Vector3(-s*0.048,0.085,0.023)],0.013,Color("271727"))
		if hero or style in ["bun", "long"]:
			m.rod(base+Vector3(s*0.055,0.071,0.003),base+Vector3(s*0.103,0.1,-0.018),0.017,NAVY,8,0.001)
	return m

func _frames(m):
	var color = Color("211e2b")
	for s in [-1,1]:
		var tilt = Basis(RY,s*0.235)
		var base = Vector3(s*0.199,-0.059,0.45)
		m.loop(base,0.16,0.014,color,tilt,32,8)
		m.rod(base+Vector3(s*0.146,0.005,-0.032), Vector3(s*0.472,0.011,0.042),0.014,color,8)
		m.ball(base + Vector3(s*0.16,0.012,-0.029),ROUND*0.02,GOLD)
		m.line([base + Vector3(-0.113,0.102,s*0.027+0.017),base + Vector3(-0.076,0.135,s*0.019+0.017),
			base + Vector3(-0.052,0.145,s*0.012+0.017)],0.006,Color("ffddb1"))
	m.line([Vector3(-0.044,-0.055,0.488),Vector3(0,-0.034,0.496),Vector3(0.044,-0.055,0.488)],0.013,color)

func _lock(m, points: Array, width: float, depth: float, color: Color, out: Vector3 = RZ):
	# Tapered curved hair lock, with an elliptical section normal to its spine.
	var start = m.vertices.size()
	const SIDES = 10
	for j in 11:
		var t = j / 10.0
		var center: Vector3 = points[0].bezier_interpolate(points[1],points[2],points[3],t)
		var axis: Vector3 = points[0].bezier_derivative(points[1],points[2],points[3],t).normalized()
		var right = axis.cross(out).normalized()
		var forward = right.cross(axis).normalized()
		var rad = maxf(0.008, pow(1.0-t,0.55) * (0.65 + sin(t*PI)*0.63))
		for i in SIDES:
			var q = TAU * i / SIDES
			var p = width*right*cos(q)+depth*forward*sin(q)
			var normal = (right*cos(q)/width + forward*sin(q)/depth).normalized()
			m.vertex(center + p * rad, normal, color)
			if j:
				var k = start + j*SIDES + i
				var l = start + j*SIDES + (i+1)%SIDES
				m.quad(k-SIDES,k,l,l-SIDES)

func _hair(m):
	var light = hair.lightened(0.07)
	m.ball(Vector3(0,0.155,-0.102),Vector3(0.525,0.443,0.501),hair,Basis.IDENTITY,26,18)
	var bob = style in ["long","bob","bun","sweep"] and hat != "chef"
	if bob:
		m.ball(Vector3(0,-0.014,-0.181),Vector3(0.53,0.5,0.399),hair,Basis.IDENTITY,22,14)
	if style == "bun" and hat != "chef":
		m.ball(Vector3(0,0.504,-0.288),Vector3(0.31,0.284,0.32),hair.lightened(0.045))
		m.rod(Vector3(0,0.424,-0.215),Vector3(0,0.475,-0.215),0.244,jacket)
	if bob:
		for i in 9:
			var a = (i - 4) * 0.226
			var n = Vector3(sin(a), 0, -cos(a))
			var length = 0.45 + 0.063*cos(i*38.0)
			_lock(m, [n*0.29 + RY*0.47,n*0.621 + RY*0.235,n*0.628 - RY*0.189,
				n*(0.52+0.05*sin(i*3.8)) - RY*length],0.194,0.072,hair.lightened(0.024*(i%3)),n)
	if style == "long":
		m.box(Vector3(0,-0.242,-0.277),Vector3(1.028,1.023,0.529),hair,0.264)
	if style in ["puff", "curly"] and hat != "chef":
		for i in 13:
			var phi = i*TAU/13
			m.ball(Vector3(cos(phi)*0.426,0.244+0.108*sin(i*38.0),sin(phi)*0.387-0.023),ROUND*(0.139 + 0.043*cos(i*4.1)), hair.lightened((i%4)*0.026))
		if style == "puff":
			for s in [-1,1]:
				m.ball(Vector3(s*0.406,0.411,-0.267),ROUND*0.27,light)
		return
	for s in [-1,1]:
		if bob:
			for i in 5:
				var z = 0.165 - i*0.126
				_lock(m, [Vector3(s*0.307,0.391,z-0.081), Vector3(s*0.565,0.225,z+0.088),
					Vector3(s*0.453,-0.31,z), Vector3(s*(0.525+0.077*sin(i*39.0)),-0.387-0.05*cos(i*73.0),z+0.095)],
					0.152,0.111,hair.lightened(0.022*(i%3)), Vector3(s,0,0.18))
		else:
			m.ball(Vector3(s*0.414,0.155,-0.01),Vector3(0.103,0.239,0.252),hair)
	if style == "crop" or hat in ["chef","cap"]:
		for i in 8:
			var x = i*0.107-0.38
			_lock(m,[Vector3(x,0.335,0.143), Vector3(x,0.291,0.362),Vector3(x,0.244,0.459),
				Vector3(x+0.108,0.156+0.029*sin(i),0.382)],0.132,0.106,hair.lightened(0.014*(i%3)))
		return
	_lock(m,[Vector3(0.146,0.479,0.192), Vector3(-0.114,0.508,0.495), Vector3(-0.166,0.233,0.453), Vector3(-0.438,0.033,0.251)],0.183,0.104,hair)
	_lock(m,[Vector3(0.222,0.439,0.241), Vector3(0.082,0.398,0.465), Vector3(-0.115,0.258,0.497), Vector3(-0.15,0.048,0.443)],0.131,0.073,hair.lightened(0.045))
	_lock(m,[Vector3(0.049,0.456,0.225), Vector3(0.323,0.436,0.379), Vector3(0.396,0.112,0.353), Vector3(0.451,0.002,0.269)],0.147,0.103,hair)
	_lock(m,[Vector3(0.056,0.438,0.26),Vector3(0.152,0.326,0.441),Vector3(0.108,0.221,0.443),Vector3(0.283,0.118,0.432)],0.105,0.069,hair.lightened(0.068))
	_lock(m,[Vector3(-0.052,0.439,0.241),Vector3(-0.434,0.425,0.298),Vector3(-0.423,0.195,0.282),Vector3(-0.477,-0.159,0.207)],0.156,0.1,light)
	if hero:
		_lock(m,[Vector3(0,0.498,0.113),Vector3(-0.146,0.782,0.155),Vector3(-0.341,0.685,0.15),Vector3(-0.369,0.631,0.089)],0.049,0.035,hair)
		_lock(m,[Vector3(0.047,0.537,0.148),Vector3(-0.226,0.517,0.37),Vector3(-0.334,0.39,0.456),Vector3(-0.408,0.208,0.361)],0.092,0.063,hair)
		for s in [-1,1]:
			_lock(m,[Vector3(s*0.342,0.334,0.203),Vector3(s*0.608,0.176,0.255),Vector3(s*0.287,0.046,0.278),Vector3(s*0.416,-0.271,0.204)],0.056,0.05,hair)
			m.line([Vector3(s*0.439,-0.168,0.234),Vector3(s*0.472,-0.267,0.211), Vector3(s*0.548,-0.263,0.199)],0.013,hair)
		_lock(m,[Vector3(-0.004,0.381,0.461),Vector3(-0.115,0.264,0.56),Vector3(-0.098,0.223,0.486),Vector3(-0.084,0.138,0.452)],0.024,0.016,Color("423962"))

func _headphones(m):
	var band = []
	for i in 17:
		var theta = PI*i/16
		band.append(Vector3(0.56*cos(theta),0.597*sin(theta)+0.031,-0.041))
	m.line(band,0.047,NAVY,10)
	for s in [-1,1]:
		var n = Vector3(s,0,0.19).normalized()
		var pos = Vector3(s*0.39,-0.022,0.01)
		m.rod(pos+n*0.065,pos+n*0.193,0.218,Color("17182b"),28)
		m.rod(pos+n*0.174,pos+n*0.253,0.208,ORANGE,28,0.187)
		m.rod(pos+n*0.25,pos+n*0.271,0.161,Color("dc3e15"),28,0.141)
		m.loop(pos+n*0.255,0.149,0.011,WHITE,Basis(RY,s*1.383),28)
		m.rod(pos+n*0.268,pos+n*0.279,0.109,ORANGE,28)
		m.box(Vector3(s*0.555,0.185,-0.005),Vector3(0.063,0.14,0.109),GOLD,0.024,Basis(RZ,s*0.19))

func _hat(m):
	if hat == "chef":
		m.rod(Vector3(0,0.271,0.001),Vector3(0,0.484,-0.017),0.535,WHITE,26,0.49)
		for i in 7:
			var offset = Vector3(sin(TAU*i/7)*0.287,0.554,cos(TAU*i/7)*0.287)
			m.ball(offset,Vector3(0.243,0.212,0.243),WHITE)
		m.ball(Vector3(0,0.652,0),Vector3(0.296,0.166,0.296),WHITE)
	elif hat == "beanie":
		m.ball(Vector3(0,0.305,-0.086),Vector3(0.546,0.414,0.53),jacket)
		m.rod(Vector3(0,0.223,-0.056),Vector3(0,0.354,-0.056),0.56,jacket.lightened(0.16),24,0.545)
		m.ball(Vector3(0.11,0.703,-0.114),ROUND*0.12,accent)
	else:
		m.ball(Vector3(0,0.31,-0.074),Vector3(0.535,0.363,0.528),jacket)
		m.ball(Vector3(0,0.273,0.287), Vector3(0.491,0.043,0.47),jacket.lightened(0.08))
		m.ball(Vector3(0,0.664,-0.087),ROUND*0.049,accent)
		m.box(Vector3(0,0.416,0.438), Vector3(0.199,0.116,0.06),accent,0.026,Basis(RX,-0.36))


func act(action: String):
	mood = action
	emote = 1.0

func _process(delta):
	animate(delta)

func animate(delta: float):
	phase += delta
	step_time += delta * (9.7 + 3.9 * moving)
	gait = move_toward(gait, moving, delta * 8.0)
	emote = maxf(0.0, emote - delta * 1.1)
	var pose = sin(emote * PI)
	var wave = pose if mood == "wave" else 0.0
	var win = pose if mood == "win" else 0.0
	var fail = pose if mood == "fail" else 0.0
	var tap = pose if mood == "cast" else 0.0
	var walk = sin(step_time) * gait
	var breath = sin(phase * 2.74)
	lift.position.y = 0.013 + absf(walk)*0.091 + 0.012*breath + win*0.22 - fail*0.064
	lift.rotation = Vector3(gait*0.092 + fail*0.12, walk*0.106, walk*0.06 + breath*0.016)
	head.rotation = Vector3(-0.06 + breath*0.034 + fail*0.39 - win*0.15, head_turn - walk*0.12 + sin(phase*1.13)*0.065, -walk*0.074 + sin(phase*1.74)*0.034 - 0.099*wave)
	eyes.scale.y = lerpf(1.0,0.051,maxf(fail,clampf(1.0-absf(fmod(phase,3.87)-3.65)*16.0,0,1)))
	for i in 2:
		var s = -1 if i == 0 else 1
		legs[i].rotation.x = s*walk*0.88
		legs[i].position.y = 0.58 + maxf(0.0, s*walk)*0.038
		arms[i].rotation.x = -s*walk*0.81 - 0.105 - tap*(1.32+0.14*sin(phase*20.0))
		arms[i].rotation.z = s*(0.205 + 0.03*breath + 2.1*win + gait*0.06 + (wave * (2.21+0.33*sin(phase*18.0)) if i == 1 else 0.0))

