extends RefCounted

const Sculpt = preload("res://game/world/sculpt.gd")
const Arch = preload("res://game/world/architecture.gd")
const Light = preload("res://game/world/atmosphere.gd")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const INK = Color("263449")
const BLACK = Color("182338")
const STEEL = Color("637280")
const OAK = Color("aa5831")
const WOOD = Color("d68b4e")
const CREAM = Color("fff1cd")
const GOLD = Color("ffbc27")
const RED = Color("d52d28")
const TEAL = Color("008889")

static func lamp(parent: Node3D, m, g, p: Vector3, night: bool, signpost: bool = false):
	m.rod(p,p+Y*0.23,0.214,INK,12,0.176)
	m.rod(p,p+Y*0.736,0.164,INK,10,0.108)
	m.rod(p+Y*0.714,p+Y*3.463,0.078,INK,10,0.059)
	for h in [0.711,3.175,3.34]:
		m.rod(p+Y*h,p+Y*(h+0.094),0.111,GOLD if h>3.2 else STEEL,10)
	m.rod(p+Y*3.42,p+Y*3.567,0.138,INK,10,0.241)
	g.ball(p+Y*3.846,Vector3(0.306,0.447,0.306),Color("ffe592"),Basis.IDENTITY,12,9)
	m.rod(p+Y*4.053,p+Y*4.24,0.327,INK,12,0.047)
	m.ball(p+Y*4.271,Vector3.ONE*0.074,INK)
	if signpost:
		m.box(p+Vector3(0.149,2.784,0.102),Vector3(1.531,0.338,0.068),CREAM,0.032)
		m.box(p+Vector3(0.149,2.784,0.141),Vector3(1.46,0.278,0.034),TEAL,0.016)
		Arch.lettering(parent,"BAY ST",p+Vector3(0.149,2.784,0.172),1.18,CREAM,0.196)
	if night:
		Light.glow(parent,p+Y*3.628,Color("ffbe5f"),5.976,1.725)

static func bench(m, p: Vector3, rot: float = 0.0):
	m.transform = Transform3D(Basis(Y,rot),p)
	for x in [-0.826,0.826]:
		m.box(Vector3(x,0.236,0.021),Vector3(0.109,0.473,0.598),INK,0.019)
		m.box(Vector3(x,0.707,-0.273),Vector3(0.086,0.812,0.084),INK,0,Basis(X,-0.172))
		m.box(Vector3(x,0.651,0.06),Vector3(0.097,0.114,0.583),INK,0.031)
		m.rod(Vector3(x,0.472,0.259),Vector3(x,0.655,0.259),0.049,INK)
	for i in 4:
		m.box(Vector3(0,0.476,-0.235+i*0.168),Vector3(2.16,0.087,0.136),WOOD if i%2 else OAK.lightened(0.17),0.019)
	for i in 3:
		m.box(Vector3(0,0.709+0.17*i,-0.192-0.033*i),Vector3(2.16,0.143,0.069),WOOD,0.021,Basis(X,-0.172))
	m.transform = Transform3D.IDENTITY

static func hydrant(m, p: Vector3):
	m.rod(p,p+Y*0.637,0.138,RED,12)
	m.rod(p+Y*0.046,p+Y*0.173,0.184,RED,12)
	m.rod(p+Y*0.438-X*0.239,p+Y*0.438+X*0.239,0.111,RED)
	m.rod(p+Y*0.601,p+Y*0.689,0.191,CREAM,12)
	m.ball(p+Y*0.698,Vector3(0.165,0.153,0.165),RED)
	m.rod(p+Y*0.812,p+Y*0.899,0.066,STEEL,6)
	for s in [-1,1]:
		m.rod(p+Y*0.438+X*(s*0.225),p+Y*0.438+X*(s*0.261),0.126,INK,8)


static func bicycle(m, p: Vector3, color: Color):
	for side in [-1,1]:
		var q = p+Vector3(side*0.683,0.418,0)
		m.loop(q,0.395,0.04,BLACK)
		m.loop(q,0.355,0.018,STEEL)
		for k in 6:
			var dir = Vector3(cos(k*PI/6),sin(k*PI/6),0)
			m.rod(q-dir*0.36,q+dir*0.36,0.008,STEEL,4)
		m.rod(q-Z*0.076,q+Z*0.076,0.067,INK,8)
	var pedal = p+Vector3(-0.136,0.411,0.066)
	var seat = p+Vector3(-0.326,1.008,0.066)
	var handle = p+Vector3(0.512,0.96,0.066)
	m.line([p+Vector3(-0.68,0.419,0.044),pedal,handle,seat,p+Vector3(-0.682,0.419,0.057)],0.042,color)
	m.rod(pedal,seat+Y*0.132,0.044,color)
	m.rod(p+Vector3(0.683,0.417,0.061),handle*1+Y*0.263-X*0.064,0.045,STEEL)
	m.box(seat+Y*0.108,Vector3(0.332,0.103,0.22),BLACK,0.046)
	m.rod(handle+Y*0.238+Z*0.284,handle+Y*0.238-Z*0.309,0.041,BLACK)
	m.loop(pedal,0.137,0.034,STEEL)

static func fence(m, a: Vector3, b: Vector3, h: float, color: Color = INK):
	var count = maxi(2,roundi(a.distance_to(b)/1.815))
	for i in count+1:
		var p = a.lerp(b,float(i)/count)
		m.rod(p,p+Y*h,0.081,color,8)
		m.ball(p+Y*h,Vector3.ONE*0.097,CREAM,Basis.IDENTITY,8,5)
	for i in [0.24,0.613,0.952]:
		m.rod(a+Y*h*i,b+Y*h*i,0.04,color,6)

static func umbrella(m, p: Vector3, color: Color):
	m.rod(p,p+Y*2.75,0.053,OAK)
	for i in 12:
		var a = i*TAU/12
		var b = (i+1)*TAU/12
		var e1 = p+Y*2.014 + Vector3(cos(a),0,sin(a))*1.395
		var e2 = p+Y*2.014 + Vector3(cos(b),0,sin(b))*1.395
		m.triangle(p+Y*2.68,e2,e1,color if i%2 else CREAM)
		m.triangle(p+Y*2.66,e1,e2,color.darkened(0.14) if i%2 else CREAM.darkened(0.12))
		m.beam(e1,e2,0.072,color if i%2 else CREAM)
	m.ball(p+Y*2.717,Vector3.ONE*0.11,GOLD)
	m.rod(p+Y*0.75,p+Y*0.826,0.761,WOOD,18)
	for s in [-1,1]:
		var seat = p + X*1.053*s
		m.rod(seat,seat+Y*0.524,0.115,INK)
		m.rod(seat+Y*0.491,seat+Y*0.601,0.342,color,14)
		m.rod(p+Y*0.823+Z*0.514*s,p+Y*1.06+Z*0.514*s,0.087,CREAM,10,0.111)

static func terminal(parent: Node3D, m, g, p: Vector3, powered: bool):
	var tint = TEAL if powered else GOLD
	m.box(p+Y*0.157,Vector3(1.546,0.313,0.972),INK,0.039)
	m.box(p+Y*1.026,Vector3(1.352,1.745,0.779),tint,0.081)
	m.box(p+Y*1.924,Vector3(1.437,0.162,0.887),INK,0.035)
	m.box(p+Y*1.37+Z*0.389,Vector3(1.164,0.771,0.104),BLACK,0.047)
	Arch.lettering(parent,"LINK" if powered else "I/O",p+Y*1.37+Z*0.447,0.915,Color("62ffe7") if powered else GOLD,0.447)
	for i in 4:
		m.box(p+Vector3(0.29,0.379+i*0.108,0.407),Vector3(0.452,0.042,0.037),INK)
	for i in 3:
		g.rod(p+Vector3(-0.491+0.151*i,0.742,0.387),p+Vector3(-0.491+0.151*i,0.742,0.438),0.041,Color("76ffba") if powered else Color("ff542c"))
	for s in [-1,1]:
		m.rod(p+Vector3(s*0.408,2,0),p+Vector3(s*0.502,2.573,0),0.034,INK)
		g.ball(p+Vector3(s*0.502,2.578,0),Vector3.ONE*0.087,tint)
	m.line([p+X*0.573+Y*1.017,p+X*0.918+Y*0.925,p+X*0.904+Y*0.299,p+X*0.656+Y*0.444],0.047,INK)

static func tram_stop(parent: Node3D, m, p: Vector3):
	m.rod(p,p+Y*0.154,0.376,STEEL)
	m.rod(p,p+Y*2.799,0.081,INK)
	m.rod(p+Y*2.601-Z*0.157,p+Y*2.601+Z*0.157,0.532,RED,30)
	m.loop(p+Y*2.601+Z*0.158,0.453,0.032,CREAM)
	Arch.lettering(parent,"T",p+Y*2.601+Z*0.162,0.54,CREAM,0.61)
	m.box(p+Y*1.573,Vector3(0.615,0.723,0.227),RED,0.042)
	m.box(p+Y*1.573+Z*0.117,Vector3(0.493,0.591,0.065),CREAM)
	for i in 4:
		m.box(p+Y*(1.396+i*0.117)+Z*0.154,Vector3(0.348,0.046,0.023),INK)

static func pennants(m, a: Vector3, b: Vector3, droop: float):
	var count = int(a.distance_to(b)/0.751)
	var last = a
	for i in count:
		var t = (i+1.0)/count
		var pos = a.lerp(b,t) - Y*sin(t*PI)*droop
		m.rod(last,pos,0.019,INK,6)
		var middle = last.lerp(pos,0.5)
		var tip = middle+Vector3(0.064,-0.617,0.157)
		var color = [RED,GOLD,Color("20c9ca"),CREAM,Color("ff6889")][i%5]
		m.triangle(last.lerp(middle,0.211),tip,pos.lerp(middle,0.211),color)
		m.triangle(pos.lerp(middle,0.211),tip,last.lerp(middle,0.211),color)
		last = pos


static func trolley(parent: Node3D, red: Color = RED, number: int = 7) -> Node3D:
	var car = Node3D.new()
	parent.add_child(car)
	var m = Sculpt.new()
	var g = Sculpt.new()
	m.box(Y*0.336,Vector3(5.16,0.316,1.897),BLACK,0.097)
	m.box(Y*0.508,Vector3(5.724,0.181,2.186),WOOD,0.041)
	m.box(Y*0.97,Vector3(4.817,0.863,1.995),red,0.086)
	m.box(Y*0.646,Vector3(4.94,0.113,2.05),GOLD)
	m.box(Y*1.372,Vector3(4.913,0.168,2.1),CREAM,0.044)
	m.box(Y*1.932,Vector3(4.699,1.136,1.881),Color("25465c"),0.062)
	m.box(Y*2.466,Vector3(4.961,0.205,2.122),CREAM,0.036)
	m.box(Y*2.632,Vector3(5.64,0.177,2.376),OAK,0.079)
	m.box(Y*2.765,Vector3(5.378,0.21,2.104),INK,0.103)
	m.box(Y*2.919,Vector3(3.56,0.301,1.138),red,0.069)
	m.box(Y*3.066,Vector3(3.716,0.098,1.284),INK,0.046)
	for i in 8:
		for s in [-1,1]:
			var x = (i-3.5)*0.657
			m.box(Vector3(x,1.929,s*0.964),Vector3(0.097,1.049,0.13),WOOD)
			m.box(Vector3(x*0.7,2.944,s*0.557),Vector3(0.33,0.115,0.036),CREAM)
			if i<7:
				m.box(Vector3(x+0.327,2.231,s*0.947),Vector3(0.518,0.137,0.038),Color("688798"))
	for s in [-1,1]:
		m.box(Vector3(s*2.354,1.913,0),Vector3(0.136,1.047,0.085),WOOD)
		m.box(Vector3(s*2.421,2.442,0),Vector3(0.23,0.356,1.534),BLACK,0.043)
		m.box(Vector3(s*2.79,0.312,0),Vector3(0.609,0.118,1.948),INK,0.045)
		m.box(Vector3(s*2.594,0.867,0),Vector3(0.063,0.266,1.815),red)
		m.rod(Vector3(s*2.41,1.067,0),Vector3(s*2.694,1.067,0),0.267,INK,20)
		g.rod(Vector3(s*2.671,1.067,0),Vector3(s*2.727,1.067,0),0.197,Color("ffdb85"),20)
		for d in [-1,1]:
			m.rod(Vector3(s*2.681,0.459,d*0.857),Vector3(s*2.681,2.598,d*0.857),0.041,GOLD)
			m.rod(Vector3(s*1.672,0.317,d*0.748),Vector3(s*1.672,0.317,d*1.021),0.313,BLACK,14)
			m.rod(Vector3(s*1.672,0.317,d*1.007),Vector3(s*1.672,0.317,d*1.03),0.184,STEEL,14)
		Arch.lettering(car,"SAN FARO    %02d" % number,Vector3(0,1.01,s*1.006),3.797,CREAM,0.426,Vector3(0,0 if s==1 else PI,0))
		Arch.lettering(car,"BAY",Vector3(s*2.541,2.448,0),1.16,CREAM,0.289,Vector3(0,s*PI/2,0))
	m.line([Vector3(-0.677,3.094,0),Vector3(0.974,4.017,0),Vector3(-0.15,4.756,0)],0.046,INK)
	m.rod(Vector3(-0.15,4.756,-0.321),Vector3(-0.15,4.756,0.321),0.04,INK)
	m.put(car)
	g.put(car,"light")
	Light.shadow(car,Vector2(7,3.2))
	return car

