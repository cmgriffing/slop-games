extends Node3D
## Kit's receipt-printer companion. The visor displays the active provider during a call.
const Sculpt = preload("res://game/world/sculpt.gd")
const C = preload("res://game/core/catalog.gd")
const SHELL = Color("fff6d7")
const INK = Color("132338")
const LIGHT = Color("54ffdf")
const EDGE = Color("fa9027")

var body: Node3D
var wings = []
var eyes: Node3D
var visor: Sprite3D
var plate: MeshInstance3D
var phase = 0.0
var pulse = 0.0
var rival := false

func _ready():
	body = Node3D.new()
	add_child(body)
	var m = Sculpt.new()
	var casing = Color("64499d") if rival else SHELL
	var trim = Color("ff7b69") if rival else EDGE
	var shine = Color("ffaf77") if rival else LIGHT
	m.box(Vector3.ZERO,Vector3(0.655,0.546,0.464),casing,0.094 if rival else 0.179)
	m.box(Vector3(0,0.019,0.128),Vector3(0.603,0.399,0.253),INK,0.125)
	m.box(Vector3(0,-0.201,0.17),Vector3(0.182,0.024,0.052),INK,0.012)
	m.rod(Vector3(0,-0.235,0),Vector3(0,-0.302,0),0.159,INK,20,0.125)
	if not rival:
		m.rod(Vector3(-0.129,0.209,0),Vector3(-0.186,0.393,0),0.017,INK,10)
		m.ball(Vector3(-0.186,0.398,0),Vector3.ONE*0.062,EDGE)
	for s in [-1,1]:
		if rival:
			m.rod(Vector3(s*0.181,0.199,0),Vector3(s*0.274,0.417,0),0.126,casing,4,0.015)
			m.rod(Vector3(s*0.238,0.334,0),Vector3(s*0.277,0.434,0),0.07,trim,4,0.009)
		m.rod(Vector3(s*0.312,0,0),Vector3(s*0.366,0,0),0.146,Color("224c61"),20,0.13)
		m.rod(Vector3(s*0.356,0,0),Vector3(s*0.382,0,0),0.092,trim,16)
		var pivot = Node3D.new()
		body.add_child(pivot)
		pivot.position = Vector3(s*0.356,0,-0.025)
		var wing = Sculpt.new()
		for i in (2 if rival else 3):
			var rot = Basis(Vector3.BACK,s*(0.6-i*0.35))
			var length = 0.178 - i*0.026
			if rival:
				wing.box(rot*Vector3(s*length,0,-0.06),Vector3(length*2,0.089,0.112),[trim,shine][i],0.031,rot)
			else:
				wing.ball(rot*Vector3(s*length,0,-0.06),Vector3(length,0.056,0.038),LIGHT.lerp(SHELL,i*0.25),rot)
		wing.put(pivot)
		wings.append(pivot)
	m.put(body)
	var glow = Sculpt.new()
	if not rival:glow.ball(Vector3(-0.186,0.398,0),Vector3.ONE*0.05,LIGHT)
	glow.rod(Vector3(0,-0.298,0),Vector3(0,-0.314,0),0.105,shine,20)
	glow.loop(Vector3(0,-0.334,0),0.162,0.008,shine,Basis(Vector3.RIGHT,PI/2))
	glow.put(body,"light")
	var face = Sculpt.new()
	for s in [-1,1]:
		if rival:
			face.box(Vector3(s*0.126,0,0.252),Vector3(0.128,0.059,0.021),shine,0.009,Basis(Vector3.BACK,s*0.343))
		else:face.ball(Vector3(s*0.126,0,0.252),Vector3(0.039,0.065,0.021),LIGHT)
	eyes = face.put(body,"flat")
	eyes.position.y = 0.023
	var white = Sculpt.new()
	white.rod(Vector3(0,0.025,0.248),Vector3(0,0.025,0.261),0.183,Color.WHITE,32)
	plate = white.put(body,"flat")
	plate.visible = false
	visor = Sprite3D.new()
	visor.position = Vector3(0,0.025,0.268)
	visor.pixel_size = 0.00143
	visor.visible = false
	body.add_child(visor)

func flash(provider: String):
	visor.texture = C.logo(provider)
	visor.visible = true
	plate.visible = true
	eyes.visible = false
	visor.modulate = Color.WHITE
	pulse = 1.0

func _process(delta):
	phase += delta
	pulse = maxf(pulse - delta * 0.8,0.0)
	if pulse == 0.0:
		visor.visible = false
		plate.visible = false
		eyes.visible = true
	eyes.scale.y = 0.12 if fmod(phase,3.66)<0.094 else 1.0
	body.position.y = 0.077*sin(phase*3.74)+sin(pulse*PI)*0.133
	body.rotation = Vector3(0.065*sin(phase*2.48),0.171*sin(phase*1.76),0.084*sin(phase*3.1))
	for i in 2:
		wings[i].rotation.z = (-1 if i == 0 else 1) * (0.26*sin(phase*17.0)+0.15)

