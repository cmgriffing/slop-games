extends Node3D
## Shared materials and simple moving parts for the architectural set pieces.
const Sculpt = preload("res://game/world/sculpt.gd")
const Arch = preload("res://game/world/architecture.gd")
const Garden = preload("res://game/world/garden.gd")
const Props = preload("res://game/world/props.gd")
const Light = preload("res://game/world/atmosphere.gd")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const GROUND = Basis(X,PI/2)
const IVORY = Color("fff4d9")
const BRASS = Color("ecaa39")
const INK = Color("1c2c45")
const IRON = Color("40536b")
const LAGOON = Color("088490")
const RED = Color("df3c2f")
const SEA = Color("4abdee")
const GOLD = Color("ffdd57")
const AQUA = Color("42fff2")
const MAGENTA = Color("fa5098")
const OAK = Color("aa5136")
const LIMESTONE = Color("ddbea2")

var m = Sculpt.new()
var led = Sculpt.new()
var gloss = Sculpt.new()
var pane = Sculpt.new()
var spinners = []
var pulses = []
var jets = []
var floats = false
var t := 0.0

func build(kind: String):
	name = kind.capitalize().replace(" ","")
	call("_"+kind)
	for pair in [[m,"satin"],[led,"light"],[gloss,"gloss"],[pane,"glass"]]:
		if not pair[0].vertices.is_empty():
			pair[0].put(self,pair[1],name+pair[1].capitalize())
	m = null
	led = null
	gloss = null
	pane = null
	set_process(floats or spinners.size()>0 or pulses.size()>0 or jets.size()>0)
	return self

func spin(mesh, origin: Vector3, axis: Vector3, speed: float, style = "satin"):
	var part = mesh.put(self,style)
	part.position = origin
	spinners.append([part,axis,speed])
	return part

func _process(delta):
	if not is_visible_in_tree():return
	t+=delta
	if floats:
		position.y = -1.33 + sin(t*1.12)*0.072
		rotation.z = 0.014*sin(t*0.93)
		rotation.x = 0.024*sin(t*1.352)
	for row in spinners:
		row[0].rotate(row[1],delta*row[2])
	for i in pulses.size():
		var a = i*1.313+t*5.94
		pulses[i].scale.y = 0.195 + absf(sin(a)*0.46+cos(t*3.461+i*0.558)*0.34)
	for i in jets.size():
		var row = jets[i]
		var u = fposmod(t*1.3+i*0.752,1.0)
		row[0].position = Y*(2.02-1.51*u*u+0.45*u*(1.0-u))+row[1]*(0.18+1.29*u)

func clock_face(p: Vector3, radius: float):
	m.rod(p-Z*0.17,p,radius,IRON,32)
	m.rod(p,p+Z*0.025,radius-0.065,IVORY,32)
	gloss.loop(p+Z*0.025,radius,0.064,BRASS,Basis.IDENTITY,32)
	for i in 12:
		var d = Y.rotated(Z,i*PI/6)
		m.box(p+Z*0.053+d*(radius*0.795),Vector3(0.055,0.15,0.05),INK,0.0,Basis(Z,i*PI/6))
	for i in 2:
		var hand = Sculpt.new()
		var d = Y.rotated(Z,-0.92+i*1.94)
		hand.rod(-d*0.086,d*radius*(0.6+i*0.169),0.039 if i==0 else 0.032,INK,7)
		spin(hand,p+Z*(0.085+0.042*i),Z,-0.001 if i==0 else -0.012)
	gloss.ball(p+Z*0.156,Vector3.ONE*0.073,RED)

func lifesaver(p: Vector3):
	m.loop(p,0.381,0.092,IVORY)
	for i in 4:
		var r = Basis(Z,i*PI/2)
		m.box(p+r.y*0.379,Vector3(0.225,0.19,0.188),RED,0.048,r)

func dial(p: Vector3, radius: float, fill: Color, edge: Color):
	m.rod(p-Z*0.07,p,radius,fill,28)
	gloss.loop(p+Z*0.02,radius,0.039,edge,Basis.IDENTITY,28)
